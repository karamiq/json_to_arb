import 'package:flutter_test/flutter_test.dart';
import 'package:json_to_arb/json_to_arb.dart';

import 'helpers/test_utils.dart';

void main() {
  group('Logger', () {
    const reset = '\x1B[0m';
    const red = '\x1B[31m';
    const green = '\x1B[32m';
    const yellow = '\x1B[33m';
    const blue = '\x1B[34m';

    final cases = <String, (void Function(String), String)>{
      'success': (Logger.success, '$green[SUCCESS] msg$reset'),
      'warning': (Logger.warning, '$yellow[WARNING] msg$reset'),
      'error': (Logger.error, '$red[ERROR] msg$reset'),
      'info': (Logger.info, '$blue[INFO] msg$reset'),
      'yellow': (Logger.yellow, '${yellow}msg$reset'),
      'green': (Logger.green, '${green}msg$reset'),
      'red': (Logger.red, '${red}msg$reset'),
    };

    cases.forEach((name, testCase) {
      final (log, expected) = testCase;
      test('$name prints a colored line', () {
        final lines = capturePrints(() => log('msg'));
        expect(lines, [expected]);
      });
    });
  });
}
