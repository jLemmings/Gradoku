import 'package:gradoku/src/data/progress.dart';

/// Stores the player's progress on the device.
abstract interface class ProgressRepository {
  Future<Progress> load();
  Future<void> save(Progress progress);
}
