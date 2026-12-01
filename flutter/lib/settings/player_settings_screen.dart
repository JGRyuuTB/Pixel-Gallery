import 'package:material_ui/material_ui.dart';

import 'player_engine_settings.dart';

class PlayerSettingsScreen extends StatefulWidget {
  const PlayerSettingsScreen({super.key});

  @override
  State<PlayerSettingsScreen> createState() => _PlayerSettingsScreenState();
}

class _PlayerSettingsScreenState extends State<PlayerSettingsScreen> {
  PlayerEngine _engine = PlayerEngine.media3;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final engine = await PlayerEngineSettings.load();
    if (!mounted) return;
    setState(() {
      _engine = engine;
      _loading = false;
    });
  }

  Future<void> _select(PlayerEngine engine) async {
    setState(() => _engine = engine);
    await PlayerEngineSettings.save(engine);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Text('Reproducción', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Selecciona el motor que Pixel Gallery utilizará para abrir los vídeos locales.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 16),
        RadioGroup<PlayerEngine>(
          groupValue: _engine,
          onChanged: (value) {
            if (value != null) _select(value);
          },
          child: const Column(
            children: [
              const Card(
                clipBehavior: Clip.antiAlias,
                child: const RadioListTile<PlayerEngine>(
                  value: PlayerEngine.media3,
                  title: const Text('Media3'),
                  subtitle: const Text('Motor predeterminado de Android. Recomendado.'),
                  secondary: const Icon(Icons.smartphone_rounded),
                ),
              ),
              const Card(
                clipBehavior: Clip.antiAlias,
                child: RadioListTile<PlayerEngine>(
                  value: PlayerEngine.mpv,
                  title: const Text('MPV'),
                  subtitle: const Text('Motor alternativo con amplia compatibilidad multimedia.'),
                  secondary: const Icon(Icons.play_circle_outline_rounded),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Solo se inicializa el motor seleccionado. Media3 se utiliza si todavía no has cambiado esta opción.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
