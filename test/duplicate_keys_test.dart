import 'dart:io';

import 'package:json_to_arb/json_to_arb.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  late JsonToArbModel model;

  setUp(() {
    root = Directory.systemTemp.createTempSync('json_to_arb_dup_');
    model = JsonToArbModel(
      source: root.path,
      output: '${root.path}/out',
      locales: ['en'],
      logging: false,
    );
  });

  tearDown(() => root.deleteSync(recursive: true));

  File writeJson(String relativePath, String content) {
    final file = File('${root.path}/$relativePath')
      ..createSync(recursive: true);
    file.writeAsStringSync(content);
    return file;
  }

  test('throws when two files produce the same key', () {
    final a = writeJson('en/auth/login.json', '{"title": "Sign in"}');
    final b = writeJson('en/authLogin.json', '{"title": "Log in now"}');
    final language = LangaugeModel(code: 'en', jsonFiles: [a, b]);

    expect(
      () => readAllJsonFilesForLanguage(language, model),
      throwsA(
        isA<JsonToArbException>()
            .having((e) => e.message, 'message', contains('authLoginTitle'))
            .having((e) => e.message, 'message', contains('authLogin.json'))
            .having((e) => e.message, 'message', contains('login.json')),
      ),
    );
  });

  test('merges files whose keys do not collide', () {
    final a = writeJson('en/auth/login.json', '{"title": "Sign in"}');
    final b = writeJson('en/auth/signup.json', '{"title": "Create account"}');
    final language = LangaugeModel(code: 'en', jsonFiles: [a, b]);

    final result = readAllJsonFilesForLanguage(language, model);

    expect(result, {
      'authLoginTitle': 'Sign in',
      'authSignupTitle': 'Create account',
    });
  });
}
