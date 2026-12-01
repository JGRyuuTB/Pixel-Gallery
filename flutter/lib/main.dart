import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'collection_screens.dart';
import 'gallery/gallery_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PixelGalleryApp());
}

class PixelGalleryApp extends StatefulWidget {
  const PixelGalleryApp({super.key});
  @override
  State<PixelGalleryApp> createState() => _PixelGalleryAppState();
}

class _PixelGalleryAppState extends State<PixelGalleryApp> {
  int _themeMode = 0;
  bool _pureBlack = false;
  bool _dynamicColors = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _themeMode = preferences.getInt('gallery_theme_mode') ?? 0;
      _pureBlack = preferences.getBool('gallery_pure_black') ?? false;
      _dynamicColors = preferences.getBool('gallery_dynamic_colors') ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final light = _dynamicColors
            ? lightDynamic
            : null;
        final dark = _dynamicColors
            ? darkDynamic
            : null;
        final lightScheme = light ?? ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        );
        var darkScheme = dark ?? ColorScheme.fromSeed(
          seedColor: const Color(0xFFD0BCFF),
          brightness: Brightness.dark,
        );
        if (_pureBlack) {
          darkScheme = darkScheme.copyWith(
            surface: Colors.black,
            surfaceContainerLowest: Colors.black,
            surfaceContainerLow: Colors.black,
            surfaceContainer: const Color(0xFF090909),
            surfaceContainerHigh: const Color(0xFF121212),
            surfaceContainerHighest: const Color(0xFF1C1C1C),
          );
        }
        return MaterialApp(
          title: 'Pixel Gallery',
          debugShowCheckedModeBanner: false,
          themeMode: _themeMode == 1
              ? ThemeMode.light
              : _themeMode == 2
                  ? ThemeMode.dark
                  : ThemeMode.system,
          theme: ThemeData(useMaterial3: true, colorScheme: lightScheme),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
            scaffoldBackgroundColor: _pureBlack ? Colors.black : null,
          ),
          home: GalleryShell(onSettingsChanged: _loadSettings),
        );
      },
    );
  }
}

class GalleryShell extends StatefulWidget {
  const GalleryShell({super.key, required this.onSettingsChanged});
  final VoidCallback onSettingsChanged;
  @override
  State<GalleryShell> createState() => _GalleryShellState();
}

class _GalleryShellState extends State<GalleryShell> {
  int _selectedIndex = 0;
  bool _floating = true;
  int _labels = 0;
  int _indicator = 0;
  bool _loadingPreferences = true;
  bool _hideOnScroll = false;
  bool _navVisible = true;

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.photo_library_outlined),
      selectedIcon: Icon(Icons.photo_library_rounded),
      label: 'Fotos',
    ),
    NavigationDestination(
      icon: Icon(Icons.collections_outlined),
      selectedIcon: Icon(Icons.collections_rounded),
      label: 'Álbumes',
    ),
    NavigationDestination(
      icon: Icon(Icons.delete_outline_rounded),
      selectedIcon: Icon(Icons.delete_rounded),
      label: 'Papelera',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings_rounded),
      label: 'Ajustes',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadNavigation();
  }

  Future<void> _loadNavigation() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _floating = p.getBool('gallery_nav_floating') ?? true;
      _labels = p.getInt('gallery_nav_labels') ?? 0;
      _indicator = p.getInt('gallery_nav_indicator') ?? 0;
      _hideOnScroll = p.getBool('gallery_nav_hide_scroll') ?? false;
      _loadingPreferences = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Fotos', 'Álbumes', 'Papelera', 'Ajustes'];
    final colors = Theme.of(context).colorScheme;
    final labelBehavior = switch (_labels) {
      0 => NavigationDestinationLabelBehavior.alwaysShow,
      2 => NavigationDestinationLabelBehavior.alwaysHide,
      _ => NavigationDestinationLabelBehavior.onlyShowSelected,
    };
    final indicatorShape = _indicator == 1
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(_indicator == 2 ? 8 : 24));
    final navigation = NavigationBar(
      height: 68,
      elevation: 0,
      backgroundColor: Colors.transparent,
      indicatorColor: _indicator == 2 ? colors.primary.withValues(alpha: 0.18) : colors.secondaryContainer,
      indicatorShape: indicatorShape,
      labelBehavior: labelBehavior,
      selectedIndex: _selectedIndex,
      destinations: _destinations,
      onDestinationSelected: (index) => setState(() => _selectedIndex = index),
    );
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        scrolledUnderElevation: 0,
      ),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (_hideOnScroll && notification.direction != ScrollDirection.idle) {
            final visible = notification.direction == ScrollDirection.forward;
            if (_navVisible != visible) setState(() => _navVisible = visible);
          }
          return false;
        },
        child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (_selectedIndex) {
          0 => const GalleryScreen(key: ValueKey('gallery')),
          1 => const AlbumsScreen(key: ValueKey('albums')),
          2 => const TrashScreen(key: ValueKey('trash')),
          _ => GallerySettingsScreen(
              key: const ValueKey('settings'),
              onChanged: () {
                widget.onSettingsChanged();
                _loadNavigation();
              },
            ),
        },
      ),
      ),
      bottomNavigationBar: _loadingPreferences
          ? const SizedBox(height: 8)
          : AnimatedSlide(
              offset: _navVisible ? Offset.zero : const Offset(0, 1),
              duration: const Duration(milliseconds: 220),
              child: AnimatedOpacity(
                opacity: _navVisible ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: SafeArea(
                  minimum: EdgeInsets.fromLTRB(_floating ? 14 : 0, 0, _floating ? 14 : 0, _floating ? 10 : 0),
                  child: Material(
                    color: colors.surfaceContainer.withValues(alpha: 0.96),
                    elevation: _floating ? 4 : 0,
                    borderRadius: BorderRadius.circular(_floating ? 28 : 0),
                    clipBehavior: Clip.antiAlias,
                    child: navigation,
                  ),
                ),
              ),
            ),
    );
  }
}
