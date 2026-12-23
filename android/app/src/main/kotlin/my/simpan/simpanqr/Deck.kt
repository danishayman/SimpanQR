package my.simpan.simpanqr

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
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
import android.util.AtomicFile
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import kotlin.math.sqrt

private const val PINK = 0xffd60062.toInt()
private const val NIGHT = 0xff17171c.toInt()

/** A card the user allowed on the home screen, outside the app lock. */
private class Face(val start: Int, val end: Int, val ink: Int,
    val national: Boolean, val bank: String, val logo: ByteArray, val png: ByteArray)

private fun snapshot(c: Context, id: Int) = AtomicFile(File(c.noBackupFilesDir,"widget-$id"))
private fun choices(c: Context) = c.getSharedPreferences("widgets",0)

private fun faces(c: Context, id: Int): List<Face> = try {
    DataInputStream(snapshot(c,id).openRead().buffered()).use { data ->
        fun bytes() = ByteArray(data.readInt()).also { data.readFully(it) }
        List(data.readInt()) {
            Face(data.readInt(),data.readInt(),data.readInt(),
                data.readBoolean(),data.readUTF(),bytes(),bytes())
        }
    }
} catch (_: Exception) { emptyList() }

private fun write(c: Context, id: Int, rows: List<*>) {
    val file = snapshot(c,id)
    if (rows.isEmpty()) return file.delete()
    val out = file.startWrite()
    try {
        val data = DataOutputStream(out)
        data.writeInt(rows.size)
        for (row in rows) {
            val item = row as Map<*,*>
            for (key in listOf("start","end","ink")) data.writeInt((item[key] as Number).toInt())
            data.writeBoolean(item["national"] == true)
            data.writeUTF(item["bank"] as String)
            for (key in listOf("logo","png")) {
                val bytes = item[key] as ByteArray? ?: ByteArray(0)
                data.writeInt(bytes.size)
                data.write(bytes)
            }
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

/** Replaces what one widget shows. */
internal fun publish(c: Context, id: Int, choice: String, rows: List<*>) {
    val manager = AppWidgetManager.getInstance(c)
    if (manager.getAppWidgetInfo(id) == null) return
    choices(c).edit().putString("$id",choice).apply()
    try {
        write(c,id,rows)
    } catch (e: Exception) {
        // An empty widget is better than one that still shows a deleted card.
        snapshot(c,id).delete()
        throw e
    } finally {
        show(c,manager,id)
    }
}

private fun show(c: Context, m: AppWidgetManager, id: Int) {
    val wide = m.getAppWidgetInfo(id)?.provider?.className == Wide::class.java.name
    // Each widget needs its own address, or Android shares one card list between them.
    val cards = Intent(c,Cards::class.java).setData(Uri.parse("simpanqr:${if (wide) "wide" else "large"}/$id"))
    val view = RemoteViews(c.packageName,R.layout.widget)
    view.setRemoteAdapter(R.id.stack,cards)
    view.setEmptyView(R.id.stack,R.id.empty)
    val setup = Intent(c,Choose::class.java).setData(Uri.parse("simpanqr:choose/$id"))
        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID,id).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    view.setOnClickPendingIntent(R.id.empty,PendingIntent.getActivity(c,id,setup,
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
    m.updateAppWidget(id,view)
    m.notifyAppWidgetViewDataChanged(id,R.id.stack)
}

/** One pixel per module. Stored images have a quiet zone four modules wide on each side. */
private fun modules(png: ByteArray): Bitmap {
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
private fun logo(face: Face): Bitmap? {
    if (face.logo.isEmpty()) return null
    val image = BitmapFactory.decodeByteArray(face.logo,0,face.logo.size)
    val scale = minOf(1f,LOGO.toFloat() / image.width)
    return Bitmap.createScaledBitmap(image,(image.width * scale).toInt(),maxOf(1,(image.height * scale).toInt()),true)
}

/**
 * The pink frame around the QR. Modules keep a whole-number scale so they stay sharp.
 * The large one uses two bytes a pixel. That has no transparency, so its corners take the card's color.
 */
private fun frame(face: Face, wide: Boolean, budget: Int): Bitmap {
    val qr = modules(face.png)
    // The frame adds about two fifths to the area of the QR.
    val room = sqrt(maxOf(0,budget - LOGO * LOGO) / (1.4 * if (wide) 4 else 2)).toInt()
    val scale = maxOf(1,minOf(((if (wide) 360 else 560) + qr.width - 1) / qr.width,room / qr.width))
    val side = qr.width * scale
    val u = side / 100f
    val words = !wide && face.national
    val title = if (words) 11 * u else 0f
    val band = if (words) 12 * u else 3 * u
    val width = side + 8 * u
    val height = 3 * u + title + side + band
    val out = Bitmap.createBitmap(width.toInt(),height.toInt(),if (wide) Bitmap.Config.ARGB_8888 else Bitmap.Config.RGB_565)
    val canvas = Canvas(out)
    if (!wide) canvas.drawColor(face.start)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    paint.color = PINK
    canvas.drawRoundRect(RectF(0f,0f,width,height),5 * u,5 * u,paint)
    paint.color = Color.WHITE
    val panel = RectF(3 * u,3 * u,width - 3 * u,height - band)
    canvas.drawRoundRect(panel,3 * u,3 * u,paint)
    val left = ((width - side) / 2).toInt()
    val top = (3 * u + title).toInt()
    canvas.drawBitmap(qr,null,Rect(left,top,left + side,top + side),Paint().apply {
        isFilterBitmap = false
        // Turns the black modules pink and leaves white alone.
        colorFilter = PorterDuffColorFilter(PINK,PorterDuff.Mode.LIGHTEN)
        // White stays white, and the panel keeps its rounded corners.
        xfermode = PorterDuffXfermode(PorterDuff.Mode.MULTIPLY)
    })
    if (words) {
        paint.textSize = 7 * u
        paint.typeface = Typeface.create("sans-serif",Typeface.BOLD)
        val parts = listOf("Duit" to NIGHT,"Now" to PINK," QR" to NIGHT)
        var x = (width - parts.sumOf { paint.measureText(it.first).toDouble() }.toFloat()) / 2
        for ((text,color) in parts) {
            paint.color = color
            canvas.drawText(text,x,12 * u,paint)
            x += paint.measureText(text)
        }
        paint.color = Color.WHITE
        paint.textAlign = Paint.Align.CENTER
        paint.textSize = 6.4f * u
        canvas.drawText("MALAYSIA NATIONAL QR",width / 2,height - 3.8f * u,paint)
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
            edit.remove("$id")
        }
        edit.apply()
    }
}

/** Supplies the cards that the home screen's own stack lets people swipe through. */
class Cards : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val (size,id) = intent.data!!.schemeSpecificPart.split("/")
        return Pile(applicationContext,id.toInt(),size == "wide")
    }
}

private class Pile(val c: Context, val id: Int, val wide: Boolean) : RemoteViewsService.RemoteViewsFactory {
    @Volatile private var cards = emptyList<Face>()
    // Android may ask for cards right after creating this, without a change first.
    override fun onCreate() = onDataSetChanged()
    override fun onDataSetChanged() { cards = faces(c,id).take(50) }
    override fun onDestroy() {}
    override fun getCount() = cards.size
    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount() = 1
    override fun getItemId(at: Int) = at.toLong()
    override fun hasStableIds() = false
    override fun getViewAt(at: Int): RemoteViews? {
        val all = cards
        val face = all.getOrNull(at) ?: return null
        val view = RemoteViews(c.packageName,if (wide) R.layout.card_wide else R.layout.card_large)
        view.setInt(R.id.field,"setColorFilter",face.start)
        view.setInt(R.id.foot,"setColorFilter",face.end)
        view.setImageViewBitmap(R.id.code,frame(face,wide,budget(c,all.size)))
        view.setContentDescription(R.id.code,"${face.bank} QR code".trim())
        // Views are reused, so a card without a logo must clear the last one.
        view.setImageViewBitmap(R.id.logo,logo(face))
        view.setTextViewText(R.id.count,if (all.size > 1) "${at + 1} of ${all.size}" else "")
        view.setTextColor(R.id.count,face.ink)
        return view
    }
}
