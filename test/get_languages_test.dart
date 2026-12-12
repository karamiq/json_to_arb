import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = createTempDir(addTearDown);
    writeFile(dir, 'en/app.json', {'a': '1'});
    writeFile(dir, 'en/nested/deeper/home.json', {'b': '2'});
    writeFile(dir, 'en/notes.txt', 'not json');
    writeFile(dir, 'ar/app.json', {'a': '1'});
  });

  List<String> names(List<File> files) =>
      files.map((f) => f.uri.pathSegments.last).toList()..sort();

  group('getJsonFiles', () {
    test('finds .json files recursively and ignores other files', () {
      final files = getJsonFiles(dir.path, 'en');
      expect(names(files), ['app.json', 'home.json']);
    });

    test('throws when the locale folder does not exist', () {
      expect(
        () => getJsonFiles(dir.path, 'fr'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Directory not found'),
          ),
        ),
      );
    });

    test('returns an empty list for an empty locale folder', () {
      Directory('${dir.path}/de').createSync();
      expect(getJsonFiles(dir.path, 'de'), isEmpty);
    });
  });

  group('getLanguages', () {
    test('returns one model per locale, in order', () {
      final languages = getLanguages(dir.path, ['ar', 'en']);

      expect(languages.map((l) => l.code), ['ar', 'en']);
      expect(names(languages[0].jsonFiles), ['app.json']);
      expect(names(languages[1].jsonFiles), ['app.json', 'home.json']);
    });

    test('returns nothing for no locales', () {
      expect(getLanguages(dir.path, []), isEmpty);
    });

    test('throws when one of the locales is missing', () {
      expect(() => getLanguages(dir.path, ['en', 'fr']), throwsException);
    });
  });
}
