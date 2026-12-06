package com.zantech.winkwheelie

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Matrix
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.util.Size
import android.view.Surface
import android.view.WindowManager
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult
import io.flutter.plugin.common.EventChannel
import io.flutter.view.TextureRegistry
import java.nio.ByteBuffer
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Pengelola pipeline Vision Native berlatensi rendah:
 * - CameraX Preview beresolusi HD (720x1280) dirender langsung ke GPU Texture Flutter
 *   (zero-copy ke Dart) agar tampilan full-screen background kamera tajam.
 * - CameraX ImageAnalysis beresolusi ringan (320x240) dengan reusable Bitmap buffer
 *   mengalirkan frame ke MediaPipe Face Landmarker tanpa alokasi memori berulang (bebas GC spike).
 * - Hanya angka blendshape `eyeBlinkLeft` & `eyeBlinkRight` (~40 byte) yang dikirim ke Flutter.
 * - Aman terhadap race condition multi-thread (`landmarkerLock`) & rotasi layar Android 15/16.
 */
class FaceBlinkVisionManager(
    private val context: Context,
    private val lifecycleOwner: LifecycleOwner,
    private val textureRegistry: TextureRegistry,
) {
    companion object {
        private const val TAG = "FaceBlinkVisionManager"
        private const val MODEL_ASSET_PATH = "face_landmarker.task"
        private const val PREVIEW_TARGET_WIDTH = 720
        private const val PREVIEW_TARGET_HEIGHT = 1280
        private const val ANALYSIS_TARGET_WIDTH = 320
        private const val ANALYSIS_TARGET_HEIGHT = 240
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val analysisExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val isRunning = AtomicBoolean(false)
    private val isStarting = AtomicBoolean(false)
    private val landmarkerLock = Any()

    private var eventSink: EventChannel.EventSink? = null
    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var previewSurface: Surface? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private var previewUseCase: Preview? = null
    private var imageAnalysisUseCase: ImageAnalysis? = null
    private var faceLandmarker: FaceLandmarker? = null
    private var lastDisplayWidth: Int = PREVIEW_TARGET_WIDTH
    private var lastDisplayHeight: Int = PREVIEW_TARGET_HEIGHT

    // Buffer bitmap yang dipakai ulang di single-thread analysisExecutor untuk mencegah GC spike
    private var reusableRawBitmap: Bitmap? = null
    private var reusableOrientedBitmap: Bitmap? = null
    private var reusableCanvas: Canvas? = null
    private var reusableRowBuffer: ByteArray? = null
    private var reusableCompactBuffer: ByteBuffer? = null
    private val transformMatrix = Matrix()

    fun setEventSink(sink: EventChannel.EventSink?) {
        eventSink = sink
    }

    /**
     * Memperbarui target rotasi CameraX saat orientasi layar atau ukuran jendela berubah (landscape/tablet).
     */
    fun updateDisplayRotation() {
        val rotation = getCurrentDisplayRotation()
        previewUseCase?.targetRotation = rotation
        imageAnalysisUseCase?.targetRotation = rotation
    }

    /**
     * Memulai kamera depan & MediaPipe Face Landmarker lalu mengembalikan metadata tekstur GPU.
     */
    fun startTracking(
        onSuccess: (Map<String, Any>) -> Unit,
        onError: (String, String) -> Unit,
    ) {
        if (isRunning.get() && textureEntry != null) {
            onSuccess(
                mapOf(
                    "state" to "running",
                    "textureId" to textureEntry!!.id(),
                    "previewWidth" to lastDisplayWidth,
                    "previewHeight" to lastDisplayHeight,
                )
            )
            return
        }

        if (!isStarting.compareAndSet(false, true)) {
            onError("ALREADY_STARTING", "Kamera sedang dalam proses inisialisasi.")
            return
        }

        try {
            initFaceLandmarker()
        } catch (e: Throwable) {
            isStarting.set(false)
            Log.e(TAG, "Gagal inisialisasi MediaPipe FaceLandmarker", e)
            onError("MEDIAPIPE_INIT_ERROR", "Gagal memuat model MediaPipe: ${e.message}")
            return
        }

        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        cameraProviderFuture.addListener(
            {
                // Guard penting: batalkan pengikatan kamera jika stopTracking() dipanggil selama menunggu future
                if (!isStarting.get()) {
                    return@addListener
                }

                try {
                    val provider = cameraProviderFuture.get()
                    cameraProvider = provider

                    val entry = textureRegistry.createSurfaceTexture()
                    textureEntry = entry
                    val surfaceTexture = entry.surfaceTexture()
                    surfaceTexture.setDefaultBufferSize(PREVIEW_TARGET_WIDTH, PREVIEW_TARGET_HEIGHT)

                    val displayRotation = getCurrentDisplayRotation()

                    val previewResolutionSelector = ResolutionSelector.Builder()
                        .setResolutionStrategy(
                            ResolutionStrategy(
                                Size(PREVIEW_TARGET_WIDTH, PREVIEW_TARGET_HEIGHT),
                                ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                            )
                        )
                        .build()

                    val analysisResolutionSelector = ResolutionSelector.Builder()
                        .setResolutionStrategy(
                            ResolutionStrategy(
                                Size(ANALYSIS_TARGET_WIDTH, ANALYSIS_TARGET_HEIGHT),
                                ResolutionStrategy.FALLBACK_RULE_CLOSEST_HIGHER_THEN_LOWER
                            )
                        )
                        .build()

                    val preview = Preview.Builder()
                        .setResolutionSelector(previewResolutionSelector)
                        .setTargetRotation(displayRotation)
                        .build()
                    previewUseCase = preview

                    preview.setSurfaceProvider { request ->
                        val size = request.resolution
                        surfaceTexture.setDefaultBufferSize(size.width, size.height)
                        previewSurface?.release()
                        val surface = Surface(surfaceTexture)
                        previewSurface = surface
                        request.provideSurface(
                            surface,
                            ContextCompat.getMainExecutor(context)
                        ) {
                            surface.release()
                        }
                    }

                    val imageAnalysis = ImageAnalysis.Builder()
                        .setResolutionSelector(analysisResolutionSelector)
                        .setTargetRotation(displayRotation)
                        .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                        .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
                        .build()
                    imageAnalysisUseCase = imageAnalysis

                    imageAnalysis.setAnalyzer(analysisExecutor) { imageProxy ->
                        analyzeFrame(imageProxy)
                    }

                    val cameraSelector = if (provider.hasCamera(CameraSelector.DEFAULT_FRONT_CAMERA)) {
                        CameraSelector.DEFAULT_FRONT_CAMERA
                    } else if (provider.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA)) {
                        CameraSelector.DEFAULT_BACK_CAMERA
                    } else {
                        isStarting.set(false)
                        stopTracking()
                        onError("NO_CAMERA", "Perangkat ini tidak memiliki kamera yang tersedia.")
                        return@addListener
                    }

                    provider.unbindAll()
                    val camera = provider.bindToLifecycle(
                        lifecycleOwner,
                        cameraSelector,
                        preview,
                        imageAnalysis
                    )

                    val resolvedSize = preview.resolutionInfo?.resolution
                    val relativeRotation = camera.cameraInfo.getSensorRotationDegrees(displayRotation)
                    val rawW = resolvedSize?.width ?: PREVIEW_TARGET_WIDTH
                    val rawH = resolvedSize?.height ?: PREVIEW_TARGET_HEIGHT
                    val isRotated = relativeRotation == 90 || relativeRotation == 270
                    val displayW = if (isRotated) rawH else rawW
                    val displayH = if (isRotated) rawW else rawH
                    lastDisplayWidth = displayW
                    lastDisplayHeight = displayH

                    isRunning.set(true)
                    isStarting.set(false)
                    onSuccess(
                        mapOf(
                            "state" to "running",
                            "textureId" to entry.id(),
                            "previewWidth" to displayW,
                            "previewHeight" to displayH,
                        )
                    )
                } catch (e: Exception) {
                    isStarting.set(false)
                    Log.e(TAG, "Gagal mengikat CameraX", e)
                    stopTracking()
                    onError("CAMERA_BIND_ERROR", "Gagal menyalakan kamera: ${e.message}")
                }
            },
            ContextCompat.getMainExecutor(context)
        )
    }

    /**
     * Menghentikan kamera dan membebaskan resource secara aman terhadap thread analisis.
     */
    fun stopTracking() {
        isRunning.set(false)
        isStarting.set(false)
        try {
            cameraProvider?.unbindAll()
        } catch (e: Exception) {
            Log.w(TAG, "Peringatan saat unbind CameraX: ${e.message}")
        }
        previewUseCase = null
        imageAnalysisUseCase = null

        // Sinkronisasi penutupan FaceLandmarker agar tidak pernah bentrok dengan detectAsync() (bebas SIGSEGV)
        synchronized(landmarkerLock) {
            try {
                faceLandmarker?.close()
            } catch (e: Exception) {
                Log.w(TAG, "Peringatan saat menutup FaceLandmarker: ${e.message}")
            }
            faceLandmarker = null
        }

        previewSurface?.release()
        previewSurface = null
        textureEntry?.release()
        textureEntry = null
    }

    /**
     * Dipanggil saat Activity dihancurkan untuk menutup thread pool & buffer secara bersih.
     */
    fun dispose() {
        stopTracking()
        analysisExecutor.execute {
            reusableRawBitmap?.recycle()
            reusableRawBitmap = null
            reusableOrientedBitmap?.recycle()
            reusableOrientedBitmap = null
            reusableCanvas = null
            reusableRowBuffer = null
            reusableCompactBuffer = null
        }
        analysisExecutor.shutdown()
    }

    private fun getCurrentDisplayRotation(): Int {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                context.display?.rotation ?: Surface.ROTATION_0
            } else {
                @Suppress("DEPRECATION")
                val wm = context.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
                @Suppress("DEPRECATION")
                wm?.defaultDisplay?.rotation ?: Surface.ROTATION_0
            }
        } catch (_: Exception) {
            Surface.ROTATION_0
        }
    }

    private fun initFaceLandmarker() {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath(MODEL_ASSET_PATH)
            .build()

        val options = FaceLandmarker.FaceLandmarkerOptions.builder()
            .setBaseOptions(baseOptions)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setNumFaces(1)
            .setMinFaceDetectionConfidence(0.45f)
            .setMinFacePresenceConfidence(0.45f)
            .setMinTrackingConfidence(0.45f)
            .setOutputFaceBlendshapes(true)
            .setResultListener { result, _ ->
                emitBlinkTelemetry(result)
            }
            .setErrorListener { error ->
                Log.e(TAG, "Error inferensi MediaPipe: ${error.message}")
            }
            .build()

        synchronized(landmarkerLock) {
            faceLandmarker?.close()
            faceLandmarker = FaceLandmarker.createFromOptions(context, options)
        }
    }

    private fun analyzeFrame(imageProxy: ImageProxy) {
        if (!isRunning.get()) {
            imageProxy.close()
            return
        }

        try {
            val frameTimeMs = SystemClock.uptimeMillis()
            val width = imageProxy.width
            val height = imageProxy.height
            val rotationDegrees = imageProxy.imageInfo.rotationDegrees

            val rawBmp = ensureRawBitmap(width, height)
            imageProxy.use { proxy ->
                copyRgbaPlaneToBitmap(proxy, rawBmp, width, height)
            }

            val swapDims = rotationDegrees == 90 || rotationDegrees == 270
            val outW = if (swapDims) height else width
            val outH = if (swapDims) width else height
            val orientedBmp = ensureOrientedBitmap(outW, outH)
            val canvas = reusableCanvas!!

            transformMatrix.reset()
            transformMatrix.postTranslate(-width / 2f, -height / 2f)
            transformMatrix.postRotate(rotationDegrees.toFloat())
            // Mirror horizontal agar koordinat wajah sejajar dengan kamera depan
            transformMatrix.postScale(-1f, 1f)
            transformMatrix.postTranslate(outW / 2f, outH / 2f)

            canvas.drawBitmap(rawBmp, transformMatrix, null)

            val mpImage = BitmapImageBuilder(orientedBmp).build()
            synchronized(landmarkerLock) {
                val landmarker = faceLandmarker
                if (isRunning.get() && landmarker != null) {
                    landmarker.detectAsync(mpImage, frameTimeMs)
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Gagal memproses frame kamera: ${e.message}")
            try {
                imageProxy.close()
            } catch (_: Exception) {
            }
        }
    }

    /**
     * Menyalin buffer RGBA dari CameraX ke Bitmap secara aman termasuk pada chipset dengan row padding.
     */
    private fun copyRgbaPlaneToBitmap(
        proxy: ImageProxy,
        target: Bitmap,
        width: Int,
        height: Int,
    ) {
        val plane = proxy.planes[0]
        val buffer = plane.buffer
        buffer.rewind()

        val rowBytes = width * 4
        val rowStride = plane.rowStride
        if (rowStride == rowBytes) {
            target.copyPixelsFromBuffer(buffer)
            return
        }

        // Beberapa perangkat (MediaTek/Exynos) menambahkan padding per baris pada buffer RGBA
        val totalBytes = rowBytes * height
        val compact = reusableCompactBuffer?.takeIf { it.capacity() >= totalBytes }
            ?: ByteBuffer.allocateDirect(totalBytes).also { reusableCompactBuffer = it }
        compact.clear()

        val rowBuf = reusableRowBuffer?.takeIf { it.size >= rowBytes }
            ?: ByteArray(rowBytes).also { reusableRowBuffer = it }

        for (y in 0 until height) {
            val rowStart = y * rowStride
            if (rowStart + rowBytes <= buffer.limit()) {
                buffer.position(rowStart)
                buffer.get(rowBuf, 0, rowBytes)
                compact.put(rowBuf, 0, rowBytes)
            }
        }
        compact.rewind()
        target.copyPixelsFromBuffer(compact)
    }

    private fun ensureRawBitmap(width: Int, height: Int): Bitmap {
        val existing = reusableRawBitmap
        if (existing != null && !existing.isRecycled && existing.width == width && existing.height == height) {
            return existing
        }
        existing?.recycle()
        return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also {
            reusableRawBitmap = it
        }
    }

    private fun ensureOrientedBitmap(width: Int, height: Int): Bitmap {
        val existing = reusableOrientedBitmap
        if (existing != null && !existing.isRecycled && existing.width == width && existing.height == height) {
            return existing
        }
        existing?.recycle()
        return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also {
            reusableOrientedBitmap = it
            reusableCanvas = Canvas(it)
        }
    }

    private fun emitBlinkTelemetry(result: FaceLandmarkerResult) {
        val sink = eventSink ?: return
        val nowMs = SystemClock.uptimeMillis()
        val latencyMs = (nowMs - result.timestampMs()).coerceAtLeast(0L).toDouble()

        val blendshapesOptional = result.faceBlendshapes()
        val hasFace = blendshapesOptional.isPresent && blendshapesOptional.get().isNotEmpty()

        var eyeBlinkLeft = 0.0
        var eyeBlinkRight = 0.0

        if (hasFace) {
            val categories = blendshapesOptional.get()[0]
            for (category in categories) {
                when (category.categoryName()) {
                    "eyeBlinkLeft" -> eyeBlinkLeft = category.score().toDouble()
                    "eyeBlinkRight" -> eyeBlinkRight = category.score().toDouble()
                }
            }
        }

        val payload = mapOf(
            "eyeBlinkLeft" to eyeBlinkLeft,
            "eyeBlinkRight" to eyeBlinkRight,
            "faceDetected" to hasFace,
            "timestampMs" to nowMs,
            "inferenceLatencyMs" to latencyMs,
        )

        mainHandler.post {
            eventSink?.success(payload)
        }
    }
}
