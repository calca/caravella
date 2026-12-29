package io.caravella.egm

import android.content.Intent
import android.provider.MediaStore

/**
 * Asks the camera app for the back camera.
 *
 * image_picker says something only when it wants the front one; without a
 * word the camera app opens on the last one used, so a receipt could start
 * on the selfie camera. Android has no public extra for this: these are the
 * ones camera apps read (AOSP, Google, Samsung), and those they don't know
 * are ignored.
 */
object BackCamera {
    private const val USE_FRONT = "android.intent.extra.USE_FRONT_CAMERA"

    private val captures = setOf(
        MediaStore.ACTION_IMAGE_CAPTURE,
        MediaStore.ACTION_VIDEO_CAPTURE,
    )

    /** Adds the request to a photo or video capture that doesn't ask for
     *  the front camera; any other intent stays as it is. */
    fun request(intent: Intent) {
        if (intent.action !in captures) return
        if (intent.getBooleanExtra(USE_FRONT, false)) return
        intent.putExtra(USE_FRONT, false)
        // Camera.CameraInfo.CAMERA_FACING_BACK, as AOSP's camera reads it.
        intent.putExtra("android.intent.extras.CAMERA_FACING", 0)
        intent.putExtra("android.intent.extras.LENS_FACING_BACK", 1)
        intent.putExtra("camerafacing", "rear")
    }
}
