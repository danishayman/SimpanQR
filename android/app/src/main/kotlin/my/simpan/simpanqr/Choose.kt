package my.simpan.simpanqr

import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The pop-up over the home screen that asks what a widget should show. */
class Choose : MainActivity() {
    private val id get() = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID,AppWidgetManager.INVALID_APPWIDGET_ID)
    private fun result(code: Int) = setResult(code,Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID,id))

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        // Leaving without a choice takes a new widget off the home screen again.
        result(RESULT_CANCELED)
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) finish()
    }

    override fun getInitialRoute() = "/widget"
    override fun getBackgroundMode() = BackgroundMode.transparent

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger,"my.simpan/choose").setMethodCallHandler { call, reply ->
            when(call.method) {
                "current" -> reply.success(mapOf("id" to id,"choice" to choice(this,id)))
                "close" -> {
                    if (call.arguments == true) result(RESULT_OK)
                    reply.success(null)
                    finish()
                }
                "premium" -> {
                    // Too short for a card id. The app shows Premium instead of a card.
                    startActivity(open(this).putExtra("card","premium"))
                    reply.success(null)
                    finish()
                }
                else -> reply.notImplemented()
            }
        }
    }
}
