import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixel_gallery/settings/player_engine_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PlayerEngineSettings', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to Media3 when no engine has been saved', () async {
      expect(await PlayerEngineSettings.load(), PlayerEngine.media3);
    });

    test('persists MPV when explicitly selected', () async {
      await PlayerEngineSettings.save(PlayerEngine.mpv);
      expect(await PlayerEngineSettings.load(), PlayerEngine.mpv);
    });

    test('persists Media3 when selected after MPV', () async {
      await PlayerEngineSettings.save(PlayerEngine.mpv);
      await PlayerEngineSettings.save(PlayerEngine.media3);
      expect(await PlayerEngineSettings.load(), PlayerEngine.media3);
    });
  });
}
