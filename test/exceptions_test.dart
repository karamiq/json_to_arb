import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart';

void main() {
  group('JsonToArbException', () {
    test('keeps the message', () {
      expect(JsonToArbException('boom').message, 'boom');
    });

    test('toString is a red [ERROR] line', () {
      expect(
        JsonToArbException('boom').toString(),
        '\x1B[31m[ERROR] boom\x1B[0m',
      );
    });

    test('is an Exception', () {
      expect(JsonToArbException('boom'), isA<Exception>());
    });
  });

  group('SkipFileException', () {
    test('is a JsonToArbException with the same message', () {
      final e = SkipFileException('skip me');
      expect(e, isA<JsonToArbException>());
      expect(e.message, 'skip me');
      expect(e.toString(), contains('[ERROR] skip me'));
    });
  });
}
