import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/paste.dart';

void main() {
  final bytes = List<int>.generate(70, (i) => (i * 37) % 256);
  final b64 = base64.encode(bytes);

  test('decode trims whitespace and newlines', () {
    final messy = '  ${b64.substring(0, 20)}\n${b64.substring(20, 50)}\r\n\t${b64.substring(50)}  ';
    expect(decodePastedTransaction(messy), bytes);
  });

  test('decode accepts url-safe base64 without padding', () {
    final urlSafe = base64Url.encode(bytes).replaceAll('=', '');
    expect(decodePastedTransaction(urlSafe), bytes);
  });

  test('decode returns null for empty or garbage', () {
    expect(decodePastedTransaction(''), isNull);
    expect(decodePastedTransaction('   \n '), isNull);
    expect(decodePastedTransaction('!!! not base64 ???'), isNull);
    expect(decodePastedTransaction('abcde'), isNull, reason: 'impossible base64 length');
  });
}
