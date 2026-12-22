import 'package:flutter_test/flutter_test.dart';
import 'package:gradoku/src/data/settings.dart';
import 'package:gradoku/src/state/settings_controller.dart';

import '../helpers/fakes.dart';

void main() {
  test('loads, updates, saves and notifies', () async {
    final store = FakeSettingsRepository(const Settings(tileNumbers: true));
    final controller = await SettingsController.load(store);
    expect(controller.value.tileNumbers, isTrue);

    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..update(controller.value.copyWith(haptics: false));
    expect(store.saved.haptics, isFalse);
    expect(store.saved.tileNumbers, isTrue);
    expect(notified, 1);
  });
}
