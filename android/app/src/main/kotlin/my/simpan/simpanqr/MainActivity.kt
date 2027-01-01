package my.simpan.simpanqr

import android.Manifest
import android.content.ComponentName
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Parcelable
import android.provider.MediaStore
import android.util.AtomicFile
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

open class MainActivity : FlutterFragmentActivity() {
    /** The id of a card tapped in a widget, until the app asks for it. */
    private var opened: String? = null

    /** Images shared from other apps, until the app reads them one by one. */
    private val shared = ArrayDeque<Uri>()

    /** Whether the app has yet to hear about the last of [shared], which it does once. */
    private var arrived = false

    private fun receive(intent: Intent) {
        opened = intent.getStringExtra("card")
        if (intent.action != Intent.ACTION_SEND) return
        // Any app can send this, so what it holds may not be an address at all.
        val uri = try {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra<Parcelable>(Intent.EXTRA_STREAM) as? Uri
        } catch (_: RuntimeException) { null } ?: return
        // Only what another app lends out. SimpanQR could read its own files for anyone who named them.
        val owner = uri.authority?.substringAfterLast('@') ?: return
        if (uri.scheme != "content") return
        if (owner.startsWith(packageName)) {
            // Choosing SimpanQR in its own share sheet closes that without an answer, and the app would wait for one.
            @Suppress("DEPRECATION")
            if (sharing) onActivityResult(SHARE,RESULT_CANCELED,null)
            return
        }
        shared.add(uri)
        arrived = true
    }

    /** Whether the share sheet is open. */
    private var sharing = false

    @Suppress("OVERRIDE_DEPRECATION", "DEPRECATION")
    override fun startActivityForResult(intent: Intent, code: Int, options: Bundle?) {
        if (code == SHARE) {
            sharing = true
            // Your own card has no reason to come back to SimpanQR.
            intent.putExtra(Intent.EXTRA_EXCLUDE_COMPONENTS,arrayOf(ComponentName(this,MainActivity::class.java)))
        }
        super.startActivityForResult(intent,code,options)
    }

    @Suppress("OVERRIDE_DEPRECATION", "DEPRECATION")
    override fun onActivityResult(code: Int, result: Int, data: Intent?) {
        if (code == SHARE) sharing = false
        super.onActivityResult(code,result,data)
    }

    /** Reads off the main thread, because the other app may still be downloading the image. */
    private fun read(uri: Uri, reply: MethodChannel.Result) = thread {
        val bytes = try {
            contentResolver.openInputStream(uri)!!.use { input ->
                val all = ByteArrayOutputStream()
                val part = ByteArray(64 * 1024)
                while (true) {
                    val count = input.read(part)
                    if (count < 0) break
                    all.write(part,0,count)
                    if (all.size() > LIMIT) throw IOException()
                }
                all.toByteArray()
            }
        } catch (_: Exception) { null }
        runOnUiThread {
            if (bytes == null) reply.error("platform","Operation failed",null) else reply.success(bytes)
        }
    }

    override fun onCreate(state: Bundle?) {
        // Reopening from the task switcher repeats the old tap or share, which must not count again.
        if (state == null && intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0)
            receive(intent)
        super.onCreate(state)
        // Versions up to 1.4.1 kept the QR images for all widgets here. Each now has its own.
        AtomicFile(File(noBackupFilesDir,"playlists")).delete()
        // Screenshots are allowed, but the task switcher must not show cards.
        if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        receive(intent)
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

    // Not made until the wallet asks, so the widget pop-up never contacts Google Play.
    private val shop = lazy { Shop(this) }

    override fun onDestroy() {
        if (shop.isInitialized()) shop.value.close()
        super.onDestroy()
    }

    /** An image waiting for the storage permission, which only Android 9 and older ask for. */
    private var unsaved: Pair<ByteArray, MethodChannel.Result>? = null

    private fun save(png: ByteArray, reply: MethodChannel.Result) {
        val permission = Manifest.permission.WRITE_EXTERNAL_STORAGE
        if (Build.VERSION.SDK_INT < 29 && checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
            unsaved?.second?.success(false)
            unsaved = png to reply
            requestPermissions(arrayOf(permission),STORAGE)
            return
        }
        store(png)
        reply.success(true)
    }

    private fun store(png: ByteArray) {
        val name = "SimpanQR-${System.currentTimeMillis()}.png"
        if (Build.VERSION.SDK_INT < 29) {
            @Suppress("DEPRECATION")
            val folder = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),"SimpanQR")
            folder.mkdirs()
            val file = File(folder,name)
            file.writeBytes(png)
            MediaScannerConnection.scanFile(this,arrayOf(file.path),arrayOf("image/png"),null)
            return
        }
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME,name)
            put(MediaStore.Images.Media.MIME_TYPE,"image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH,Environment.DIRECTORY_PICTURES + "/SimpanQR")
            put(MediaStore.Images.Media.IS_PENDING,1)
        }
        val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI,values)!!
        try {
            contentResolver.openOutputStream(uri)!!.use { it.write(png) }
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING,0)
            contentResolver.update(uri,values,null,null)
        } catch (e: Exception) {
            contentResolver.delete(uri,null,null)
            throw e
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(code,permissions,results)
        if (code != STORAGE) return
        val (png, reply) = unsaved ?: return
        unsaved = null
        if (results.firstOrNull() != PackageManager.PERMISSION_GRANTED) return reply.success(false)
        try {
            store(png)
            reply.success(true)
        } catch (_: Exception) { reply.error("platform","Operation failed",null) }
    }

    private companion object {
        const val STORAGE = 28

        /** What share_plus calls its share sheet. */
        const val SHARE = 0x5873

        /** The same as the limit for picked files. */
        const val LIMIT = 20 * 1024 * 1024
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
                    "save" -> save(call.arguments as ByteArray,reply)
                    "opened" -> reply.success(opened.also { opened = null })
                    "owned" -> shop.value.owned(reply)
                    "price" -> shop.value.price(reply)
                    "buy" -> shop.value.buy(reply)
                    "arrived" -> reply.success(arrived.also { arrived = false })
                    "shared" -> {
                        val uri = shared.removeFirstOrNull()
                        if (uri == null) reply.success(null) else read(uri,reply)
                    }
                    // Only SimpanQR's own pages. The browser goes online, not the app.
                    "page" -> {
                        val page = call.arguments as String
                        require(page in setOf("privacy","terms","support"))
                        startActivity(Intent(Intent.ACTION_VIEW,
                            Uri.parse("https://simpanqr.danishaiman.com/$page.html")))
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
