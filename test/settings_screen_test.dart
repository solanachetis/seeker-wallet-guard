import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/settings.dart';

import 'app_harness.dart';
import 'fakes.dart';

void main() {
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
  }

  testWidgets('changing network disconnects and reconfigures with the new chain', (tester) async {
    final h = await pumpApp(tester, authorization: authorizationFor(testOwner));
    await openSettings(tester);
    await tester.tap(find.text('Devnet'));
    await tester.pumpAndSettle();
    final i = h.session.log.indexOf('disconnect');
    expect(i, greaterThanOrEqualTo(0));
    expect(h.session.log.indexOf('configure:devnet'), greaterThan(i));
    expect(h.controller.settings.network, SolanaNetwork.devnet);
    expect(h.controller.authorization, isNull);
  });

  testWidgets('choosing the same network does nothing', (tester) async {
    final h = await pumpApp(tester, authorization: authorizationFor(testOwner));
    await openSettings(tester);
    await tester.tap(find.text('Mainnet'));
    await tester.pumpAndSettle();
    expect(h.session.log, isNot(contains('disconnect')));
    expect(h.controller.authorization, isNotNull);
  });

  testWidgets('invalid rpc url is refused', (tester) async {
    final h = await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('rpcField')), 'http://x');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('doit commencer par https://'), findsOneWidget);
    expect(h.controller.settings.customRpc, isNull);
  });

  testWidgets('valid rpc url is saved and default restores the public one', (tester) async {
    final h = await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('rpcField')), ' https://my.rpc.example ');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(h.controller.settings.rpcUrl, 'https://my.rpc.example');
    expect((await SettingsStore().load()).customRpc, 'https://my.rpc.example');
    await tester.tap(find.text('Par défaut'));
    await tester.pumpAndSettle();
    expect(h.controller.settings.rpcUrl, 'https://api.mainnet-beta.solana.com');
  });

  testWidgets('language switch changes the texts', (tester) async {
    final h = await pumpApp(tester);
    await openSettings(tester);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(h.controller.settings.lang, 'en');
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('about says unofficial and what the app cannot do', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    expect(find.textContaining('non officielle'), findsWidgets);
    expect(find.textContaining('ne voit pas les demandes de signature des autres apps'), findsOneWidget);
  });

  testWidgets('custom rpc belongs to its network', (tester) async {
    final h = await pumpApp(tester);
    await openSettings(tester);
    await tester.enterText(find.byKey(const Key('rpcField')), 'https://mainnet.my.rpc');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Devnet'));
    await tester.pumpAndSettle();
    expect(h.controller.settings.rpcUrl, 'https://api.devnet.solana.com');
    await tester.tap(find.text('Mainnet'));
    await tester.pumpAndSettle();
    expect(h.controller.settings.rpcUrl, 'https://mainnet.my.rpc');
    expect((await SettingsStore().load()).rpcUrl, 'https://mainnet.my.rpc');
  });
}
