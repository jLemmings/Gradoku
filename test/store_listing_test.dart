import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Google Play's limits for the files that tool/ci/publish_listing.sh uploads.
/// https://support.google.com/googleplay/android-developer/answer/9866151
void main() {
  for (final folder in Directory(
    'docs/store/listing',
  ).listSync().whereType<Directory>()) {
    group(folder.uri.pathSegments.lastWhere((part) => part.isNotEmpty), () {
      for (final (name, limit) in const [
        ('title', 30),
        ('short-description', 80),
        ('full-description', 4000),
      ]) {
        test('$name has at most $limit characters', () {
          final text = File('${folder.path}/$name.txt').readAsStringSync();
          expect(text.trim(), isNotEmpty);
          expect(text.trim().length, lessThanOrEqualTo(limit));
        });
      }

      test('the icon is 512 × 512 with transparency', () {
        final icon = _Png(File('${folder.path}/icon.png'));
        expect((icon.width, icon.height), (512, 512));
        expect(icon.hasAlpha, isTrue);
        expect(icon.bytes, lessThanOrEqualTo(1024 * 1024));
      });

      test('the feature graphic is 1024 × 500 without transparency', () {
        final graphic = _Png(File('${folder.path}/feature-graphic.png'));
        expect((graphic.width, graphic.height), (1024, 500));
        expect(graphic.hasAlpha, isFalse);
      });

      for (final (name, fewest, minimum) in const [
        ('phone', 2, 320),
        ('tablet-7', 4, 1080),
        ('tablet-10', 4, 1080),
      ]) {
        test('the $name screenshots have the right size and number', () {
          final shots = [
            for (final file in Directory('${folder.path}/$name').listSync())
              _Png(file as File),
          ];
          expect(shots.length, inInclusiveRange(fewest, 8));
          for (final shot in shots) {
            final sides = [shot.width, shot.height]..sort();
            expect(sides.first, greaterThanOrEqualTo(minimum));
            expect(sides.last, lessThanOrEqualTo(3840));
            expect(sides.last / sides.first, closeTo(16 / 9, 0.01));
            expect(shot.hasAlpha, isFalse);
            expect(shot.bytes, lessThanOrEqualTo(8 * 1024 * 1024));
          }
        });
      }
    });
  }
}

/// The start of a PNG file, which describes the image.
class _Png {
  new(File file) : _data = ByteData.sublistView(file.readAsBytesSync()) {
    expect(_data.getUint32(0), 0x89504e47, reason: '${file.path} is no PNG');
  }

  final ByteData _data;

  int get bytes => _data.lengthInBytes;
  int get width => _data.getUint32(16);
  int get height => _data.getUint32(20);
  bool get hasAlpha => _data.getUint8(25) == 6;
}
