import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/repository.dart';
import 'package:misatv_mobile/player/media3_controller.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  PlayRequest? _request;
  Media3Controller? _controller;
  int _index = 0;
  int _position = 0;
  int _duration = 0;
  int _tick = 0;
  double _speed = 1.0;
  bool _playing = false;
  bool _controls = true;
  bool _fullscreen = false;
  Timer? _timer;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    final repo = context.read<Repository>();
    _request = repo.pendingPlay;
    if (_request == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
      return;
    }
    _index = _request!.startIndex;
    _speed = repo.data.settings.speed;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.release();
    _restoreOrientation();
    super.dispose();
  }

  void _onPlatformViewCreated(int id) {
    final controller = Media3Controller(id);
    controller.setCallHandler((call) async {
      switch (call.method) {
        case 'playingChanged':
          if (mounted) setState(() => _playing = call.arguments == true);
          break;
        case 'ended':
          _onEnded();
          break;
      }
      return null;
    });
    setState(() => _controller = controller);
    _loadEpisode();
    _timer = Timer.periodic(const Duration(milliseconds: 800), (_) => _poll());
  }

  Future<void> _loadEpisode() async {
    final request = _request;
    final controller = _controller;
    if (request == null || controller == null || request.episodes.isEmpty) return;
    final index = _index.clamp(0, request.episodes.length - 1).toInt();
    final episode = request.episodes[index];
    final repo = context.read<Repository>();
    final saved = repo.data.settings.rememberProgress
        ? repo.progressOf(episode.url)
        : 0;
    try {
      await controller.setUrl(episode.url);
      await controller.setSpeed(_speed);
      if (saved > 5000) await controller.seekTo(saved);
      await controller.play();
      if (request.vod != null) repo.addHistory(request.vod!, episode);
      if (mounted) setState(() => _position = saved);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('播放失败：$e')),
        );
      }
    }
  }

  Future<void> _poll() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    try {
      final position = await controller.getPosition();
      final duration = await controller.getDuration();
      if (!mounted) return;
      setState(() {
        _position = position;
        _duration = duration;
      });
      _tick++;
      final repo = context.read<Repository>();
      if (_tick % 6 == 0 && repo.data.settings.rememberProgress) {
        final request = _request;
        if (request != null && request.episodes.isNotEmpty && position > 0) {
          repo.saveProgress(request.episodes[_index].url, position);
        }
      }
    } catch (_) {}
  }

  void _onEnded() {
    if (!mounted) return;
    final request = _request;
    if (request == null) return;
    final repo = context.read<Repository>();
    if (repo.data.settings.autoplayNext && _index < request.episodes.length - 1) {
      setState(() => _index++);
      _loadEpisode();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _seekDelta(int delta) async {
    final controller = _controller;
    if (controller == null) return;
    final target = (_position + delta).clamp(0, _duration > 0 ? _duration : 0).toInt();
    await controller.seekTo(target);
    if (mounted) setState(() => _position = target);
  }

  Future<void> _toggleFullscreen() async {
    if (_fullscreen) {
      await _restoreOrientation();
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    if (mounted) setState(() => _fullscreen = !_fullscreen);
  }

  Future<void> _restoreOrientation() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _showEpisodes() {
    final request = _request;
    if (request == null) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF202020),
      builder: (context) => ListView.builder(
        itemCount: request.episodes.length,
        itemBuilder: (context, i) => ListTile(
          title: Text(
            request.episodes[i].name,
            style: const TextStyle(color: Colors.white),
          ),
          trailing: i == _index ? const Icon(Icons.check, color: Colors.white) : null,
          onTap: () {
            Navigator.of(context).pop();
            setState(() => _index = i);
            _loadEpisode();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = _request;
    if (request == null || request.episodes.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final settings = context.watch<Repository>().data.settings;
    final episode = request.episodes[_index.clamp(0, request.episodes.length - 1).toInt()];

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: AndroidView(
              viewType: 'misatv/media3_view',
              creationParams: const {'useController': false},
              creationParamsCodec: const StandardMessageCodec(),
              onPlatformViewCreated: _onPlatformViewCreated,
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => setState(() => _controls = !_controls),
              onDoubleTapDown: (details) => _doubleTapDetails = details,
              onDoubleTap: () {
                final width = MediaQuery.sizeOf(context).width;
                final x = _doubleTapDetails?.globalPosition.dx ?? width / 2;
                _seekDelta(x < width / 2 ? -10000 : 10000);
              },
            ),
          ),
          if (_controls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xCC000000), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.title,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              episode.name,
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (settings.pipEnabled)
                        TextButton(
                          onPressed: () => _controller?.enterPip(),
                          child: const Text('画中画', style: TextStyle(color: Colors.white)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (_controls)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Color(0xDD000000)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 24, 12, 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(_formatTime(_position),
                                style: const TextStyle(color: Colors.white, fontSize: 12)),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: Colors.white,
                                  inactiveTrackColor: Colors.white54,
                                  thumbColor: Colors.white,
                                  overlayColor: Colors.white24,
                                ),
                                child: Slider(
                                  value: _position.toDouble().clamp(0, _duration > 0 ? _duration.toDouble() : 1).toDouble(),
                                  max: _duration > 0 ? _duration.toDouble() : 1,
                                  onChanged: (value) {
                                    setState(() => _position = value.toInt());
                                    _controller?.seekTo(value.toInt());
                                  },
                                ),
                              ),
                            ),
                            Text(_formatTime(_duration),
                                style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.replay_10, color: Colors.white),
                              onPressed: () => _seekDelta(-10000),
                            ),
                            IconButton(
                              icon: Icon(
                                _playing ? Icons.pause_circle : Icons.play_circle,
                                color: Colors.white,
                                size: 32,
                              ),
                              onPressed: () async {
                                if (_playing) {
                                  await _controller?.pause();
                                } else {
                                  await _controller?.play();
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.forward_10, color: Colors.white),
                              onPressed: () => _seekDelta(10000),
                            ),
                            DropdownButton<double>(
                              value: _speed,
                              dropdownColor: const Color(0xFF202020),
                              style: const TextStyle(color: Colors.white),
                              underline: const SizedBox(),
                              items: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0]
                                  .map((v) => DropdownMenuItem<double>(
                                        value: v,
                                        child: Text('${v}x'),
                                      ))
                                  .toList(),
                              onChanged: (value) async {
                                if (value == null) return;
                                setState(() => _speed = value);
                                await _controller?.setSpeed(value);
                              },
                            ),
                            if (request.episodes.length > 1)
                              TextButton(
                                onPressed: _showEpisodes,
                                child: const Text('选集', style: TextStyle(color: Colors.white)),
                              ),
                            IconButton(
                              icon: Icon(
                                _fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                                color: Colors.white,
                              ),
                              onPressed: _toggleFullscreen,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTime(int ms) {
    if (ms <= 0) return '00:00';
    final total = ms ~/ 1000;
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    return hours > 0
        ? '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
