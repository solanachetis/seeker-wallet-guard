import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/amounts.dart';

void main() {
  test('unlimited', () {
    expect(formatAmount('18446744073709551615', 6, unlimited: true, lang: 'fr'), 'illimité');
    expect(formatAmount('18446744073709551615', 6, unlimited: true, lang: 'en'), 'unlimited');
  });
  test('french decimals', () => expect(formatAmount('2500000', 6, unlimited: false, lang: 'fr'), '2,5'));
  test('english decimals', () => expect(formatAmount('2500000', 6, unlimited: false, lang: 'en'), '2.5'));
  test('whole numbers and tiny amounts', () {
    expect(formatAmount('3000000', 6, unlimited: false, lang: 'en'), '3');
    expect(formatAmount('1', 6, unlimited: false, lang: 'en'), '0.000001');
    expect(formatAmount('0', 0, unlimited: false, lang: 'en'), '0');
  });
  test('huge amount without decimals does not overflow', () {
    expect(formatAmount('9223372036854775808', 0, unlimited: false, lang: 'en'), '9223372036854775808');
  });
  test('no decimals', () {
    expect(formatAmount('42', null, unlimited: false, lang: 'en'), '42 base units');
    expect(formatAmount('42', null, unlimited: false, lang: 'fr'), '42 unités de base');
  });
  test('short address', () {
    expect(shortAddress('TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'), 'Toke…Q5DA');
    expect(shortAddress('abc'), 'abc');
  });
}
