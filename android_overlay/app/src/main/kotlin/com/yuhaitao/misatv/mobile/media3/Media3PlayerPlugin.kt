package com.yuhaitao.misatv.mobile.media3

import android.app.Activity
import android.app.PictureInPictureParams
import android.content.Context
import android.os.Build
import android.view.View
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

private const val VIEW_TYPE = "misatv/media3_view"

class Media3PlayerPlugin : FlutterPlugin {
    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        binding.platformViewRegistry.registerViewFactory(
            VIEW_TYPE,
            Media3PlayerViewFactory(binding.binaryMessenger),
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit
}

class Media3PlayerViewFactory(private val messenger: BinaryMessenger) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        Media3PlatformView(context, messenger, viewId)
}

class Media3PlatformView(
    private val context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
) : PlatformView, MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "misatv/media3/player_$viewId")
    private val player: ExoPlayer
    private val playerView: PlayerView

    init {
        val dataSourceFactory = DefaultHttpDataSource.Factory()
            .setUserAgent("MisaTV-Flutter/1.0 (Android)")
            .setAllowCrossProtocolRedirects(true)
        player = ExoPlayer.Builder(context)
            .setMediaSourceFactory(
                DefaultMediaSourceFactory(context).setDataSourceFactory(dataSourceFactory)
            )
            .build()
        playerView = PlayerView(context).apply {
            player = this@Media3PlatformView.player
            useController = false
            resizeMode = AspectRatioFrameLayout.RESIZE_MODE_FIT
            setKeepScreenOn(true)
        }
        player.addListener(object : Player.Listener {
            override fun onIsPlayingChanged(isPlaying: Boolean) {
                runCatching { channel.invokeMethod("playingChanged", isPlaying) }
            }

            override fun onPlaybackStateChanged(playbackState: Int) {
                if (playbackState == Player.STATE_ENDED) {
                    runCatching { channel.invokeMethod("ended", null) }
                }
            }
        })
        channel.setMethodCallHandler(this)
    }

    override fun getView(): View = playerView

    override fun dispose() {
        channel.setMethodCallHandler(null)
        player.release()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setUrl" -> {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.error("BAD_URL", "播放地址为空", null)
                } else {
                    player.setMediaItem(MediaItem.fromUri(url))
                    player.prepare()
                    result.success(null)
                }
            }
            "play" -> {
                player.play()
                result.success(null)
            }
            "pause" -> {
                player.pause()
                result.success(null)
            }
            "seekTo" -> {
                val ms = call.argument<Number>("ms")?.toLong() ?: 0L
                player.seekTo(ms)
                result.success(null)
            }
            "setSpeed" -> {
                val speed = call.argument<Number>("speed")?.toFloat() ?: 1f
                player.playbackParameters = PlaybackParameters(speed)
                result.success(null)
            }
            "isPlaying" -> result.success(player.isPlaying)
            "getPosition" -> result.success(player.currentPosition)
            "getDuration" -> result.success(
                if (player.duration == C.TIME_UNSET) 0L else player.duration
            )
            "enterPip" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    (context as? Activity)?.enterPictureInPictureMode(
                        PictureInPictureParams.Builder().build()
                    )
                }
                result.success(null)
            }
            "release" -> result.success(null)
            else -> result.notImplemented()
        }
    }
}
