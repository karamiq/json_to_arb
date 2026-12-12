import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

/// config() and getYamlFileFromPubspec() read from the current working
/// directory, so every test here runs inside its own temp directory.
void main() {
  late Directory originalCwd;
  late Directory dir;

  setUp(() {
    originalCwd = Directory.current;
    dir = createTempDir(addTearDown);
    Directory.current = dir;
    // Tear-downs run in reverse order, so this runs before the temp dir is
    // deleted (Windows cannot delete the current working directory).
    addTearDown(() => Directory.current = originalCwd);
  });

  const validSection = '''
json_to_arb:
  source: lib/l10n
  output: lib/l10n/app_arb
  locales:
    - en
    - ar
''';

  group('getYamlFileFromPubspec', () {
    test('reads pubspec.yaml when there is no json_to_arb.yaml', () {
      writeFile(dir, 'pubspec.yaml', 'name: from_pubspec\n');
      expect(getYamlFileFromPubspec()['name'], 'from_pubspec');
    });

    test('prefers json_to_arb.yaml over pubspec.yaml', () {
      writeFile(dir, 'pubspec.yaml', 'name: from_pubspec\n');
      writeFile(dir, 'json_to_arb.yaml', 'name: from_dedicated\n');
      expect(getYamlFileFromPubspec()['name'], 'from_dedicated');
    });

    test('throws when neither file exists', () {
      expect(
        getYamlFileFromPubspec,
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('pubspec.yaml not found'),
          ),
        ),
      );
    });
  });

  group('config', () {
    test('builds the model from the json_to_arb section', () {
      writeFile(dir, 'pubspec.yaml', 'name: app\n$validSection');

      final model = config();

      expect(model.source, 'lib/l10n');
      expect(model.output, 'lib/l10n/app_arb');
      expect(model.locales, ['en', 'ar']);
      expect(model.logging, isTrue);
    });

    test('reads logging: false', () {
      writeFile(dir, 'json_to_arb.yaml', '$validSection  logging: false\n');
      expect(config().logging, isFalse);
    });

    test('fails when the json_to_arb section is missing', () {
      writeFile(dir, 'pubspec.yaml', 'name: app\n');

      late Object error;
      final lines = capturePrints(() {
        try {
          config();
        } catch (e) {
          error = e;
        }
      });

      expect(error, contains('Include "json_to_arb" section'));
      expect(stripAnsi(lines.single), contains('Missing "json_to_arb"'));
    });

    for (final key in ['source', 'output', 'locales']) {
      test('fails when "$key" is missing', () {
        final yaml = validSection
            .split('\n')
            .where((line) => !line.trimLeft().startsWith('$key:'))
            .where((line) => !(key == 'locales' && line.contains('- ')))
            .join('\n');
        writeFile(dir, 'pubspec.yaml', yaml);

        late Object error;
        final lines = capturePrints(() {
          try {
            config();
          } catch (e) {
            error = e;
          }
        });

        expect(error, contains('Include "$key" key'));
        expect(stripAnsi(lines.single), contains('Missing "$key" key'));
      });
    }
  });
}
