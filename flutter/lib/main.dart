import 'dart:ui' as ui;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
  double _displayScale = 1;
  bool _animations = true;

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
      _displayScale = (preferences.getDouble('gallery_display_scale') ?? 1).clamp(0.85, 1.2).toDouble();
      _animations = preferences.getBool('gallery_animations') ?? true;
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
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: TextScaler.linear(_displayScale),
                disableAnimations: !_animations,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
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
  bool _hideOnScroll = false;
  bool _navVisible = true;
  bool _glass = false;
  double _blur = 0;
  int _haptics = 2;
  int _navAccent = 1;
  double _navHeight = 68;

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
      _glass = p.getBool('gallery_liquid_glass') ?? false;
      _blur = (p.getDouble('gallery_blur') ?? 0).clamp(0, 100).toDouble();
      _haptics = (p.getInt('gallery_haptics') ?? 2).clamp(0, 3).toInt();
      _navAccent = (p.getInt('gallery_nav_accent') ?? 1).clamp(0, 2).toInt();
      _displayScale = (p.getDouble('gallery_display_scale') ?? 1).clamp(0.85, 1.2).toDouble();
      _navHeight = (p.getDouble('gallery_nav_height') ?? 68).clamp(60, 84).toDouble();
      _animations = p.getBool('gallery_animations') ?? true;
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
    final accent = switch (_navAccent) { 0 => colors.primary, 2 => colors.tertiary, _ => colors.secondary };
    final navigation = NavigationBar(
      height: _navHeight,
      elevation: 0,
      backgroundColor: Colors.transparent,
      indicatorColor: _indicator == 2 ? accent.withValues(alpha: 0.18) : accent.withValues(alpha: 0.18),
      indicatorShape: indicatorShape,
      labelBehavior: labelBehavior,
      selectedIndex: _selectedIndex,
      destinations: _destinations,
      onDestinationSelected: (index) {
        if (_haptics == 1) HapticFeedback.selectionClick();
        if (_haptics == 2) HapticFeedback.lightImpact();
        if (_haptics == 3) HapticFeedback.mediumImpact();
        setState(() => _selectedIndex = index);
      },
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
      bottomNavigationBar: AnimatedSlide(
              offset: _navVisible ? Offset.zero : const Offset(0, 1),
              duration: const Duration(milliseconds: 220),
              child: AnimatedOpacity(
                opacity: _navVisible ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: SafeArea(
                  minimum: EdgeInsets.fromLTRB(_floating ? 14 : 0, 0, _floating ? 14 : 0, _floating ? 10 : 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_floating ? 28 : 0),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: _blur / 12,
                        sigmaY: _blur / 12,
                      ),
                      child: Material(
                        color: colors.surfaceContainer.withValues(alpha: _glass ? 0.72 : 0.96),
                        elevation: _floating ? 4 : 0,
                        child: navigation,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
