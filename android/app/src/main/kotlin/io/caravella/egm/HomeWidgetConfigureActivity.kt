package io.caravella.egm

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * The widget's setup (#863, canvas WidgetConfA): a sheet over the launcher,
 * drawn by Flutter on the `widgetConfigMain` entrypoint, with the app's
 * groups (photo or color, my balance), a background slider and a live
 * preview of the widget. Started by the launcher when the widget is added
 * and by the widget's pencil to change it.
 *
 * Arguments to Dart: the widget's group id (empty for a new one), its
 * background opacity, its size in dp and whether the wallpaper wants dark
 * text ("dark") or white ("light"), then the "+" button's fill and text
 * colors as ARGB ints (empty without a system palette). Dart answers on [CHANNEL] with
 * `save` (the choice) or `cancel`.
 */
class HomeWidgetConfigureActivity : FlutterActivity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        super.onCreate(savedInstanceState)
        WindowCompat.enableEdgeToEdge(window)
        // Leaving without saving (back, a tap on the launcher) cancels: the
        // launcher then drops a widget it was adding.
        setResult(Activity.RESULT_CANCELED, resultIntent())
        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) finish()
    }

    override fun getDartEntrypointFunctionName(): String = "widgetConfigMain"

    override fun getDartEntrypointArgs(): List<String> {
        val config = HomeWidgetPrefs.getWidgetConfig(this, appWidgetId)
        val options = AppWidgetManager.getInstance(this).getAppWidgetOptions(appWidgetId)
        // Portrait: the narrowest width and the tallest height.
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        // The widget's "+" follows the system palette: the preview's too.
        val accent = widgetAccentArgb(this)
        return listOf(
            config?.groupId ?: "",
            HomeWidgetPrefs.getOpacity(this, appWidgetId).toString(),
            if (width > 0) width.toString() else "",
            if (height > 0) height.toString() else "",
            if (wallpaperPrefersDarkText(this)) "dark" else "light",
            accent?.first?.let { (it.toLong() and 0xFFFFFFFFL).toString() } ?: "",
            accent?.second?.let { (it.toLong() and 0xFFFFFFFFL).toString() } ?: "",
        )
    }

    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        val groupId = call.argument<String>("groupId")
                        val groupTitle = call.argument<String>("groupTitle")
                        if (groupId == null || groupTitle == null) {
                            result.error("ARGS", "groupId and groupTitle are needed", null)
                            return@setMethodCallHandler
                        }
                        HomeWidgetPrefs.saveWidgetConfig(
                            context = this,
                            appWidgetId = appWidgetId,
                            groupId = groupId,
                            groupTitle = groupTitle,
                            groupCurrency = call.argument<String>("groupCurrency") ?: "€",
                        )
                        HomeWidgetPrefs.saveOpacity(
                            this,
                            appWidgetId,
                            call.argument<Int>("opacity") ?: HomeWidgetPrefs.DEFAULT_OPACITY,
                        )
                        result.success(null)
                        CoroutineScope(Dispatchers.Main).launch {
                            // Redrawn before closing: from the pencil there's
                            // no refresh by the launcher to fall back on.
                            HomeWidgetProvider.updateAllWidgetsAndAwait(this@HomeWidgetConfigureActivity)
                            setResult(Activity.RESULT_OK, resultIntent())
                            finish()
                        }
                    }
                    "cancel" -> {
                        result.success(null)
                        finish()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun resultIntent() =
        Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)

    companion object {
        const val CHANNEL = "io.caravella.egm/widget_config"
    }
}
