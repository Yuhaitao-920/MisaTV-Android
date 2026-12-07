import 'package:flutter/services.dart';

/// 与 Android 原生 Media3 PlatformView 通信的控制器。
class Media3Controller {
  final MethodChannel _channel;

  Media3Controller(int viewId)
      : _channel = MethodChannel('misatv/media3/player_$viewId');

  void setCallHandler(Future<dynamic> Function(MethodCall call)? handler) =>
      _channel.setMethodCallHandler(handler);

  Future<void> setUrl(String url) =>
      _channel.invokeMethod('setUrl', {'url': url});

  Future<void> play() => _channel.invokeMethod('play');
  Future<void> pause() => _channel.invokeMethod('pause');
  Future<void> seekTo(int ms) => _channel.invokeMethod('seekTo', {'ms': ms});
  Future<void> setSpeed(double speed) =>
      _channel.invokeMethod('setSpeed', {'speed': speed});
  Future<bool> isPlaying() async =>
      (await _channel.invokeMethod<bool>('isPlaying')) ?? false;
  Future<int> getPosition() async =>
      (await _channel.invokeMethod<int>('getPosition')) ?? 0;
  Future<int> getDuration() async =>
      (await _channel.invokeMethod<int>('getDuration')) ?? 0;
  Future<void> enterPip() => _channel.invokeMethod('enterPip');
  Future<void> release() => _channel.invokeMethod('release');
}
