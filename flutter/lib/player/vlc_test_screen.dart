import 'package:material_ui/material_ui.dart';
import 'package:vlc_player/vlc_player.dart';

class VlcTestScreen extends StatefulWidget {
  const VlcTestScreen({super.key});

  @override
  State<VlcTestScreen> createState() => _VlcTestScreenState();
}

class _VlcTestScreenState extends State<VlcTestScreen> {
  static const _sampleUrl =
      'https://storage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4';

  late final VlcPlayerController _controller = VlcPlayerController();
  late final TextEditingController _urlController =
      TextEditingController(text: _sampleUrl);

  String? _message;
  bool _loadingSource = false;

  Future<void> _loadSource() async {
    final uri = Uri.tryParse(_urlController.text.trim());
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      setState(() => _message = 'Introduce una URL HTTP o HTTPS válida.');
      return;
    }

    setState(() {
      _loadingSource = true;
      _message = null;
    });

    try {
      await _controller.setMedia(
        VlcMediaSource(uri: uri),
        autoPlay: true,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'No se pudo cargar el medio: $error');
      }
    } finally {
      if (mounted) setState(() => _loadingSource = false);
    }
  }

  Future<void> _togglePlayback(bool isPlaying) async {
    try {
      if (isPlaying) {
        await _controller.pause();
      } else {
        await _controller.play();
      }
    } catch (error) {
      if (mounted) setState(() => _message = 'Error de reproducción: $error');
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0
        ? '${hours.toString().padLeft(2, '0')}:$minutes:$seconds'
        : '$minutes:$seconds';
  }

  @override
  void dispose() {
    _urlController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pruebas de LibVLC'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: Colors.black,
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
                    ValueListenableBuilder<VlcPlayerValue>(
                      valueListenable: _controller,
                      builder: (context, value, child) {
                        if (value.isBuffering || _loadingSource) {
                          return CircularProgressIndicator(
                            color: colors.primary,
                          );
                        }
                        if (value.hasError) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              value.errorDescription ?? 'Error de LibVLC',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                          );
                        }
                        if (!value.isReady) {
                          return const Text(
                            'Carga un vídeo para iniciar la prueba',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'URL del medio',
              hintText: 'https://servidor/video.mp4',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Cargar y reproducir',
                onPressed: _loadingSource ? null : _loadSource,
                icon: const Icon(Icons.play_arrow_rounded),
              ),
            ),
            onSubmitted: (_) => _loadSource(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loadingSource ? null : _loadSource,
            icon: const Icon(Icons.video_library_outlined),
            label: const Text('Cargar y reproducir'),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<VlcPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, child) {
              final durationMs = value.duration.inMilliseconds;
              final positionMs = value.position.inMilliseconds;
              final max = durationMs > 0 ? durationMs.toDouble() : 1.0;
              final current = positionMs.clamp(0, durationMs > 0 ? durationMs : 0)
                  .toDouble();

              return Column(
                children: [
                  Slider(
                    min: 0,
                    max: max,
                    value: current.clamp(0, max),
                    onChanged: value.isSeekable && durationMs > 0
                        ? (position) => _controller.seekTo(
                              Duration(milliseconds: position.round()),
                            )
                        : null,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(value.position)),
                      Text(_formatDuration(value.duration)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        tooltip: value.isPlaying ? 'Pausar' : 'Reproducir',
                        onPressed: value.isReady
                            ? () => _togglePlayback(value.isPlaying)
                            : null,
                        icon: Icon(
                          value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filledTonal(
                        tooltip: 'Detener',
                        onPressed: value.isReady
                            ? () => _controller.stop()
                            : null,
                        icon: const Icon(Icons.stop_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Estado: ${value.state.name}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  if (value.errorDescription != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        value.errorDescription!,
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                ],
              );
            },
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: TextStyle(color: colors.error)),
          ],
          const SizedBox(height: 16),
          Text(
            'Esta pantalla utiliza únicamente la superficie de vídeo de LibVLC. '
            'Los menús, botones, estados y controles pertenecen a Flutter.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
