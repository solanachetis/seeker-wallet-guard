import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/strings.dart';

void main() {
  final banned = RegExp(r'\b(sûr|sûre|sans risque|aucun risque|safe|no risk)\b', caseSensitive: false);

  for (final s in [AppStrings.fr, AppStrings.en]) {
    test('${s.lang} has every sentence, none empty', () {
      for (final key in S.values) {
        expect(s.texts[key], isNotNull, reason: '${s.lang} misses $key');
        expect(s.texts[key]!.trim(), isNotEmpty, reason: '${s.lang} $key');
      }
    });

    test('${s.lang} never says safe', () {
      for (final e in s.texts.entries) {
        expect(banned.hasMatch(e.value), isFalse, reason: '${s.lang} ${e.key}: ${e.value}');
      }
    });

    test('${s.lang} placeholders match the other language', () {
      final other = s.lang == 'fr' ? AppStrings.en : AppStrings.fr;
      final names = RegExp(r'\{(\w+)\}');
      for (final key in S.values) {
        final mine = names.allMatches(s.texts[key]!).map((m) => m[1]).toSet();
        final theirs = names.allMatches(other.texts[key]!).map((m) => m[1]).toSet();
        expect(mine, theirs, reason: '$key');
      }
    });
  }

  test('values are filled in', () {
    expect(AppStrings.fr(S.networkIs, {'network': 'Devnet'}), 'Réseau : Devnet');
  });

  test('green verdict wording is exact', () {
    expect(AppStrings.fr(S.verdictNothing), 'Rien de dangereux détecté parmi les règles connues');
    expect(AppStrings.en(S.verdictNothing), 'Nothing dangerous found among the known rules');
  });

  test('french is the default for anything but en', () {
    expect(AppStrings.of('de').lang, 'fr');
    expect(AppStrings.of('en').lang, 'en');
  });

  test('closing the wallet is not called a lost connection', () {
    // The Seeker Wallet has no reject button: closing it arrives as sessionClosed.
    final (frTitle, frBody) = walletDialogStrings('fr').error(SeekerConnectErrorCode.sessionClosed);
    expect(frTitle, 'Seeker Wallet fermé');
    expect(frBody, contains("Rien n'a été signé"));
    final (enTitle, enBody) = walletDialogStrings('en').error(SeekerConnectErrorCode.sessionClosed);
    expect(enTitle, 'Seeker Wallet closed');
    expect(enBody, contains('Nothing was signed'));
    expect(walletDialogStrings('fr').progressTitle, SeekerConnectStrings.fr.progressTitle);
  });
}
