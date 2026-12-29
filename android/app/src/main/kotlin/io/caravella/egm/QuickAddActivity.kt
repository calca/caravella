package io.caravella.egm

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.Toast
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The widget's "+" (#863): only the quick-add sheet, over the launcher,
 * without opening the app. A translucent activity in its own task, left
 * out of Recents, running Flutter on the `quickAddMain` entrypoint with
 * the group's id; it closes itself when the sheet does.
 *
 * Saved groups are kept in [changedGroups] until [MainActivity] comes to
 * the front, which tells its Flutter side to reload them: the app may be
 * open in the background, on its own engine.
 */
class QuickAddActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.enableEdgeToEdge(window)
    }

    // Photos and videos start on the back camera (image_picker launches the
    // camera app from here).
    @Deprecated("Deprecated in Java")
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        BackCamera.request(intent)
        @Suppress("DEPRECATION")
        super.startActivityForResult(intent, requestCode, options)
    }

    override fun getDartEntrypointFunctionName(): String = "quickAddMain"

    override fun getDartEntrypointArgs(): List<String> =
        listOfNotNull(intent.getStringExtra(EXTRA_GROUP_ID))

    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.transparent

    // A new engine each time: the sheet starts clean, and nothing stays in
    // memory once it's closed.
    override fun shouldAttachEngineToActivity(): Boolean = true

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "close" -> {
                        val groupId = call.argument<String>("savedGroupId")
                        val message = call.argument<String>("message")
                        if (groupId != null) {
                            synchronized(changedGroups) { changedGroups.add(groupId) }
                            HomeWidgetProvider.updateAllWidgets(applicationContext)
                        }
                        if (message != null) {
                            Toast.makeText(applicationContext, message, Toast.LENGTH_SHORT).show()
                        }
                        result.success(null)
                        finishAndRemoveTask()
                    }
                    "openApp" -> {
                        // The group is gone or archived: the app knows
                        // what to say.
                        startActivity(
                            Intent(this, MainActivity::class.java)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        result.success(null)
                        finishAndRemoveTask()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    companion object {
        const val CHANNEL = "io.caravella.egm/quick_add"
        const val EXTRA_GROUP_ID = "groupId"

        /** Groups saved here that the app's own engine hasn't reloaded. */
        private val changedGroups = mutableSetOf<String>()

        /** The groups saved since the last call, emptied. */
        fun takeChangedGroups(): List<String> = synchronized(changedGroups) {
            changedGroups.toList().also { changedGroups.clear() }
        }

        fun intent(context: Context, groupId: String): Intent =
            Intent(context, QuickAddActivity::class.java)
                .putExtra(EXTRA_GROUP_ID, groupId)
                // A fresh task each tap: never brought back half-filled.
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
    }
}
