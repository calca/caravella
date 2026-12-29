package io.caravella.gms

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodChannel

/** Registers [ReceiptCamera] on the activity the app is shown in. */
class CaravellaGmsPlugin : FlutterPlugin, ActivityAware {
    private lateinit var channel: MethodChannel
    private var binding: ActivityPluginBinding? = null
    private var camera: ReceiptCamera? = null

    override fun onAttachedToEngine(engine: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(engine.binaryMessenger, "io.caravella.gms/receipt_camera")
    }

    override fun onDetachedFromEngine(engine: FlutterPlugin.FlutterPluginBinding) = Unit

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        val camera = ReceiptCamera(binding.activity)
        binding.addActivityResultListener(camera)
        channel.setMethodCallHandler(camera)
        this.binding = binding
        this.camera = camera
    }

    override fun onDetachedFromActivity() {
        channel.setMethodCallHandler(null)
        camera?.let {
            binding?.removeActivityResultListener(it)
            it.cancel()
        }
        binding = null
        camera = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()
}
