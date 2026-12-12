import 'dart:io';

import 'package:test/test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  LangaugeModel language(String code, List<String> paths) => LangaugeModel(
    code: code,
    jsonFiles: paths.map((p) => File('l10n/$code/$p')).toList(),
  );

  group('checkFiles', () {
    test('returns false for no languages', () {
      expect(checkFiles([]), isFalse);
    });

    test(
      'returns true and logs info when every language has the same files',
      () {
        late bool result;
        final lines = capturePrints(() {
          result = checkFiles([
            language('en', ['app.json', 'home.json']),
            language('ar', ['home.json', 'app.json']),
          ]);
        });

        expect(result, isTrue);
        expect(stripAnsi(lines.single), contains('consistent JSON files'));
      },
    );

    test('returns false and names the missing files per language', () {
      late bool result;
      final lines = capturePrints(() {
        result = checkFiles([
          language('en', ['app.json', 'home.json']),
          language('ar', ['app.json', 'profile.json']),
        ]);
      });

      expect(result, isFalse);
      final output = stripAnsi(lines.single);
      expect(output, contains('[WARNING]'));
      expect(output, contains('[en] is missing: [profile.json]'));
      expect(output, contains('[ar] is missing: [home.json]'));
    });

    test('compares file names only, not folders', () {
      late bool result;
      capturePrints(() {
        result = checkFiles([
          language('en', ['a/app.json']),
          language('ar', ['b/app.json']),
        ]);
      });

      expect(result, isTrue);
    });
  });
}
