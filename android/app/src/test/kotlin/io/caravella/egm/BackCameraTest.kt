package io.caravella.egm

import android.content.Intent
import android.provider.MediaStore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class BackCameraTest {
    private val useFront = "android.intent.extra.USE_FRONT_CAMERA"

    @Test
    fun `photo and video captures ask for the back camera`() {
        for (action in listOf(
            MediaStore.ACTION_IMAGE_CAPTURE,
            MediaStore.ACTION_VIDEO_CAPTURE,
        )) {
            val intent = Intent(action).also(BackCamera::request)
            assertFalse(intent.getBooleanExtra(useFront, true))
            assertEquals("rear", intent.getStringExtra("camerafacing"))
        }
    }

    @Test
    fun `the front camera and other intents are left alone`() {
        val front = Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(useFront, true)
        BackCamera.request(front)
        assertTrue(front.getBooleanExtra(useFront, false))
        assertFalse(front.hasExtra("camerafacing"))

        val gallery = Intent(Intent.ACTION_PICK).also(BackCamera::request)
        assertFalse(gallery.hasExtra(useFront))
    }
}
