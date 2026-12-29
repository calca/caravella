package io.caravella.gms

import android.app.Activity
import android.content.Intent
import android.content.IntentSender
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.mlkit.vision.documentscanner.GmsDocumentScanner
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Google's document scanner, for one receipt at a time.
 *
 * `takePhoto` answers with the picture's path, null when the user closed the
 * scanner, or the error [UNAVAILABLE]: then the app opens the camera app.
 *
 * The scanner is a module Play Services downloads. Started without it, it
 * shows a download page that ends in "Something went wrong" when the download
 * can't be made, so it is only started once the module is there; until then
 * the download is asked for in the background.
 */
class ReceiptCamera(private val activity: Activity) :
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {
    private var pending: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "takePhoto") return result.notImplemented()
        if (pending != null) return result.error(UNAVAILABLE, "Already open", null)
        pending = result

        val scanner = GmsDocumentScanning.getClient(
            GmsDocumentScannerOptions.Builder()
                .setPageLimit(1)
                .setGalleryImportAllowed(false)
                .setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_JPEG)
                .setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
                .build(),
        )
        val modules = ModuleInstall.getClient(activity)
        modules.areModulesAvailable(scanner)
            .addOnSuccessListener { answer ->
                if (answer.areModulesAvailable()) {
                    open(scanner)
                } else {
                    modules.installModules(
                        ModuleInstallRequest.newBuilder().addApi(scanner).build(),
                    )
                    unavailable("Module not downloaded yet")
                }
            }
            .addOnFailureListener { unavailable(it.message) }
    }

    private fun open(scanner: GmsDocumentScanner) {
        scanner.getStartScanIntent(activity)
            .addOnSuccessListener { sender ->
                try {
                    activity.startIntentSenderForResult(sender, REQUEST, null, 0, 0, 0)
                } catch (e: IntentSender.SendIntentException) {
                    unavailable(e.message)
                }
            }
            .addOnFailureListener { unavailable(it.message) }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST) return false
        val scan = data?.takeIf { resultCode == Activity.RESULT_OK }
            ?.let(GmsDocumentScanningResult::fromActivityResultIntent)
        finish { it.success(scan?.pages?.firstOrNull()?.imageUri?.path) }
        return true
    }

    /** The activity is going away: nothing will answer any more. */
    fun cancel() = finish { it.success(null) }

    private fun unavailable(message: String?) = finish { it.error(UNAVAILABLE, message, null) }

    private fun finish(answer: (MethodChannel.Result) -> Unit) {
        val result = pending ?: return
        pending = null
        answer(result)
    }

    private companion object {
        const val UNAVAILABLE = "unavailable"
        const val REQUEST = 0xCA7A
    }
}
