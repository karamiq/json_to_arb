import 'dart:io';

import 'package:test/test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  group('flattenJson', () {
    test('returns flat maps unchanged without a parent key', () {
      expect(flattenJson({'a': '1', 'b': '2'}), {'a': '1', 'b': '2'});
    });

    test('prefixes keys with the parent key in camelCase', () {
      expect(flattenJson({'title': 'Hi', 'body': 'Text'}, parentKey: 'home'), {
        'homeTitle': 'Hi',
        'homeBody': 'Text',
      });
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

    for (final v in [
      5,
      true,
      [1],
      null,
    ]) {
      test('rejects ${v.runtimeType} value, naming the key', () {
        expect(
          () => flattenJson({'k': v}, parentKey: 'x'),
          throwsA(
            isA<JsonToArbException>().having(
              (e) => e.message,
              'message',
              contains('"xK" must be a string'),
            ),
          ),
        );
      });
    }

    test('allows @metadata maps, which are not translations', () {
      expect(
        () => flattenJson({
          'a': 'x',
          '@a': {'description': 'd'},
        }),
        returnsNormally,
      );
    });

    test('rejects non-string values inside nested maps', () {
      expect(
        () => flattenJson({
          'a': {'b': 5},
        }, parentKey: 'x'),
        throwsA(isA<JsonToArbException>()),
      );
    });

    test('returns an empty map for empty input', () {
      expect(flattenJson({}, parentKey: 'x'), isEmpty);
    });
  });

  group('toCamel', () {
    test('handles _, -, . and mixed separators', () {
      expect(toCamel('home_screen'), 'homeScreen');
      expect(toCamel('user-profile'), 'userProfile');
      expect(toCamel('home.page'), 'homePage');
      expect(toCamel('my_sub-page.v2'), 'mySubPageV2');
      expect(toCamel('home'), 'home');
    });
  });

  group('handleJsonFileErrors', () {
    test('accepts a JSON object', () {
      expect(
        () => handleJsonFileErrors('{"a": "b"}', 'f.json'),
        returnsNormally,
      );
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
            contains('Invalid JSON'),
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
      expect(readAndProcessJsonFile(file, model), {'firstSecondExtraKey': 'v'});
    });

    test('works with Windows-style separators in the source path', () {
      final file = writeFile(dir, 'en/profile/settings.json', {'a': 'b'});
      final windowsModel = JsonToArbModel(
        source: dir.path.replaceAll('/', '\\'),
        output: 'unused',
        locales: ['en'],
      );
      final windowsFile = File(file.path.replaceAll('/', '\\'));

      expect(readAndProcessJsonFile(windowsFile, windowsModel), {
        'profileSettingsA': 'b',
      });
    }, testOn: 'windows');

    test('converts dots in the file name to camelCase', () {
      final file = writeFile(dir, 'en/home.page.json', {'t': 'x'});
      expect(readAndProcessJsonFile(file, model), {'homePageT': 'x'});
    });

    test('removes only the trailing .json', () {
      final file = writeFile(dir, 'en/a.json.backup.json', {'t': 'x'});
      expect(readAndProcessJsonFile(file, model).keys.single, 'aJsonBackupT');
    });

    test('fails on a non-string value, naming the file and key', () {
      final file = writeFile(dir, 'en/cart.json', {'count': 5});
      expect(
        () => readAndProcessJsonFile(file, model),
        throwsA(
          isA<JsonToArbException>().having(
            (e) => e.message,
            'message',
            allOf(contains('cart.json'), contains('"cartCount"')),
          ),
        ),
      );
    });

    test('converts snake_case and kebab-case paths to camelCase', () {
      final file = writeFile(dir, 'en/user-profile/home_screen.json', {
        'title': 'x',
      });
      expect(readAndProcessJsonFile(file, model), {
        'userProfileHomeScreenTitle': 'x',
      });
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

    test('malformed JSON error has a single [ERROR]', () {
      final file = writeFile(dir, 'en/bad.json', '{"a": ');
      try {
        readAndProcessJsonFile(file, model);
        fail('should throw');
      } on JsonToArbException catch (e) {
        expect('[ERROR]'.allMatches(e.toString()).length, 1);
        expect(e.toString(), isNot(contains('#0')));
      }
    });

    test('wraps a missing file in a JsonToArbException', () {
      expect(
        () => readAndProcessJsonFile(File('${dir.path}/en/nope.json'), model),
        throwsA(isA<JsonToArbException>()),
      );
    });

    group('key prefix from file names', () {
      test('names starting with a capital become camelCase', () {
        final file = writeFile(dir, 'en/Settings/Profile.json', {'title': 'x'});
        expect(
          readAndProcessJsonFile(file, model).keys.single,
          'settingsProfileTitle',
        );
      });

      test('all-caps names are converted', () {
        final file = writeFile(dir, 'en/HOME_SCREEN.json', {'title': 'x'});
        expect(
          readAndProcessJsonFile(file, model).keys.single,
          'homeScreenTitle',
        );
      });

      for (final name in ['1_intro.json', '_.json', '.json']) {
        test('rejects "$name", which cannot form a valid key', () {
          final file = writeFile(dir, 'en/$name', {'title': 'x'});
          expect(
            () => readAndProcessJsonFile(file, model),
            throwsA(
              isA<JsonToArbException>().having(
                (e) => e.message,
                'message',
                contains(name),
              ),
            ),
          );
        });
      }

      // Guard: converting HOME_SCREEN must not flatten names that are
      // already camelCase.
      test('existing camelCase names are kept', () {
        final file = writeFile(dir, 'en/userProfile.json', {'title': 'x'});
        expect(
          readAndProcessJsonFile(file, model).keys.single,
          'userProfileTitle',
        );
      });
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

    test('creates the output folder if it is missing', () {
      expect(Directory(model.output).existsSync(), isFalse);
      readAllJsonFilesForLanguage(
        LangaugeModel(code: 'en', jsonFiles: []),
        model,
      );
      expect(Directory(model.output).existsSync(), isTrue);
    });

    test('merges every file of the language', () {
      final language = LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/app.json', {'name': 'App'}),
          writeFile(dir, 'en/home/title.json', {'text': 'Home'}),
        ],
      );

      expect(readAllJsonFilesForLanguage(language, model), {
        'appName': 'App',
        'homeTitleText': 'Home',
      });
    });

    test('skips empty files and keeps the rest', () {
      final language = LangaugeModel(
        code: 'en',
        jsonFiles: [
          writeFile(dir, 'en/empty.json', '  '),
          writeFile(dir, 'en/app.json', {'name': 'App'}),
        ],
      );

      late Map<String, dynamic> result;
      capturePrints(() {
        result = readAllJsonFilesForLanguage(language, model);
      });

      expect(result, {'appName': 'App'});
    });

    test('fails on malformed files instead of skipping them', () {
      final language = LangaugeModel(
        code: 'en',
        jsonFiles: [writeFile(dir, 'en/bad.json', 'not json')],
      );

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
