package my.simpan.simpanqr

import android.os.Build
import android.os.Bundle
import android.util.AtomicFile
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

open class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        // Versions up to 1.4.1 kept the QR images for all widgets here. Each now has its own.
        AtomicFile(File(noBackupFilesDir,"playlists")).delete()
        // Screenshots are allowed, but the task switcher must not show cards.
        if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(false)
    }

    // Older versions have no task switcher setting, so secure the window only while it is away.
    override fun onPause() {
        if (Build.VERSION.SDK_INT < 33) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (Build.VERSION.SDK_INT < 33) window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger,"my.simpan/wallet").setMethodCallHandler { call, reply ->
            try {
                when(call.method) {
                    "widgets" -> reply.success(chosen(this))
                    "widget" -> {
                        publish(this,call.argument<Int>("id")!!,call.argument<String>("choice")!!,
                            call.argument<List<*>>("cards")!!)
                        reply.success(null)
                    }
                    "directory" -> reply.success(noBackupFilesDir.absolutePath)
                    "brightness" -> {
                        window.attributes = window.attributes.apply {
                            screenBrightness = if (call.arguments == true) 1f else -1f
                        }
                        reply.success(null)
                    }
                    else -> reply.notImplemented()
                }
            } catch (_: Exception) { reply.error("platform","Operation failed",null) }
        }
    }
}
