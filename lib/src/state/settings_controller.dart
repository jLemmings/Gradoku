import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/data/settings_repository.dart';

class SettingsController extends ChangeNotifier {
  new(this._repository, [this._settings = const Settings()]);

  static Future<SettingsController> load(SettingsRepository repository) async =>
      SettingsController(repository, await repository.load());

  final SettingsRepository _repository;
  Settings _settings;

  Settings get value => _settings;

  void update(Settings settings) {
    _settings = settings;
    notifyListeners();
    unawaited(_repository.save(settings));
  }
}
