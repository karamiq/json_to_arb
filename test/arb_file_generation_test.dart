import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart' as json_to_arb;

import 'helpers/test_utils.dart';

/// End-to-end tests for ARB generation.
///
/// The library reads its configuration once, lazily, from json_to_arb.yaml or
/// pubspec.yaml in the current working directory. These tests copy the
/// fixtures in test/test_l10n into a temp project, point the working
/// directory at it, and compare the output with the committed ARB files in
/// test/test_l10n/app_arb.
void main() {
  final fixtures = Directory('test/test_l10n').absolute;
  late Directory originalCwd;
  late Directory project;
  late Directory output;

  setUpAll(() {
    originalCwd = Directory.current;
    project = Directory.systemTemp.createTempSync('json_to_arb_e2e_');

    for (final locale in ['en', 'ar']) {
      copyDirectory(
        Directory('${fixtures.path}/$locale'),
        Directory('${project.path}/l10n/$locale'),
      );
    }
    output = Directory('${project.path}/l10n/app_arb')..createSync();

    writeFile(project, 'json_to_arb.yaml', '''
json_to_arb:
  source: l10n
  output: l10n/app_arb
  locales:
    - en
    - ar
''');

    Directory.current = project;
  });

  tearDownAll(() {
    Directory.current = originalCwd;
    project.deleteSync(recursive: true);
  });

  Map<String, dynamic> readArb(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

  void expectMatchesFixtures() {
    for (final locale in ['en', 'ar']) {
      expect(
        readArb('${output.path}/app_$locale.arb'),
        readArb('${fixtures.path}/app_arb/app_$locale.arb'),
        reason: 'app_$locale.arb differs from the fixture',
      );
    }
  }

  setUp(() {
    for (final file in output.listSync()) {
      file.deleteSync();
    }
  });

  test('convertJsonsToOneArb writes one ARB file per locale', () {
    final languages = json_to_arb.getLanguages('l10n', ['en', 'ar']);

    final lines = capturePrints(() => json_to_arb.convertJsonsToOneArb(languages))
        .map(stripAnsi)
        .toList();

    expectMatchesFixtures();
    expect(lines, contains(contains('Generated ARB file: l10n/app_arb/app_en.arb')));
    expect(lines, contains(contains('Generated ARB file: l10n/app_arb/app_ar.arb')));
    expect(lines.last, contains('All ARB files generated successfully.'));
  });

  test('ARB files are indented with two spaces', () {
    capturePrints(() => json_to_arb.convertJsonsToOneArb(
          json_to_arb.getLanguages('l10n', ['en']),
        ));

    final text = File('${output.path}/app_en.arb').readAsStringSync();
    expect(text, startsWith('{\n  "'));
  });

  test('convertJsonsToOneArb wraps failures in a JsonToArbException', () {
    output.deleteSync(recursive: true);
    addTearDown(output.createSync);

    expect(
      () => capturePrints(() => json_to_arb.convertJsonsToOneArb(
            json_to_arb.getLanguages('l10n', ['en']),
          )),
      throwsA(
        isA<json_to_arb.JsonToArbException>().having(
          (e) => e.message,
          'message',
          contains('Failed to convert JSON to ARB'),
        ),
      ),
    );
  });

  test('main() generates the ARB files and runs the consistency check', () {
    final output = capturePrints(() => json_to_arb.main([]))
        .map(stripAnsi)
        .join('\n');

    expectMatchesFixtures();
    // en has "tt" in app.json, ar does not.
    expect(output, contains('Language "ar" missing: appTt'));
    expect(output, contains('DUPLICATES - EN'));
    expect(output, contains('DUPLICATES - AR'));
    expect(output, contains('Consistency check completed.'));
  });

  test('a skipped file is reported once across generation and the consistency check', () {
    final empty = writeFile(project, 'l10n/en/empty.json', '');
    addTearDown(empty.deleteSync);

    final lines = capturePrints(() => json_to_arb.main([]))
        .where((line) => line.contains('empty.json'))
        .toList();

    expectMatchesFixtures();
    expect(lines, hasLength(1), reason: lines.map(stripAnsi).join('\n'));
  });
}
