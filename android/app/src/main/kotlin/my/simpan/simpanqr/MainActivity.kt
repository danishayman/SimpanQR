package my.simpan.simpanqr

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Bundle
import android.util.AtomicFile
import android.view.WindowManager
import android.widget.RemoteViews
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.DataOutputStream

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
                        val rows = call.arguments as List<*>
                        val file = snapshot(this)
                        val out = file.startWrite()
                        try {
                            val data = DataOutputStream(out)
                            data.writeInt(rows.size)
                            for (row in rows) {
                                val item = row as Map<*,*>
                                val png = item["png"] as ByteArray
                                val lists = item["lists"] as List<*>
                                data.writeInt(lists.fold(0) { acc, n -> acc or (1 shl (n as Int)) })
                                data.writeInt(png.size)
                                data.write(png)
                            }
                            data.flush()
                            file.finishWrite(out)
                        } catch (e: Exception) {
                            file.failWrite(out)
                            throw e
                        }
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
    private fun render(c: Context, id: Int, action: String) {
        val prefs = c.getSharedPreferences("deck$id",0)
        val group = (prefs.getInt("group",0) + if(action=="list") 1 else 0) % 3
        val images = mutableListOf<ByteArray>()
        try {
            snapshot(c).openRead().buffered().let { java.io.DataInputStream(it) }.use { data ->
                repeat(data.readInt()) {
                    val mask = data.readInt()
                    val bytes = ByteArray(data.readInt())
                    data.readFully(bytes)
                    if ((mask and (1 shl group)) != 0) images.add(bytes)
                }
            }
        } catch (_: Exception) { images.clear() }
        val delta = when(action) { "prev" -> -1; "next" -> 1; else -> 0 }
        val index = if(images.isEmpty() || action=="list") 0 else
            (prefs.getInt("index",0)+images.size+delta)%images.size
        prefs.edit().putInt("group",group).putInt("index",index).apply()
        val view = RemoteViews(c.packageName,if(this is Wide) R.layout.wide else R.layout.large)
        val name = listOf("Daily","Work","Personal")[group]
        view.setTextViewText(R.id.list,if(images.isEmpty()) "$name · Empty" else "$name · ${index+1}/${images.size}")
        val png = images.getOrNull(index)
        if(png==null) view.setImageViewResource(R.id.code,R.drawable.wallet)
        else {
            val bitmap = BitmapFactory.decodeByteArray(png,0,png.size,BitmapFactory.Options().apply { inMutable = true })
            android.graphics.Canvas(bitmap).drawColor(0xffd60062.toInt(), android.graphics.PorterDuff.Mode.LIGHTEN)
            view.setImageViewBitmap(R.id.code,bitmap)
        }
        for((button,event) in mapOf(R.id.list to "list",R.id.prev to "prev",R.id.next to "next")) {
            val intent = Intent(c,javaClass).setAction(event).putExtra("id",id)
            view.setOnClickPendingIntent(button,PendingIntent.getBroadcast(c,id,intent,PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
        }
        AppWidgetManager.getInstance(c).updateAppWidget(id,view)
    }
}
