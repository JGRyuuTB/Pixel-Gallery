import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import 'gallery/gallery_screen.dart';
import 'settings/player_settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PixelGalleryApp());
}

class PixelGalleryApp extends StatelessWidget {
  const PixelGalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final lightScheme = lightDynamic ??
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF6750A4),
              brightness: Brightness.light,
            );
        final darkScheme = darkDynamic ??
            ColorScheme.fromSeed(
              seedColor: const Color(0xFFD0BCFF),
              brightness: Brightness.dark,
            );

        return MaterialApp(
          title: 'Pixel Gallery',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
          ),
          themeMode: ThemeMode.system,
          home: const GalleryShell(),
        );
      },
    );
  }
}

class GalleryShell extends StatefulWidget {
  const GalleryShell({super.key});

  @override
  State<GalleryShell> createState() => _GalleryShellState();
}

class _GalleryShellState extends State<GalleryShell> {
  int _selectedIndex = 0;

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
  Widget build(BuildContext context) {
    final titles = ['Fotos', 'Álbumes', 'Papelera', 'Ajustes'];
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        scrolledUnderElevation: 0,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _selectedIndex == 0
            ? const GalleryScreen(key: ValueKey('gallery'))
            : _selectedIndex == 3
                ? const PlayerSettingsScreen(key: ValueKey('settings'))
                : Center(
                    key: ValueKey(_selectedIndex),
                    child: Text(
                      '${titles[_selectedIndex]}: módulo pendiente de migración',
                    ),
                  ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Material(
          color: colors.surfaceContainer.withValues(alpha: 0.96),
          elevation: 4,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: NavigationBar(
            height: 66,
            elevation: 0,
            backgroundColor: Colors.transparent,
            indicatorColor: colors.secondaryContainer,
            labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
            selectedIndex: _selectedIndex,
            destinations: _destinations,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
          ),
        ),
      ),
    );
  }
}
