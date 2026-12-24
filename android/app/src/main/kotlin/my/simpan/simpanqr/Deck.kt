package my.simpan.simpanqr

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.text.TextPaint
import android.text.TextUtils
import android.util.AtomicFile
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import androidx.annotation.RequiresApi
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.sqrt

internal const val PINK = 0xffd60062.toInt()
internal const val NIGHT = 0xff17171c.toInt()
/** Opens a snapshot that has card ids. Older ones start with their number of cards. */
private const val MARKED = -3
/** Version 1.6.0 stored no notes or names. */
private const val UNNAMED = -2

/** A card the user allowed on the home screen, outside the app lock. */
internal class Face(val id: String, val color: Int, val bank: String, val logo: ByteArray, val png: ByteArray,
    val notes: String = "", val name: String = "")

private fun snapshot(c: Context, id: Int) = AtomicFile(File(c.noBackupFilesDir,"widget-$id"))
private fun choices(c: Context) = c.getSharedPreferences("widgets",0)

private fun faces(c: Context, id: Int): List<Face> = try {
    DataInputStream(snapshot(c,id).openRead().buffered()).use { data ->
        fun bytes() = ByteArray(data.readInt()).also { data.readFully(it) }
        val first = data.readInt()
        if (first == MARKED) List(data.readInt()) {
            Face(data.readUTF(),data.readInt(),data.readUTF(),bytes(),bytes(),data.readUTF(),data.readUTF())
        } else if (first == UNNAMED) List(data.readInt()) {
            Face(data.readUTF(),data.readInt(),data.readUTF(),bytes(),bytes())
        } else List(first) {
            // Version 1.5.0 also stored two more colors and a flag, but no id.
            val color = data.readInt()
            data.skipBytes(9)
            Face("",color,data.readUTF(),bytes(),bytes())
        }
    }
} catch (_: Exception) { emptyList() }

private fun write(c: Context, id: Int, rows: List<*>) {
    val file = snapshot(c,id)
    if (rows.isEmpty()) return file.delete()
    val out = file.startWrite()
    try {
        val data = DataOutputStream(out)
        data.writeInt(MARKED)
        data.writeInt(rows.size)
        for (row in rows) {
            val item = row as Map<*,*>
            data.writeUTF(item["id"] as String)
            data.writeInt((item["color"] as Number).toInt())
            data.writeUTF(item["bank"] as String)
            for (key in listOf("logo","png")) {
                val bytes = item[key] as ByteArray? ?: ByteArray(0)
                data.writeInt(bytes.size)
                data.write(bytes)
            }
            for (key in listOf("notes","name")) data.writeUTF(item[key] as String)
        }
        data.flush()
        file.finishWrite(out)
    } catch (e: Exception) {
        file.failWrite(out)
        throw e
    }
}

/** What the user chose for each placed widget. Ones never set up are left out. */
internal fun chosen(c: Context): Map<Int,String> {
    val manager = AppWidgetManager.getInstance(c)
    val placed = listOf(Wide::class.java,Large::class.java)
        .flatMap { manager.getAppWidgetIds(ComponentName(c,it)).toList() }
    // Images must not outlive their widget, even if Android never reported its removal.
    c.noBackupFilesDir.listFiles()?.forEach {
        val id = Regex("widget-(\\d+).*").matchEntire(it.name)?.groupValues?.get(1)?.toIntOrNull()
        if (id != null && id !in placed) it.delete()
    }
    return placed.mapNotNull { id -> choice(c,id)?.let { id to it } }.toMap()
}
internal fun choice(c: Context, id: Int): String? = choices(c).getString("$id",null)

private val painter = Executors.newSingleThreadExecutor()

/** Replaces what one widget shows. */
internal fun publish(c: Context, id: Int, choice: String, rows: List<*>) {
    val manager = AppWidgetManager.getInstance(c)
    if (manager.getAppWidgetInfo(id) == null) return
    choices(c).edit().putString("$id",choice).apply()
    val old = try { snapshot(c,id).readFully() } catch (_: Exception) { null }
    try {
        write(c,id,rows)
        // Drawing the same cards again would only move the widget back to its first card.
        if (old != null && choices(c).getBoolean("$id drawn",false) && old.contentEquals(snapshot(c,id).readFully())) return
        choices(c).edit().remove("$id drawn").apply()
    } catch (e: Exception) {
        // An empty widget is better than one that still shows a deleted card.
        snapshot(c,id).delete()
        paint(c,manager,id)
        throw e
    }
    paint(c,manager,id)
}

/** Drawing the cards takes a moment, so it must not hold up the app. */
private fun paint(c: Context, m: AppWidgetManager, id: Int) =
    painter.execute { try { show(c.applicationContext,m,id) } catch (_: Exception) {} }

private fun show(c: Context, m: AppWidgetManager, id: Int) {
    val wide = m.getAppWidgetInfo(id)?.provider?.className == Wide::class.java.name
    if (Build.VERSION.SDK_INT >= 36) {
        val slide = try { slide(c,id,wide) } catch (_: Exception) { null }
        if (slide != null) {
            m.updateAppWidget(id,slide)
            return choices(c).edit().putBoolean("$id drawn",true).apply()
        }
    }
    val view = RemoteViews(c.packageName,R.layout.widget)
    if (Build.VERSION.SDK_INT >= 31) {
        // The widget holds its cards itself. Fetching them from a service can leave
        // it blank once Android has stopped the app.
        val pile = Pile(c,id,wide).apply { onCreate() }
        val items = RemoteViews.RemoteCollectionItems.Builder().setViewTypeCount(pile.viewTypeCount)
        for (at in 0 until pile.count) pile.getViewAt(at)?.let { items.addItem(at.toLong(),it) }
        view.setRemoteAdapter(R.id.stack,items.build())
    } else {
        // Each widget needs its own address, or Android shares one card list between them.
        view.setRemoteAdapter(R.id.stack,Intent(c,Cards::class.java)
            .setData(Uri.parse("simpanqr:${if (wide) "wide" else "large"}/$id")))
    }
    // Android draws the cards behind the front one a tenth higher and further right,
    // unless they are as big as the widget. Room past the edges lets them be.
    val room = (-ROOM * c.resources.displayMetrics.density).toInt()
    view.setViewPadding(R.id.stack,0,0,room,room)
    view.setEmptyView(R.id.stack,R.id.empty)
    // Each card adds its id to this, which needs a mutable intent.
    view.setPendingIntentTemplate(R.id.stack,PendingIntent.getActivity(c,0,open(c),PendingIntent.FLAG_UPDATE_CURRENT or
        if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0))
    val setup = Intent(c,Choose::class.java).setData(Uri.parse("simpanqr:choose/$id"))
        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID,id).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    view.setOnClickPendingIntent(R.id.empty,PendingIntent.getActivity(c,id,setup,
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
    m.updateAppWidget(id,view)
    if (Build.VERSION.SDK_INT < 31) m.notifyAppWidgetViewDataChanged(id,R.id.stack)
}

/** Cards that move with the finger, or null if they do not fit in one widget. */
@RequiresApi(36)
private fun slide(c: Context, id: Int, wide: Boolean): RemoteViews? {
    val page = page(c,id,wide,0)
    if (page.cards.isEmpty()) return null
    val drawn = Slide(c,page.cards,page.width,page.height).draw() ?: return null
    val cards = RemoteViews(RemoteViews.DrawInstructions.Builder(listOf(drawn)).build())
    page.cards.forEachIndexed { at, face ->
        val open = open(c).putExtra("card",face.id).setData(Uri.parse("simpanqr:card/$id/$at"))
        cards.setOnClickPendingIntent(at + 1,PendingIntent.getActivity(c,0,open,
            PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
    }
    return RemoteViews(c.packageName,R.layout.widget_slide).apply {
        removeAllViews(R.id.stage)
        addView(R.id.stage,cards)
    }
}

internal fun open(c: Context) = Intent(c,MainActivity::class.java).setAction("my.simpan.SHOW").addFlags(
    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)

internal class Page(val cards: List<Face>, val beside: Boolean, val width: Int, val height: Int)

/** The cards of a widget and their size in pixels. */
private fun page(c: Context, id: Int, wide: Boolean, spare: Int): Page {
    val size = AppWidgetManager.getInstance(c).getAppWidgetOptions(id)
    val upright = c.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
    fun side(key: String, other: Int) = size.getInt(key,0).takeIf { it > 0 } ?: other
    val w = side(if (upright) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH,350)
    val h = side(if (upright) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
        if (wide) 180 else 380)
    val density = c.resources.displayMetrics.density
    fun pixels(side: Int) = ((side + spare) * density).toInt()
    return Page(faces(c,id).take(50),w > h * 1.2f,pixels(w),pixels(h))
}

/** One pixel per module. Stored images have a quiet zone four modules wide on each side. */
internal fun modules(png: ByteArray): Bitmap {
    val image = BitmapFactory.decodeByteArray(png,0,png.size)
    val edge = (0 until image.width).firstOrNull { image.getPixel(it,it) and 0xff < 128 } ?: 0
    val pitch = edge / 4
    if (pitch < 2 || edge % 4 != 0 || image.width % pitch != 0) return image
    val size = image.width / pitch
    val out = Bitmap.createBitmap(size,size,Bitmap.Config.ARGB_8888)
    for (y in 0 until size) for (x in 0 until size)
        out.setPixel(x,y,image.getPixel(x * pitch + pitch / 2,y * pitch + pitch / 2))
    return out
}

/** Android drops cards once a widget's images pass a limit set by the screen size. */
private fun budget(c: Context, count: Int): Int =
    c.resources.displayMetrics.run { widthPixels * heightPixels } * 4 / count

private const val LOGO = 240
/** Height of the name under a code, as a part of the code's size. */
private const val STRIP = .1f
internal fun logo(face: Face): Bitmap? {
    if (face.logo.isEmpty()) return null
    val image = BitmapFactory.decodeByteArray(face.logo,0,face.logo.size)
    val scale = minOf(1f,LOGO.toFloat() / image.width)
    return Bitmap.createScaledBitmap(image,(image.width * scale).toInt(),maxOf(1,(image.height * scale).toInt()),true)
}

/** The QR on a white panel, with the name under it if there is one. Modules keep a whole-number scale so they stay sharp. */
private fun panel(face: Face, name: String, budget: Int): Bitmap {
    val qr = modules(face.png)
    val room = sqrt(maxOf(0,budget - LOGO * LOGO * 4) / 4f / (1 + STRIP)).toInt()
    val side = qr.width * maxOf(1,minOf((560 + qr.width - 1) / qr.width,room / qr.width))
    val high = side + if (name.isBlank()) 0 else (side * STRIP).toInt()
    val out = Bitmap.createBitmap(side,high,Bitmap.Config.ARGB_8888)
    val canvas = Canvas(out)
    // The corners cut into the quiet zone only.
    val round = side * .055f
    canvas.drawRoundRect(RectF(0f,0f,side.toFloat(),high.toFloat()),round,round,
        Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE })
    canvas.drawBitmap(qr,null,Rect(0,0,side,side),Paint().apply {
        isFilterBitmap = false
        // Turns the black modules pink and leaves white alone.
        colorFilter = PorterDuffColorFilter(PINK,PorterDuff.Mode.LIGHTEN)
        // White stays white, and the panel keeps its rounded corners.
        xfermode = PorterDuffXfermode(PorterDuff.Mode.MULTIPLY)
    })
    if (high > side) {
        val ink = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = NIGHT
            textSize = side * .055f
            typeface = Typeface.DEFAULT_BOLD
            textAlign = Paint.Align.CENTER
        }
        val text = TextUtils.ellipsize(name,ink,side * .9f,TextUtils.TruncateAt.END).toString()
        canvas.drawText(text,side / 2f,side - ink.ascent(),ink)
    }
    return out
}

// The names match 1.4.1, so widgets placed with that version keep working.
class Wide : Deck()
class Large : Deck()
open class Deck : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = ids.forEach { show(c,m,it) }
    override fun onDeleted(c: Context, ids: IntArray) {
        val edit = choices(c).edit()
        for (id in ids) {
            snapshot(c,id).delete()
            edit.remove("$id").remove("$id drawn")
        }
        edit.apply()
    }
    // Cards are made to fit, so resizing needs new ones.
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, size: Bundle) = show(c,m,id)
}

/** Supplies the cards on Android 11 and older. */
class Cards : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val (size,id) = intent.data!!.schemeSpecificPart.split("/")
        return Pile(applicationContext,id.toInt(),size == "wide")
    }
}

private const val ROOM = 200
/** Launchers round the widget's size, so cards are a little bigger to cover the ones behind. */
private const val SPARE = 4

internal class Pile(val c: Context, val id: Int, val wide: Boolean) : RemoteViewsService.RemoteViewsFactory {
    @Volatile private var page = Page(emptyList(),wide,1,1)

    // Android may ask for cards right after creating this, without a change first.
    override fun onCreate() = onDataSetChanged()
    override fun onDataSetChanged() {
        page = page(c,id,wide,SPARE)
    }
    override fun onDestroy() {}
    override fun getCount() = page.cards.size
    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount() = 2
    override fun getItemId(at: Int) = at.toLong()
    override fun hasStableIds() = false
    override fun getViewAt(at: Int): RemoteViews? {
        val now = page
        val all = now.cards
        val face = all.getOrNull(at) ?: return null
        val place = if (all.size > 1) "${at + 1} of ${all.size}" else ""
        val view = RemoteViews(c.packageName,if (now.beside) R.layout.card_wide else R.layout.card_large)
        view.setInt(R.id.size,"setWidth",now.width)
        view.setInt(R.id.size,"setHeight",now.height)
        view.setInt(R.id.field,"setColorFilter",face.color)
        view.setImageViewBitmap(R.id.code,panel(face,if (now.beside) "" else face.name,budget(c,all.size)))
        // The large card has the name in its image, so it is read out from here.
        val owner = if (now.beside || face.name.isBlank()) "" else ", ${face.name}"
        view.setContentDescription(R.id.code,"${face.bank} QR code $place".trim() + owner)
        // Views are reused, so a card without a logo must clear the last one.
        val mark = logo(face)
        view.setImageViewBitmap(R.id.logo,mark)
        view.setViewVisibility(R.id.logo,if (mark == null) View.GONE else View.VISIBLE)
        view.setTextViewText(R.id.count,place)
        view.setViewVisibility(R.id.count,if (place.isEmpty()) View.GONE else View.VISIBLE)
        val ink = if (Color.luminance(face.color) > .25f) NIGHT else Color.WHITE
        view.setTextColor(R.id.count,ink)
        val texts = listOfNotNull(R.id.notes to face.notes,if (now.beside) R.id.name to face.name else null)
        for ((field,text) in texts) {
            view.setTextViewText(field,text)
            view.setTextColor(field,ink)
            view.setViewVisibility(field,if (text.isEmpty()) View.GONE else View.VISIBLE)
        }
        view.setOnClickFillInIntent(R.id.card,Intent().putExtra("card",face.id))
        return view
    }
}
