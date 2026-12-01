import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart' as media3;

import '../settings/player_engine_settings.dart';

class LocalVideoPlayer extends StatefulWidget {
  const LocalVideoPlayer({super.key, required this.asset});

  final AssetEntity asset;

  @override
  State<LocalVideoPlayer> createState() => _LocalVideoPlayerState();
}

class _LocalVideoPlayerState extends State<LocalVideoPlayer> {
  media3.VideoPlayerController? _media3Controller;
  Player? _mpvPlayer;
  VideoController? _mpvVideoController;
  final List<StreamSubscription<dynamic>> _mpvSubscriptions = [];

  PlayerEngine _engine = PlayerEngine.media3;
  bool _loading = true;
  bool _controlsVisible = true;
  bool _muted = false;
  bool _fillScreen = false;
  bool _compactControls = false;
  bool _cinemaMode = false;
  double _speed = 1;
  double? _dragPosition;
  int _progressStyle = 0;
  bool _floatingPanel = false;
  int _panelBorder = 0;
  int _panelAlign = 1;
  double _panelWidth = 100;
  double _panelThickness = 100;
  double _panelSize = 100;
  double _panelBottom = 0;

  Alignment get _panelAlignment => switch (_panelAlign) {
    0 => Alignment.bottomLeft,
    2 => Alignment.bottomRight,
    _ => Alignment.bottomCenter,
  };
  String? _error;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    _openLocalFile();
  }

  Future<void> _openLocalFile() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _progressStyle = (preferences.getInt('gallery_progress_style') ?? 0).clamp(0, 6).toInt();
      _floatingPanel = preferences.getBool('gallery_player_floating') ?? false;
      _panelBorder = (preferences.getInt('gallery_player_border') ?? 0).clamp(0, 2).toInt();
      _panelWidth = (preferences.getDouble('gallery_player_width') ?? 100).clamp(75, 100).toDouble();
      _panelThickness = (preferences.getDouble('gallery_player_thickness') ?? 100).clamp(85, 150).toDouble();
      _panelSize = (preferences.getDouble('gallery_player_size') ?? 100).clamp(80, 130).toDouble();
      _panelBottom = (preferences.getDouble('gallery_player_bottom') ?? 0).clamp(0, 60).toDouble();
      _panelAlign = (preferences.getInt('gallery_player_align') ?? 1).clamp(0, 2).toInt();
      final file = await widget.asset.file;
      if (file == null) {
        throw StateError('El archivo multimedia ya no está disponible.');
      }

      _engine = await PlayerEngineSettings.load();
      if (_engine == PlayerEngine.mpv) {
        // MPV is initialized only when the user explicitly selects it.
        MediaKit.ensureInitialized();
        final player = Player();
        _mpvPlayer = player;
        _mpvVideoController = VideoController(player);
        _mpvSubscriptions.addAll([
          player.stream.position.listen((_) => _refresh()),
          player.stream.duration.listen((_) => _refresh()),
          player.stream.playing.listen((_) => _refresh()),
          player.stream.buffering.listen((_) => _refresh()),
          player.stream.width.listen((_) => _refresh()),
          player.stream.height.listen((_) => _refresh()),
          player.stream.error.listen((message) {
            if (mounted) setState(() => _error = message);
          }),
        ]);
        await player.open(Media(file.path));
      } else {
        final controller = media3.VideoPlayerController.file(file);
        _media3Controller = controller;
        await controller.initialize();
        controller.addListener(_refresh);
        await controller.play();
      }
    } catch (error) {
      _error = 'No se pudo abrir el vídeo local: $error';
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scheduleControlsHide();
      }
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Duration get _duration => _engine == PlayerEngine.media3
      ? (_media3Controller?.value.duration ?? Duration.zero)
      : (_mpvPlayer?.state.duration ?? Duration.zero);

  Duration get _position => _engine == PlayerEngine.media3
      ? (_media3Controller?.value.position ?? Duration.zero)
      : (_mpvPlayer?.state.position ?? Duration.zero);

  bool get _isPlaying => _engine == PlayerEngine.media3
      ? (_media3Controller?.value.isPlaying ?? false)
      : (_mpvPlayer?.state.playing ?? false);

  bool get _isBuffering => _engine == PlayerEngine.media3
      ? (_media3Controller?.value.isBuffering ?? false)
      : (_mpvPlayer?.state.buffering ?? false);

  bool get _isReady => _engine == PlayerEngine.media3
      ? (_media3Controller?.value.isInitialized ?? false)
      : _mpvVideoController?.id.value != null;

  double get _aspectRatio {
    if (_engine == PlayerEngine.media3) {
      final ratio = _media3Controller?.value.aspectRatio ?? 0;
      return ratio > 0 ? ratio : 16 / 9;
    }
    final width = _mpvPlayer?.state.width ?? 0;
    final height = _mpvPlayer?.state.height ?? 0;
    return width > 0 && height > 0 ? width / height : 16 / 9;
  }

  Future<void> _togglePlayback() async {
    if (!_isReady) return;
    if (_engine == PlayerEngine.media3) {
      final controller = _media3Controller!;
      if (controller.value.isPlaying) {
        await controller.pause();
      } else {
        if (controller.value.isCompleted) {
          await controller.seekTo(Duration.zero);
        }
        await controller.play();
      }
    } else {
      final player = _mpvPlayer!;
      if (player.state.playing) {
        await player.pause();
      } else {
        if (player.state.completed) await player.seek(Duration.zero);
        await player.play();
      }
    }
    _scheduleControlsHide();
  }

  Future<void> _seekTo(Duration position) async {
    if (_duration <= Duration.zero) return;
    final bounded = position < Duration.zero
        ? Duration.zero
        : position > _duration
            ? _duration
            : position;
    if (_engine == PlayerEngine.media3) {
      await _media3Controller?.seekTo(bounded);
    } else {
      await _mpvPlayer?.seek(bounded);
    }
  }

  Future<void> _seekBy(Duration offset) async {
    await _seekTo(_position + offset);
    _scheduleControlsHide();
  }

  Future<void> _setSpeed(double speed) async {
    _speed = speed;
    if (_engine == PlayerEngine.media3) {
      await _media3Controller?.setPlaybackSpeed(speed);
    } else {
      await _mpvPlayer?.setRate(speed);
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    _muted = !_muted;
    if (_engine == PlayerEngine.media3) {
      await _media3Controller?.setVolume(_muted ? 0 : 1);
    } else {
      await _mpvPlayer?.setVolume(_muted ? 0 : 100);
    }
    if (mounted) setState(() {});
  }

  void _scheduleControlsHide() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible) return;
    _hideControlsTimer = Timer(Duration(seconds: _cinemaMode ? 2 : 4), () {
      if (mounted && _isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    _scheduleControlsHide();
  }

  String _formatTime(Duration duration) {
    final seconds = duration.inSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainder = seconds % 60;
    String two(int value) => value.toString().padLeft(2, '0');
    return hours > 0
        ? '${two(hours)}:${two(minutes)}:${two(remainder)}'
        : '${two(minutes)}:${two(remainder)}';
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _media3Controller?.removeListener(_refresh);
    if (_media3Controller != null) {
      unawaited(_media3Controller!.dispose());
    }
    for (final subscription in _mpvSubscriptions) {
      unawaited(subscription.cancel());
    }
    if (_mpvPlayer != null) unawaited(_mpvPlayer!.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final durationMs = _duration.inMilliseconds;
    final positionMs = (_dragPosition?.round() ?? _position.inMilliseconds)
        .clamp(0, durationMs > 0 ? durationMs : 0);
    final sliderMax = durationMs > 0 ? durationMs.toDouble() : 1.0;
    final media3Error = _media3Controller?.value.errorDescription;

    Widget videoSurface() {
      if (!_isReady) return const SizedBox.expand();
      if (_engine == PlayerEngine.media3) {
        return AspectRatio(
          aspectRatio: _aspectRatio,
          child: media3.VideoPlayer(_media3Controller!),
        );
      }
      return AspectRatio(
        aspectRatio: _aspectRatio,
        child: Video(
          controller: _mpvVideoController!,
          fit: _fillScreen ? BoxFit.cover : BoxFit.contain,
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(child: videoSurface()),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _toggleControls,
            onDoubleTapDown: (details) {
              final width = MediaQuery.sizeOf(context).width;
              if (details.localPosition.dx < width / 3) {
                _seekBy(const Duration(seconds: -5));
              } else if (details.localPosition.dx > width * 2 / 3) {
                _seekBy(const Duration(seconds: 5));
              } else {
                _togglePlayback();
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
                      color: colors.surfaceContainer.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(24),
                      elevation: 3,
                      child: SizedBox(
                        height: _compactControls ? 44 : 52,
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
                            PopupMenuButton<String>(
                              tooltip: 'Opciones del reproductor',
                              onSelected: (value) {
                                setState(() {
                                  if (value == 'compact') {
                                    _compactControls = !_compactControls;
                                  } else if (value == 'cinema') {
                                    _cinemaMode = !_cinemaMode;
                                  }
                                });
                                _scheduleControlsHide();
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'compact',
                                  child: Text(
                                    _compactControls
                                        ? 'Desactivar modo compacto'
                                        : 'Modo compacto',
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'cinema',
                                  child: Text(
                                    _cinemaMode
                                        ? 'Desactivar modo cine'
                                        : 'Modo cine',
                                  ),
                                ),
                              ],
                              icon: const Icon(Icons.more_vert_rounded),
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
                  alignment: _panelAlignment,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(14, 0, 14, 12 + _panelBottom),
                    child: SizedBox(
                      width: _floatingPanel ? MediaQuery.sizeOf(context).width * _panelWidth / 100 : double.infinity,
                      child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Material(
                          color: colors.surfaceContainer.withValues(alpha: 0.84),
                          borderRadius: BorderRadius.circular(18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: _panelBorder == 0 ? BorderSide.none : BorderSide(
                              color: _panelBorder == 2 ? colors.tertiary : colors.outlineVariant,
                              width: _panelBorder == 2 ? 2 : 1,
                            ),
                          ),
                          elevation: 3,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(14, (_compactControls ? 3 : 7) * _panelThickness / 100, 14, 2),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      _formatTime(Duration(milliseconds: positionMs)),
                                      style: theme.textTheme.labelMedium,
                                    ),
                                    const Spacer(),
                                    Text(
                                      _formatTime(_duration),
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: switch (_progressStyle) {
                                      1 => 5,
                                      2 => 2,
                                      3 => 7,
                                      4 => 4,
                                      5 => 5,
                                      6 => 4,
                                      _ => 3,
                                    },
                                    activeTrackColor: _progressStyle == 6
                                        ? colors.tertiary
                                        : _progressStyle == 5
                                            ? colors.primary
                                            : colors.primary,
                                    inactiveTrackColor: colors.onSurface.withValues(alpha: _progressStyle == 6 ? 0.18 : 0.24),
                                    thumbShape: _progressStyle == 4
                                        ? const RoundSliderThumbShape(enabledThumbRadius: 3)
                                        : _progressStyle == 2
                                            ? const RoundSliderThumbShape(enabledThumbRadius: 2)
                                            : const RoundSliderThumbShape(enabledThumbRadius: 5),
                                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 13),
                                  ),
                                  child: Slider(
                                    min: 0,
                                    max: sliderMax,
                                    value: positionMs.toDouble().clamp(0, sliderMax),
                                    onChanged: durationMs > 0
                                        ? (value) => setState(() => _dragPosition = value)
                                        : null,
                                    onChangeEnd: durationMs > 0
                                        ? (value) async {
                                            await _seekTo(Duration(milliseconds: value.round()));
                                            if (mounted) setState(() => _dragPosition = null);
                                          }
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: _compactControls ? 5 : 8),
                        Material(
                          color: colors.surfaceContainer.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(26),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                            side: _panelBorder == 0 ? BorderSide.none : BorderSide(
                              color: _panelBorder == 2 ? colors.tertiary : colors.outlineVariant,
                              width: _panelBorder == 2 ? 2 : 1,
                            ),
                          ),
                          elevation: 4,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: (_compactControls ? 0 : 3) * _panelThickness / 100),
                            child: Row(
                              children: [
                                PopupMenuButton<double>(
                                  tooltip: 'Velocidad',
                                  initialValue: _speed,
                                  onSelected: _setSpeed,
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
                                    child: Text('$_speed×', style: theme.textTheme.labelLarge),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Retroceder 5 segundos',
                                  onPressed: () => _seekBy(const Duration(seconds: -5)),
                                  icon: const Icon(Icons.replay_5_rounded),
                                ),
                                AnimatedScale(
                                  scale: _isPlaying ? 0.96 : 1,
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  child: IconButton.filledTonal(
                                    tooltip: _isPlaying ? 'Pausar' : 'Reproducir',
                                    onPressed: _togglePlayback,
                                    iconSize: (_compactControls ? 23 : 27) * _panelSize / 100,
                                    icon: Icon(
                                      _isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Avanzar 5 segundos',
                                  onPressed: () => _seekBy(const Duration(seconds: 5)),
                                  icon: const Icon(Icons.forward_5_rounded),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: _fillScreen ? 'Ajustar al vídeo' : 'Rellenar pantalla',
                                  onPressed: () => setState(() => _fillScreen = !_fillScreen),
                                  color: _fillScreen ? colors.primary : null,
                                  icon: const Icon(Icons.aspect_ratio_rounded),
                                ),
                                IconButton(
                                  tooltip: _muted ? 'Activar sonido' : 'Silenciar',
                                  onPressed: _toggleMute,
                                  icon: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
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
          ),
          if (_loading || _isBuffering)
            Center(child: CircularProgressIndicator(color: colors.primary, strokeWidth: 3)),
          if (_error != null || media3Error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Material(
                  color: colors.surfaceContainer.withValues(alpha: 0.97),
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _error ?? media3Error ?? 'Error de reproducción',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
