import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/risk.dart';
import 'package:seeker_wallet_guard/src/strings.dart';

void main() {
  test('each guard level has its step on the scale', () {
    expect(itemRisk('INFO'), 1);
    expect(itemRisk(null), 1);
    expect(itemRisk('UNCHECKED'), 2);
    expect(itemRisk('WARNING'), 3);
    expect(itemRisk('DANGER'), 4);
  });

  test('the whole is its worst part, and two dangers make 5', () {
    expect(overallRisk([]), 1);
    expect(overallRisk(['INFO', 'UNCHECKED']), 2);
    expect(overallRisk(['WARNING', 'DANGER', 'INFO']), 4);
    expect(overallRisk(['DANGER', 'DANGER']), 5);
    expect(overallRisk(['DANGER', 'WARNING', 'DANGER', 'DANGER']), 5);
  });

  test('every step has a word in both languages', () {
    expect([for (var n = 1; n <= 5; n++) AppStrings.fr(riskWord(n))],
        ['Risque faible', 'Risque incertain', 'Risque marqué', 'Risque fort', 'Risque très fort']);
    expect([for (var n = 1; n <= 5; n++) AppStrings.en(riskWord(n))],
        ['Low risk', 'Uncertain risk', 'Notable risk', 'High risk', 'Very high risk']);
  });
}
