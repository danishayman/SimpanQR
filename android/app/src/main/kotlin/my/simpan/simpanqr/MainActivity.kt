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
import android.os.Bundle
import android.util.AtomicFile
import android.view.View
import android.view.WindowManager
import android.widget.RemoteViews
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File

// Files written before 1.4 start with their card count, which is never negative.
private const val FORMAT = -2
private const val PINK = 0xffd60062.toInt()
private const val NIGHT = 0xff17171c.toInt()

private class Face(val mask: Int, val start: Int, val end: Int, val ink: Int,
    val national: Boolean, val bank: String, val logo: ByteArray, val png: ByteArray)

private fun faces(c: Context): List<Face> = try {
    DataInputStream(snapshot(c).openRead().buffered()).use { data ->
        fun bytes() = ByteArray(data.readInt()).also { data.readFully(it) }
        val first = data.readInt()
        if (first == FORMAT) List(data.readInt()) {
            Face(data.readInt(),data.readInt(),data.readInt(),data.readInt(),
                data.readBoolean(),data.readUTF(),bytes(),bytes())
        } else List(first) {
            Face(data.readInt(),0xff2144ac.toInt(),0xff102256.toInt(),Color.WHITE,false,"",ByteArray(0),bytes())
        }
    }
} catch (_: Exception) { emptyList() }

internal fun write(c: Context, rows: List<*>) {
    val file = snapshot(c)
    val out = file.startWrite()
    try {
        val data = DataOutputStream(out)
        data.writeInt(FORMAT)
        data.writeInt(rows.size)
        for (row in rows) {
            val item = row as Map<*,*>
            val lists = item["lists"] as List<*>
            data.writeInt(lists.fold(0) { acc, n -> acc or (1 shl (n as Int)) })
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

/** The pink frame around the QR. Modules keep a whole-number scale so they stay sharp. */
private fun frame(face: Face, titled: Boolean): Bitmap {
    val qr = BitmapFactory.decodeByteArray(face.png,0,face.png.size)
    val scale = maxOf(1,(480 + qr.width - 1) / qr.width)
    val side = qr.width * scale
    val u = side / 100f
    val words = titled && face.national
    val title = if (words) 11 * u else 0f
    val band = if (words) 12 * u else 3 * u
    val width = side + 8 * u
    val height = 3 * u + title + side + band
    val out = Bitmap.createBitmap(width.toInt(),height.toInt(),Bitmap.Config.ARGB_8888)
    val canvas = Canvas(out)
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

private fun snapshot(c: Context) = AtomicFile(File(c.noBackupFilesDir,"playlists"))

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(state: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(state)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger,"my.simpan/wallet").setMethodCallHandler { call, reply ->
            try {
                when(call.method) {
                    "directory" -> reply.success(noBackupFilesDir.absolutePath)
                    "brightness" -> {
                        window.attributes = window.attributes.apply {
                            screenBrightness = if (call.arguments == true) 1f else -1f
                        }
                        reply.success(null)
                    }
                    "widgets" -> {
                        write(this,call.arguments as List<*>)
                        val manager = AppWidgetManager.getInstance(this)
                        for (provider in listOf(Wide(),Large())) {
                            val ids = manager.getAppWidgetIds(ComponentName(this,provider.javaClass))
                            provider.onUpdate(this,manager,ids)
                        }
                        reply.success(null)
                    }
                    else -> reply.notImplemented()
                }
            } catch (_: Exception) { reply.error("platform","Operation failed",null) }
        }
    }
}

class Wide : Deck()
class Large : Deck()
open class Deck : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(c,it,"") }
    }
    override fun onReceive(c: Context, i: Intent) {
        if (i.action in listOf("next","prev","list")) {
            render(c,i.getIntExtra("id",-1),i.action.orEmpty())
        } else super.onReceive(c,i)
    }
    override fun onDeleted(c: Context, ids: IntArray) {
        ids.forEach { c.getSharedPreferences("deck$it",0).edit().clear().apply() }
    }
    private fun render(c: Context, id: Int, action: String) =
        AppWidgetManager.getInstance(c).updateAppWidget(id,build(c,id,action))
    internal fun build(c: Context, id: Int, action: String): RemoteViews {
        val prefs = c.getSharedPreferences("deck$id",0)
        val group = (prefs.getInt("group",0) + if(action=="list") 1 else 0) % 3
        val cards = faces(c).filter { (it.mask and (1 shl group)) != 0 }
        val delta = when(action) { "prev" -> -1; "next" -> 1; else -> 0 }
        val index = if(cards.isEmpty() || action=="list") 0 else
            (prefs.getInt("index",0)+cards.size+delta)%cards.size
        prefs.edit().putInt("group",group).putInt("index",index).apply()
        val wide = this is Wide
        val view = RemoteViews(c.packageName,if(wide) R.layout.wide else R.layout.large)
        val name = listOf("Daily","Work","Personal")[group]
        val face = cards.getOrNull(index)
        fun show(id: Int, visible: Boolean) = view.setViewVisibility(id,if(visible) View.VISIBLE else View.GONE)
        fun tint(id: Int, color: Int) = view.setInt(id,"setColorFilter",color)
        view.setTextViewText(R.id.list,if(face==null) name else "$name\n${index+1} of ${cards.size}")
        view.setContentDescription(R.id.list,"$name playlist. Tap to change.")
        tint(R.id.field,face?.start ?: NIGHT)
        tint(R.id.foot,face?.end ?: 0xff2b2b33.toInt())
        for(id in listOf(R.id.list,R.id.prev,R.id.next)) view.setTextColor(id,face?.ink ?: Color.WHITE)
        for(id in listOf(R.id.prev,R.id.next)) view.setViewVisibility(id,if(cards.size>1) View.VISIBLE else View.INVISIBLE)
        // The cards waiting behind, in the order the arrows reach them.
        val behind = minOf(2,maxOf(0,cards.size-1))
        for((i,id) in listOf(R.id.near,R.id.far).withIndex()) {
            show(id,i<behind)
            if(i<behind) tint(id,cards[(index+i+1)%cards.size].start)
        }
        val step = (if(wide) 6 else 10) * c.resources.displayMetrics.density
        view.setViewPadding(R.id.card,0,(behind*step).toInt(),0,0)
        view.setViewPadding(R.id.nearest,0,((behind-1)*step).toInt().coerceAtLeast(0),0,0)
        show(R.id.empty,face==null)
        show(R.id.code,face!=null)
        val logo = face?.logo?.takeIf { it.isNotEmpty() }
        show(R.id.logo,logo!=null)
        if(face!=null) {
            view.setImageViewBitmap(R.id.code,frame(face,!wide))
            view.setContentDescription(R.id.code,"${face.bank} QR code".trim())
        }
        if(logo!=null) view.setImageViewBitmap(R.id.logo,BitmapFactory.decodeByteArray(logo,0,logo.size))
        for((button,event) in mapOf(R.id.list to "list",R.id.prev to "prev",R.id.next to "next")) {
            val intent = Intent(c,javaClass).setAction(event).putExtra("id",id)
            view.setOnClickPendingIntent(button,PendingIntent.getBroadcast(c,id,intent,PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
        }
        return view
    }
}
