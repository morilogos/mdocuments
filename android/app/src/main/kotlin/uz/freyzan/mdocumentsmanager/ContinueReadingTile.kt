package uz.freyzan.mdocumentsmanager

import android.app.PendingIntent
import android.app.StatusBarManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

object ContinueReadingTileBridge {
    const val CHANNEL = "uz.freyzan.mdocumentsmanager/continue_reading_tile"
    const val EXTRA_DOCUMENT_PATH = "uz.freyzan.mdocumentsmanager.DOCUMENT_PATH"

    private var channel: MethodChannel? = null
    private var engine: FlutterEngine? = null

    fun register(context: Context, flutterEngine: FlutterEngine) {
        val app = context.applicationContext
        engine = flutterEngine
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "canRequest" -> result.success(canRequest())
                "requestAdd" -> requestAdd(
                    app,
                    call.argument<String>("label").orEmpty(),
                    result,
                )
                "update" -> {
                    update(
                        app,
                        call.argument<String>("path"),
                        call.argument<String>("title"),
                        ContinueReadingProgress.from(call),
                    )
                    result.success(null)
                }
                "canPinWidget" -> result.success(ContinueReadingWidget.canPin(app))
                "pinWidget" -> result.success(ContinueReadingWidget.pin(app))
                "takeOpen" -> result.success(ContinueReadingTileStore.takePending(app))
                else -> result.notImplemented()
            }
        }
    }

    fun unregister(flutterEngine: FlutterEngine) {
        if (engine !== flutterEngine) return
        channel?.setMethodCallHandler(null)
        channel = null
        engine = null
    }

    fun storeLaunchIntent(context: Context, intent: Intent?): Boolean {
        val path = intent?.getStringExtra(EXTRA_DOCUMENT_PATH)
        if (path.isNullOrBlank()) return false
        intent.removeExtra(EXTRA_DOCUMENT_PATH)
        ContinueReadingTileStore.savePending(context, path)
        return true
    }

    fun handleNewIntent(context: Context, intent: Intent?) {
        if (storeLaunchIntent(context, intent)) channel?.invokeMethod("opened", null)
    }

    private fun update(
        context: Context,
        path: String?,
        title: String?,
        progress: ContinueReadingProgress,
    ) {
        ContinueReadingTileStore.save(context, path, title)
        ContinueReadingWidgetStore.save(context, progress)
        TileService.requestListeningState(
            context,
            ComponentName(context, ContinueReadingTileService::class.java),
        )
        ContinueReadingWidget.refresh(context)
    }

    private fun canRequest(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU

    private fun requestAdd(context: Context, label: String, result: MethodChannel.Result) {
        if (!canRequest()) {
            result.success("error")
            return
        }
        try {
            val manager = context.getSystemService(StatusBarManager::class.java)
            manager.requestAddTileService(
                ComponentName(context, ContinueReadingTileService::class.java),
                label.ifBlank { context.getString(R.string.continue_reading_tile_label) },
                Icon.createWithResource(context, R.drawable.ic_continue_reading_tile),
                context.mainExecutor,
            ) { code ->
                result.success(
                    when (code) {
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED -> "added"
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED -> "already_added"
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_NOT_ADDED -> "not_added"
                        else -> "error"
                    },
                )
            }
        } catch (_: Exception) {
            result.success("error")
        }
    }
}

class ContinueReadingTileService : TileService() {
    override fun onTileAdded() {
        super.onTileAdded()
        updateTileState()
    }

    override fun onStartListening() {
        super.onStartListening()
        updateTileState()
    }

    override fun onClick() {
        super.onClick()
        val path = ContinueReadingTileStore.path(this)
        if (path == null) {
            updateTileState()
            return
        }
        ContinueReadingTileStore.savePending(this, path)
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra(ContinueReadingTileBridge.EXTRA_DOCUMENT_PATH, path)
        }
        if (isLocked) unlockAndRun { openApp(intent) } else openApp(intent)
    }

    @Suppress("DEPRECATION")
    private fun openApp(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(
                PendingIntent.getActivity(
                    this,
                    0,
                    intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
        } else {
            startActivityAndCollapse(intent)
        }
    }

    private fun updateTileState() {
        val tile = qsTile ?: return
        val hasDocument = ContinueReadingTileStore.path(this) != null
        val title = ContinueReadingTileStore.title(this)
        val label = title ?: getString(R.string.continue_reading_tile_label)
        val subtitle = getString(
            if (hasDocument) R.string.continue_reading_tile_subtitle
            else R.string.continue_reading_tile_empty,
        )

        tile.label = label
        tile.icon = Icon.createWithResource(this, R.drawable.ic_continue_reading_tile)
        tile.state = if (hasDocument) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) tile.subtitle = subtitle
        tile.contentDescription = "$label. $subtitle"
        tile.updateTile()
    }
}
