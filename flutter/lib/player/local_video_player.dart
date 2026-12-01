import 'dart:async';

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
  late final VlcPlayerController _controller = VlcPlayerController(
    eventThrottleInterval: const Duration(milliseconds: 200),
  );

  bool _loading = true;
  bool _controlsVisible = true;
  bool _muted = false;
  bool _fillScreen = false;
  String? _error;
  double? _dragPosition;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    _openLocalFile();
  }

  Future<void> _openLocalFile() async {
    try {
      final file = await widget.asset.file;
      if (file == null) {
        throw StateError('El archivo multimedia ya no está disponible.');
      }
      await _controller.setMedia(
        VlcMediaSource(uri: Uri.file(file.path)),
        autoPlay: true,
      );
    } catch (error) {
      _error = 'No se pudo abrir el vídeo local: $error';
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scheduleControlsHide();
      }
    }
  }

  void _scheduleControlsHide() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible) return;
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _controller.value.isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    _scheduleControlsHide();
  }

  Future<void> _togglePlayback(VlcPlayerValue value) async {
    if (!value.isReady) return;
    if (value.isPlaying) {
      await _controller.pause();
    } else {
      if (value.state == VlcPlaybackState.ended) {
        await _controller.seekTo(Duration.zero);
      }
      await _controller.play();
    }
    _scheduleControlsHide();
  }

  Future<void> _seekBy(Duration offset, VlcPlayerValue value) async {
    if (!value.isSeekable || value.duration <= Duration.zero) return;
    final target = value.position + offset;
    final bounded = target < Duration.zero
        ? Duration.zero
        : target > value.duration
            ? value.duration
            : target;
    await _controller.seekTo(bounded);
    _scheduleControlsHide();
  }

  String _formatTime(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    String two(int value) => value.toString().padLeft(2, '0');
    return hours > 0
        ? '${two(hours)}:${two(minutes)}:${two(seconds)}'
        : '${two(minutes)}:${two(seconds)}';
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: ValueListenableBuilder<VlcPlayerValue>(
        valueListenable: _controller,
        builder: (context, value, child) {
          final videoSize = value.videoSize;
          final aspectRatio = videoSize != null &&
                  videoSize.width > 0 &&
                  videoSize.height > 0
              ? videoSize.width / videoSize.height
              : widget.asset.width > 0 && widget.asset.height > 0
                  ? widget.asset.width / widget.asset.height
                  : 16 / 9;
          final durationMs = value.duration.inMilliseconds;
          final currentMs = (_dragPosition?.round() ??
                  value.position.inMilliseconds)
              .clamp(0, durationMs > 0 ? durationMs : 0);
          final sliderMax = durationMs > 0 ? durationMs.toDouble() : 1.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: AspectRatio(
                  // Usa la proporción real del vídeo: no fuerza 16:9 a los vídeos verticales.
                  aspectRatio: aspectRatio,
                  child: VlcPlayer(
                    controller: _controller,
                    backgroundColor: Colors.black,
                    fit: _fillScreen ? VlcVideoFit.cover : VlcVideoFit.contain,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _toggleControls,
                onDoubleTapDown: (details) {
                  final width = MediaQuery.sizeOf(context).width;
                  if (details.localPosition.dx < width / 3) {
                    _seekBy(const Duration(seconds: -5), value);
                  } else if (details.localPosition.dx > width * 2 / 3) {
                    _seekBy(const Duration(seconds: 5), value);
                  } else {
                    _togglePlayback(value);
                  }
                },
                child: const SizedBox.expand(),
              ),
              SafeArea(
                child: AnimatedSlide(
                  offset: _controlsVisible ? Offset.zero : const Offset(0, -0.4),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Material(
                          color: scheme.surfaceContainer.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(24),
                          elevation: 2,
                          child: SizedBox(
                            height: 52,
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'Volver',
                                  onPressed: () => Navigator.maybePop(context),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                                Expanded(
                                  child: Text(
                                    widget.asset.title ?? 'Vídeo',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Más opciones',
                                  onPressed: () => _showMediaInfo(context),
                                  icon: const Icon(Icons.info_outline_rounded),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: AnimatedSlide(
                  offset: _controlsVisible ? Offset.zero : const Offset(0, 0.5),
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _controlsVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // La barra de progreso es un panel independiente del panel de controles.
                            Material(
                              color: scheme.surfaceContainer.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(18),
                              elevation: 3,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 7, 14, 2),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _formatTime(Duration(milliseconds: currentMs.toInt())),
                                          style: theme.textTheme.labelMedium,
                                        ),
                                        const Spacer(),
                                        Text(
                                          _formatTime(value.duration),
                                          style: theme.textTheme.labelMedium?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 3,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 5,
                                        ),
                                        overlayShape: const RoundSliderOverlayShape(
                                          overlayRadius: 13,
                                        ),
                                      ),
                                      child: Slider(
                                        min: 0,
                                        max: sliderMax,
                                        value: currentMs.toDouble().clamp(0, sliderMax),
                                        onChanged: value.isSeekable && durationMs > 0
                                            ? (position) => setState(() {
                                                  _dragPosition = position;
                                                })
                                            : null,
                                        onChangeEnd: value.isSeekable && durationMs > 0
                                            ? (position) async {
                                                await _controller.seekTo(
                                                  Duration(milliseconds: position.round()),
                                                );
                                                if (mounted) {
                                                  setState(() => _dragPosition = null);
                                                }
                                              }
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Barra flotante compacta inspirada en PlayerPanels de main.
                            Material(
                              color: scheme.surfaceContainer.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(26),
                              elevation: 4,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                child: Row(
                                  children: [
                                    PopupMenuButton<double>(
                                      tooltip: 'Velocidad',
                                      initialValue: value.playbackSpeed,
                                      onSelected: (speed) => _controller.setPlaybackSpeed(speed),
                                      itemBuilder: (context) => const [
                                        PopupMenuItem(value: 0.5, child: Text('0,5×')),
                                        PopupMenuItem(value: 0.75, child: Text('0,75×')),
                                        PopupMenuItem(value: 1, child: Text('Normal · 1×')),
                                        PopupMenuItem(value: 1.25, child: Text('1,25×')),
                                        PopupMenuItem(value: 1.5, child: Text('1,5×')),
                                        PopupMenuItem(value: 2, child: Text('2×')),
                                      ],
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        child: Text(
                                          '${value.playbackSpeed.toStringAsFixed(value.playbackSpeed == 1 ? 0 : 2)}×',
                                          style: theme.textTheme.labelLarge,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: 'Retroceder 5 segundos',
                                      onPressed: () => _seekBy(const Duration(seconds: -5), value),
                                      icon: const Icon(Icons.replay_5_rounded),
                                    ),
                                    IconButton.filledTonal(
                                      tooltip: value.isPlaying ? 'Pausar' : 'Reproducir',
                                      onPressed: () => _togglePlayback(value),
                                      iconSize: 27,
                                      icon: Icon(
                                        value.isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Avanzar 5 segundos',
                                      onPressed: () => _seekBy(const Duration(seconds: 5), value),
                                      icon: const Icon(Icons.forward_5_rounded),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: _fillScreen ? 'Ajustar al vídeo' : 'Rellenar pantalla',
                                      onPressed: () => setState(() => _fillScreen = !_fillScreen),
                                      color: _fillScreen ? scheme.primary : null,
                                      icon: const Icon(Icons.aspect_ratio_rounded),
                                    ),
                                    IconButton(
                                      tooltip: _muted ? 'Activar sonido' : 'Silenciar',
                                      onPressed: () {
                                        setState(() => _muted = !_muted);
                                        _controller.setVolume(_muted ? 0 : 100);
                                      },
                                      icon: Icon(
                                        _muted
                                            ? Icons.volume_off_rounded
                                            : Icons.volume_up_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_loading || value.isBuffering)
                Center(
                  child: CircularProgressIndicator(
                    color: scheme.primary,
                    strokeWidth: 3,
                  ),
                ),
              if (_error != null || value.hasError)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Material(
                      color: scheme.surfaceContainer.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(24),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _error ?? value.errorDescription ?? 'Error de reproducción',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showMediaInfo(BuildContext context) async {
    final info = await _controller.getMediaInfo();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Información del vídeo', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text('Duración: ${_formatTime(info.duration)}'),
              if (info.videoTracks.isNotEmpty)
                Text('Vídeo: ${info.videoTracks.first.codec ?? 'Desconocido'}'),
              if (info.audioTracks.isNotEmpty)
                Text('Audio: ${info.audioTracks.first.codec ?? 'Desconocido'}'),
            ],
          ),
        ),
      ),
    );
  }
}
