import 'package:flutter_test/flutter_test.dart';

import 'package:banca_segura/network/api_client.dart';

void main() {
  group('redactSensitiveLogLine', () {
    test('enmascara Authorization Bearer en logs', () {
      const line =
          'headers: {Authorization: Bearer eyJhbGciOiJIUzI1NiIs Content-Type: application/json}';

      final redacted = redactSensitiveLogLine(line);

      expect(redacted, contains('Authorization: Bearer ***REDACTED***'));
      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1Ni')));
    });

    test('no altera lineas sin Authorization', () {
      const line = 'headers: {Content-Type: application/json}';

      final redacted = redactSensitiveLogLine(line);

      expect(redacted, line);
    });
  });
}

