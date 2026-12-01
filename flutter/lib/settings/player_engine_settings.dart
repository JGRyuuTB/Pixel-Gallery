import 'package:shared_preferences/shared_preferences.dart';

enum PlayerEngine { media3, mpv }

class PlayerEngineSettings {
  static const _key = 'preferred_video_engine';

  static Future<PlayerEngine> load() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_key) == 'mpv'
        ? PlayerEngine.mpv
        : PlayerEngine.media3;
  }

  static Future<void> save(PlayerEngine engine) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _key,
      engine == PlayerEngine.mpv ? 'mpv' : 'media3',
    );
  }
}
