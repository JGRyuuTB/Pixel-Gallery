import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../player/local_video_player.dart';
import '../core/rust_media_bridge.dart';

enum GalleryFilter { all, photos, videos }

class _GalleryOrdering {
  static final FilterOptionGroup newestFirst = FilterOptionGroup(
    orders: [
      // Newly downloaded files can carry old capture metadata. Prefer the
      // filesystem/media-store modification date, then capture date.
      const OrderOption(type: OrderOptionType.updateDate, asc: false),
      const OrderOption(type: OrderOptionType.createDate, asc: false),
    ],
  );
}

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  static const _pageSize = 100;
  final ScrollController _scrollController = ScrollController();
  final List<AssetEntity> _assets = [];
  GalleryFilter _filter = GalleryFilter.all;
  bool _permissionGranted = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 0;
  String? _error;
  String _query = '';
  int _columns = 3;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadDisplayPreferences();
    _requestAccessAndLoad();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadDisplayPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) setState(() => _columns = (preferences.getInt('gallery_columns') ?? 3).clamp(2, 5).toInt());
  }

  RequestType get _requestType => switch (_filter) {
        GalleryFilter.all => RequestType.common,
        GalleryFilter.photos => RequestType.image,
        GalleryFilter.videos => RequestType.video,
      };

  Future<void> _requestAccessAndLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final permission = await PhotoManager.requestPermissionExtend();
      if (!mounted) return;
      if (!permission.isAuth) {
        setState(() {
          _permissionGranted = false;
          _loading = false;
        });
        return;
      }
      _permissionGranted = true;
      await _loadFirstPage();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo acceder a la biblioteca multimedia: $error';
        _loading = false;
      });
    }
  }

  Future<List<AssetEntity>> _sortAssetsWithRust(List<AssetEntity> assets) async {
    try {
      final dates = assets.map((asset) => asset.modifiedDateTime.millisecondsSinceEpoch).toList();
      final order = await RustMediaBridge.sortByDate(dates);
      return [for (final index in order) if (index >= 0 && index < assets.length) assets[index]];
    } catch (_) {
      return assets;
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final paths = await PhotoManager.getAssetPathList(
        type: _requestType,
        onlyAll: true,
        filterOption: _GalleryOrdering.newestFirst,
      );
      final assets = paths.isEmpty
          ? <AssetEntity>[]
          : await paths.first.getAssetListPaged(page: 0, size: _pageSize);
      final sortedAssets = await _sortAssetsWithRust(assets);
      if (!mounted) return;
      setState(() {
        _assets
          ..clear()
          ..addAll(sortedAssets);
        _page = 1;
        _hasMore = assets.length == _pageSize;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el contenido multimedia: $error';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || !_permissionGranted || _loading) return;
    setState(() => _loadingMore = true);
    try {
      final paths = await PhotoManager.getAssetPathList(
        type: _requestType,
        onlyAll: true,
        filterOption: _GalleryOrdering.newestFirst,
      );
      if (paths.isNotEmpty) {
        final next = await paths.first.getAssetListPaged(
          page: _page,
          size: _pageSize,
        );
        if (!mounted) return;
        final sortedNext = await _sortAssetsWithRust(next);
        if (!mounted) return;
        setState(() {
          _assets.addAll(sortedNext);
          _page++;
          _hasMore = next.length == _pageSize;
        });
      } else {
        _hasMore = false;
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Error al cargar más archivos: $error');
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 600) _loadMore();
  }

  Future<void> _changeFilter(GalleryFilter filter) async {
    if (_filter == filter) return;
    setState(() {
      _filter = filter;
      _assets.clear();
      _page = 0;
      _hasMore = true;
    });
    await _loadFirstPage();
  }

  Future<void> _openAsset(AssetEntity asset) async {
    if (asset.type == AssetType.video) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LocalVideoPlayer(asset: asset),
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (context) => _PhotoViewer(asset: asset),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return 'Hoy';
    if (day == today.subtract(const Duration(days: 1))) return 'Ayer';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_greeting(), style: Theme.of(context).textTheme.titleLarge),
              Text('${_assets.length} elementos', style: Theme.of(context).textTheme.bodySmall),
            ])),
            IconButton(onPressed: _loadFirstPage, tooltip: 'Actualizar', icon: const Icon(Icons.refresh_rounded)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: SearchBar(
            hintText: 'Buscar fotos y vídeos',
            leading: const Icon(Icons.search_rounded),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: SegmentedButton<GalleryFilter>(
            segments: const [
              ButtonSegment(value: GalleryFilter.all, label: Text('Todo'), icon: Icon(Icons.grid_view_rounded)),
              ButtonSegment(value: GalleryFilter.photos, label: Text('Fotos'), icon: Icon(Icons.photo_outlined)),
              ButtonSegment(value: GalleryFilter.videos, label: Text('Vídeos'), icon: Icon(Icons.videocam_outlined)),
            ],
            selected: {_filter},
            onSelectionChanged: (selection) => _changeFilter(selection.first),
          ),
        ),
        Expanded(child: _buildContent(Theme.of(context).colorScheme)),
      ],
    );
  }

  Widget _buildContent(ColorScheme colors) {
    final visible = _assets.where((asset) =>
      (asset.title ?? '').toLowerCase().contains(_query.toLowerCase())).toList();
    if (_loading && _assets.isEmpty) return const Center(child: CircularProgressIndicator());
    if (!_permissionGranted) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.photo_library_outlined, size: 56),
          const SizedBox(height: 16),
          Text('Permiso de fotos y vídeos', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Pixel Gallery necesita acceso a tu biblioteca para mostrar todas las imágenes y vídeos del dispositivo. No se seleccionan archivos manualmente.'),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _requestAccessAndLoad, icon: const Icon(Icons.lock_open_rounded), label: const Text('Conceder acceso')),
          const TextButton(onPressed: PhotoManager.openSetting, child: Text('Abrir ajustes de permisos')),
        ]),
      ));
    }
    if (_error != null && _assets.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(onPressed: _loadFirstPage, child: const Text('Reintentar')),
      ]));
    }
    if (visible.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: ListView(children: [
          const SizedBox(height: 100),
          const Icon(Icons.photo_library_outlined, size: 56),
          const SizedBox(height: 16),
          Center(child: Text(_query.isEmpty ? 'No se encontraron fotos ni vídeos' : 'No hay resultados para esta búsqueda')),
        ]),
      );
    }

    final groups = <String, List<AssetEntity>>{};
    for (final asset in visible) {
      final label = _dateLabel(asset.modifiedDateTime);
      groups.putIfAbsent(label, () => <AssetEntity>[]).add(asset);
    }
    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          for (final entry in groups.entries) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Text(entry.key, style: Theme.of(context).textTheme.titleSmall),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _columns,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final asset = entry.value[index];
                    return _GalleryTile(
                      key: ValueKey(asset.id),
                      asset: asset,
                      onTap: () => _openAsset(asset),
                    );
                  },
                  childCount: entry.value.length,
                ),
              ),
            ),
          ],
          if (_loadingMore)
            const SliverToBoxAdapter(
              child: Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

String _formatVideoDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({super.key, required this.asset, required this.onTap});

  final AssetEntity asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<Uint8List?>(
            future: asset.thumbnailDataWithSize(const ThumbnailSize(360, 360)),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data != null) {
                return Image.memory(snapshot.data!, fit: BoxFit.cover);
              }
              return ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(child: Icon(Icons.image_outlined)),
              );
            },
          ),
          if (asset.type == AssetType.video)
            Positioned(
              right: 7,
              bottom: 7,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 17),
                    const SizedBox(width: 3),
                    Text(_formatVideoDuration(asset.videoDuration),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.asset});
  final AssetEntity asset;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: FutureBuilder<Uint8List?>(
              future: asset.originBytes,
              builder: (context, snapshot) {
                if (snapshot.data == null) {
                  return const CircularProgressIndicator();
                }
                return InteractiveViewer(
                  child: Image.memory(snapshot.data!, fit: BoxFit.contain),
                );
              },
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
