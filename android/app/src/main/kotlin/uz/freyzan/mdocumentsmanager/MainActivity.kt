package uz.freyzan.mdocumentsmanager

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var playUpdates: PlayUpdatesBridge? = null
    private var deviceDocuments: DeviceDocumentsBridge? = null
    private var video: VideoBridge? = null
    private var audio: AudioBridge? = null
    private var libraryDownloads: LibraryDownloadBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Preserve cold widget launches before Dart can receive channel events.
        ContinueReadingLaunch.capture(this, intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_PROFILE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> result.success(readDeviceProfile())
                    else -> result.notImplemented()
                }
            }
        ContinueReadingTileBridge.register(this, flutterEngine)
        playUpdates = PlayUpdatesBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        deviceDocuments = DeviceDocumentsBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        video = VideoBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        audio = AudioBridge(flutterEngine.dartExecutor.binaryMessenger)
        libraryDownloads = LibraryDownloadBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        playUpdates?.dispose()
        playUpdates = null
        deviceDocuments?.dispose()
        deviceDocuments = null
        video?.dispose()
        video = null
        audio?.dispose()
        audio = null
        libraryDownloads?.dispose()
        libraryDownloads = null
        ContinueReadingTileBridge.unregister(flutterEngine)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("Flutter delivers picker results through onActivityResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (deviceDocuments?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (ContinueReadingLaunch.capture(this, intent)) ContinueReadingTileBridge.notifyOpened()
    }

    private fun readDeviceProfile(): Map<String, Any> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memory = ActivityManager.MemoryInfo().also(activityManager::getMemoryInfo)
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        return mapOf(
            "totalMemoryBytes" to memory.totalMem,
            "lowRamDevice" to activityManager.isLowRamDevice,
            "powerSaveMode" to power.isPowerSaveMode,
            "androidSdk" to Build.VERSION.SDK_INT,
            "androidRelease" to Build.VERSION.RELEASE,
            "vulkanVersion" to vulkanVersion(),
        )
    }

    private fun vulkanVersion(): Int =
        packageManager.systemAvailableFeatures
            .firstOrNull { it.name == PackageManager.FEATURE_VULKAN_HARDWARE_VERSION }
            ?.version ?: 0

    private companion object {
        const val DEVICE_PROFILE_CHANNEL = "uz.freyzan.mdocumentsmanager/device_profile"
    }
}
