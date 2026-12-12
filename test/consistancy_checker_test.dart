import 'dart:io';

import 'package:test/test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  late Directory dir;
  late JsonToArbModel model;

  setUp(() {
    dir = createTempDir(addTearDown);
    model = JsonToArbModel(
      source: dir.path,
      output: '${dir.path}/out',
      locales: ['en', 'ar'],
    );
  });

  String run(List<LangaugeModel> languages) => capturePrints(
    () => consistancyChecker(languages, model),
  ).map(stripAnsi).join('\n');

  test('logs info and stops when there are no languages', () {
    expect(run([]), contains('No languages found for consistency check.'));
  });

  test('reports success when keys match and values are unique', () {
    final output = run([
      LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'a': 'One', 'b': 'Two'}),
        ],
      ),
      LangaugeModel(
        code: 'ar',
        jsonFiles: [
          writeFile(dir, 'ar/app.json', {'a': 'Wahid', 'b': 'Ithnan'}),
        ],
      ),
    ]);

    expect(output, isNot(contains('[ERROR]')));
    expect(output, contains('No duplicates in en'));
    expect(output, contains('No duplicates in ar'));
    expect(output, contains('No duplicate values found.'));
    expect(output, contains('Consistency check completed.'));
  });

  test('reports keys missing from or extra in a language', () {
    final output = run([
      LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'a': 'One', 'b': 'Two'}),
        ],
      ),
      LangaugeModel(
        code: 'ar',
        jsonFiles: [
          writeFile(dir, 'ar/app.json', {'a': 'Wahid', 'c': 'Thalatha'}),
        ],
      ),
    ]);

    expect(output, contains('Language "ar" missing: appB'));
    expect(output, contains('Language "ar" extra: appC'));
  });

  test('uses the first language as the reference', () {
    final output = run([
      LangaugeModel(
        code: 'ar',
        jsonFiles: [
          writeFile(dir, 'ar/app.json', {'a': 'Wahid'}),
        ],
      ),
      LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'a': 'One', 'b': 'Two'}),
        ],
      ),
    ]);

    expect(output, contains('Language "en" extra: appB'));
    expect(output, isNot(contains('missing')));
  });

  test('reports duplicate values within a language, across files', () {
    final output = run([
      LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'ok': 'OK', 'cancel': 'Cancel'}),
          writeFile(dir, 'en/dialog.json', {'confirm': ' OK '}),
        ],
      ),
    ]);

    expect(output, contains('DUPLICATES - EN'));
    expect(output, contains('"appOk"'));
    expect(output, contains('"dialogConfirm"'));
    expect(output, contains('1 duplicate(s) in en'));
    expect(output, isNot(contains('No duplicate values found.')));
  });

  test('ignores empty values when looking for duplicates', () {
    final output = run([
      LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'a': '', 'b': '  ', 'c': ''}),
        ],
      ),
    ]);

    expect(output, contains('No duplicates in en'));
  });
}
