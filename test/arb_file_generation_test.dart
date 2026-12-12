import 'package:test/test.dart';
import 'package:json_to_arb/json_to_arb.dart';

void main() {
  test('keeps @metadata intact', () {
    final out = flattenJson({
      'greeting': 'Hi {name}',
      '@greeting': {
        'placeholders': {
          'name': {'type': 'String'},
        },
      },
    }, parentKey: 'home');

    expect(out['homeGreeting'], 'Hi {name}');
    expect(out['@homeGreeting'], {
      'placeholders': {
        'name': {'type': 'String'},
      },
    });
  });

  test('skips @@locale', () {
    final out = flattenJson({'@@locale': 'en', 'a': 'x'}, parentKey: 'home');
    expect(out.containsKey('home@@locale'), isFalse);
  });

  test('throws on duplicate key inside one file', () {
    expect(
      () => flattenJson({
        'a': {'b': 'x'},
        'aB': 'y',
      }),
      throwsA(isA<JsonToArbException>()),
    );
  });

  test('throws on orphan metadata', () {
    expect(
      () => checkOrphanMetadata({'@homeGreting': {}}),
      throwsA(isA<JsonToArbException>()),
    );
  });
}
