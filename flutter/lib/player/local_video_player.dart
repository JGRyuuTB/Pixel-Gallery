import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:vlc_player/vlc_player.dart';

class LocalVideoPlayer extends StatefulWidget {
  const LocalVideoPlayer({super.key, required this.asset});

  final AssetEntity asset;

  @override
  State<LocalVideoPlayer> createState() => _LocalVideoPlayerState();
}

class _LocalVideoPlayerState extends State<LocalVideoPlayer> {
  late final VlcPlayerController _controller = VlcPlayerController();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _openLocalFile();
  }

  Future<void> _openLocalFile() async {
    try {
      final file = await widget.asset.file;
      if (file == null) throw StateError('El archivo multimedia ya no está disponible.');
      await _controller.setMedia(
        VlcMediaSource(uri: Uri.file(file.path)),
        autoPlay: true,
      );
    } catch (error) {
      _error = 'No se pudo abrir el vídeo local: $error';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.asset.title ?? 'Vídeo'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VlcPlayer(
                        controller: _controller,
                        backgroundColor: Colors.black,
                        fit: VlcVideoFit.contain,
                      ),
                      if (_loading) const CircularProgressIndicator(),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(_error!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<VlcPlayerValue>(
              valueListenable: _controller,
              builder: (context, value, child) {
                final duration = value.duration.inMilliseconds;
                final position = value.position.inMilliseconds.clamp(0, duration > 0 ? duration : 0);
                final max = duration > 0 ? duration.toDouble() : 1.0;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Column(
                    children: [
                      Slider(
                        min: 0,
                        max: max,
                        value: position.toDouble().clamp(0, max),
                        onChanged: value.isSeekable && duration > 0
                            ? (v) => _controller.seekTo(Duration(milliseconds: v.round()))
                            : null,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            color: Colors.white,
                            onPressed: value.isReady
                                ? () => value.isPlaying ? _controller.pause() : _controller.play()
                                : null,
                            iconSize: 42,
                            icon: Icon(value.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded),
                          ),
                          IconButton(
                            color: Colors.white,
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      if (value.hasError)
                        Text(value.errorDescription ?? 'Error de reproducción', style: TextStyle(color: colors.error)),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
