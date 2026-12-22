import 'package:gradoku/src/data/settings.dart';

/// Stores the player's settings on the device.
abstract interface class SettingsRepository {
  Future<Settings> load();
  Future<void> save(Settings settings);
}
