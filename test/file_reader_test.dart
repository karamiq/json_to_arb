import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  group('flattenJson', () {
    test('returns flat maps unchanged without a parent key', () {
      expect(flattenJson({'a': '1', 'b': 2}), {'a': '1', 'b': 2});
    });

    test('prefixes keys with the parent key in camelCase', () {
      expect(
        flattenJson({'title': 'Hi', 'body': 'Text'}, parentKey: 'home'),
        {'homeTitle': 'Hi', 'homeBody': 'Text'},
      );
    });

    test('flattens nested maps', () {
      expect(
        flattenJson({
          'login': {
            'title': 'Login',
            'errors': {'empty': 'Required'},
          },
        }, parentKey: 'auth'),
        {'authLoginTitle': 'Login', 'authLoginErrorsEmpty': 'Required'},
      );
    });

    test('keeps non-map values such as lists, numbers and null', () {
      expect(
        flattenJson({'list': [1, 2], 'n': 3, 'nothing': null}, parentKey: 'x'),
        {'xList': [1, 2], 'xN': 3, 'xNothing': null},
      );
    });

    test('returns an empty map for empty input', () {
      expect(flattenJson({}, parentKey: 'x'), isEmpty);
    });
  });

  group('handleJsonFileErrors', () {
    test('accepts a JSON object', () {
      expect(() => handleJsonFileErrors('{"a": "b"}', 'f.json'), returnsNormally);
    });

    test('skips empty and whitespace-only content', () {
      for (final content in ['', '   \n\t ']) {
        expect(
          () => handleJsonFileErrors(content, 'f.json'),
          throwsA(isA<SkipFileException>()),
        );
      }
    });

    test('rejects malformed JSON', () {
      expect(
        () => handleJsonFileErrors('{"a": ', 'f.json'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Failed to parse JSON in file: f.json'),
          ),
        ),
      );
    });

    test('rejects a root that is not an object', () {
      for (final content in ['[1, 2]', '"text"', '42']) {
        expect(
          () => handleJsonFileErrors(content, 'f.json'),
          throwsA(isA<FormatException>()),
        );
      }
    });
  });

  group('readAndProcessJsonFile', () {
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

    test('prefixes keys with the file name', () {
      final file = writeFile(dir, 'en/home.json', {'title': 'Home'});
      expect(readAndProcessJsonFile(file, model), {'homeTitle': 'Home'});
    });

    test('prefixes keys with nested folder names in camelCase', () {
      final file = writeFile(dir, 'en/first/second/extra.json', {'key': 'v'});
      expect(
        readAndProcessJsonFile(file, model),
        {'firstSecondExtraKey': 'v'},
      );
    });

    test('works with Windows-style separators in the source path', () {
      final file = writeFile(dir, 'en/profile/settings.json', {'a': 'b'});
      final windowsModel = JsonToArbModel(
        source: dir.path.replaceAll('/', '\\'),
        output: 'unused',
        locales: ['en'],
      );
      final windowsFile = File(file.path.replaceAll('/', '\\'));

      expect(
        readAndProcessJsonFile(windowsFile, windowsModel),
        {'profileSettingsA': 'b'},
      );
    });

    test('removes dots from the file name', () {
      final file = writeFile(dir, 'en/home.page.json', {'t': 'x'});
      expect(readAndProcessJsonFile(file, model), {'homepageT': 'x'});
    });

    test('rethrows SkipFileException for an empty file and warns', () {
      final file = writeFile(dir, 'en/empty.json', '');

      final lines = capturePrints(() {
        expect(
          () => readAndProcessJsonFile(file, model),
          throwsA(isA<SkipFileException>()),
        );
      });

      expect(lines, hasLength(1));
      expect(stripAnsi(lines.single), contains('[WARNING] Skipping file'));
    });

    test('wraps malformed JSON in a JsonToArbException', () {
      final file = writeFile(dir, 'en/bad.json', '{"a": ');
      expect(
        () => readAndProcessJsonFile(file, model),
        throwsA(
          isA<JsonToArbException>()
              .having((e) => e, 'type', isNot(isA<SkipFileException>()))
              .having((e) => e.message, 'message', contains('bad.json')),
        ),
      );
    });

    test('wraps a missing file in a JsonToArbException', () {
      expect(
        () => readAndProcessJsonFile(File('${dir.path}/en/nope.json'), model),
        throwsA(isA<JsonToArbException>()),
      );
    });
  });

  group('readAllJsonFilesForLanguage', () {
    late Directory dir;
    late JsonToArbModel model;

    setUp(() {
      dir = createTempDir(addTearDown);
      model = JsonToArbModel(
        source: dir.path,
        output: '${dir.path}/out',
        locales: ['en'],
      );
    });

    test('merges every file of the language', () {
      final language = LangaugeModel(code: 'en', jsonFiles: [
        writeFile(dir, 'en/app.json', {'name': 'App'}),
        writeFile(dir, 'en/home/title.json', {'text': 'Home'}),
      ]);

      expect(readAllJsonFilesForLanguage(language, model), {
        'appName': 'App',
        'homeTitleText': 'Home',
      });
    });

    test('skips empty files and keeps the rest', () {
      final language = LangaugeModel(code: 'en', jsonFiles: [
        writeFile(dir, 'en/empty.json', '  '),
        writeFile(dir, 'en/app.json', {'name': 'App'}),
      ]);

      late Map<String, dynamic> result;
      capturePrints(() {
        result = readAllJsonFilesForLanguage(language, model);
      });

      expect(result, {'appName': 'App'});
    });

    test('fails on malformed files instead of skipping them', () {
      final language = LangaugeModel(code: 'en', jsonFiles: [
        writeFile(dir, 'en/bad.json', 'not json'),
      ]);

      expect(
        () => readAllJsonFilesForLanguage(language, model),
        throwsA(isA<JsonToArbException>()),
      );
    });

    test('returns an empty map for a language without files', () {
      final language = LangaugeModel(code: 'en', jsonFiles: []);
      expect(readAllJsonFilesForLanguage(language, model), isEmpty);
    });
  });
}
