import 'dart:io';

import 'package:test/test.dart';
import 'package:json_to_arb/json_to_arb.dart';
import 'package:yaml/yaml.dart';

void main() {
  group('Keys', () {
    test('match the pubspec.yaml configuration names', () {
      expect(Keys.jsonToArb, 'json_to_arb');
      expect(Keys.source, 'source');
      expect(Keys.output, 'output');
      expect(Keys.locales, 'locales');
      expect(Keys.logging, 'logging');
    });
  });

  group('JsonToArbModel', () {
    test('logging defaults to true', () {
      final model = JsonToArbModel(source: 's', output: 'o', locales: ['en']);
      expect(model.logging, isTrue);
    });

    test('fromYaml reads every field', () {
      final yaml =
          loadYaml('''
source: lib/l10n
output: lib/l10n/app_arb
logging: false
locales:
  - en
  - ar
''')
              as YamlMap;

      final model = JsonToArbModel.fromYaml(yaml);

      expect(model.source, 'lib/l10n');
      expect(model.output, 'lib/l10n/app_arb');
      expect(model.locales, ['en', 'ar']);
      expect(model.logging, isFalse);
    });

    test('fromYaml defaults logging to true when it is missing', () {
      final yaml =
          loadYaml('''
source: a
output: b
locales: [en]
''')
              as YamlMap;

      expect(JsonToArbModel.fromYaml(yaml).logging, isTrue);
    });

    test('fromYaml returns a plain, growable List<String> for locales', () {
      final yaml = loadYaml('{source: a, output: b, locales: [en]}') as YamlMap;
      final locales = JsonToArbModel.fromYaml(yaml).locales;

      expect(locales, isA<List<String>>());
      locales.add('fr');
      expect(locales, ['en', 'fr']);
    });

    for (final logging in ['"yes"', 'true  // Automatically true']) {
      test('logging must be a bool: logging: $logging', () {
        final yaml =
            loadYaml('source: a\noutput: b\nlocales: [en]\nlogging: $logging')
                as YamlMap;
        expect(
          () => JsonToArbModel.fromYaml(yaml),
          throwsA(
            isA<JsonToArbException>().having(
              (e) => e.message,
              'message',
              contains('"logging" must be true or false'),
            ),
          ),
        );
      });
    }
  });

  group('LangaugeModel', () {
    test('holds the code and files', () {
      final files = [File('a.json'), File('b.json')];
      final language = LangaugeModel(code: 'en', jsonFiles: files);

      expect(language.code, 'en');
      expect(language.jsonFiles, same(files));
    });
  });
}
