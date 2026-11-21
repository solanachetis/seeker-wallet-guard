import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/bridge/guard_api.g.dart';

import 'app_harness.dart';
import 'fakes.dart';

void main() {
  late FakeGuardApi api;
  String? checkedWallet;
  Uint8List? checkedBytes;

  final scamResult = CheckResultMsg(
    alerts: [
      AlertMsg(level: 'INFO', message: 'Envoie 0.001 SOL à Atta…1111.', instruction: 0),
      AlertMsg(level: 'DANGER', message: 'Permet à Atta…1111 de dépenser TOUS les jetons de xxxx…yyyy, sans limite, sans te redemander.', instruction: 1),
      AlertMsg(level: 'DANGER', message: 'Donne ton compte de jetons xxxx…yyyy à Atta…1111 : il deviendra propriétaire de tous les jetons qu\'il contient.', instruction: 2),
      AlertMsg(level: 'DANGER', message: 'Confie ton compte au programme Atta…1111 : il pourrait prendre tout ce qu\'il contient.', instruction: 3),
    ],
    verdict: 'DANGER',
    feePayer: testOwner,
    version: 'legacy',
    usesLookupTables: false,
  );

  setUp(() {
    checkedWallet = null;
    checkedBytes = null;
    api = FakeGuardApi();
    api.onCheck = (tx, wallet, lang) async {
      checkedWallet = wallet;
      checkedBytes = tx;
      return CheckResultMsg(alerts: [], verdict: null, feePayer: wallet, version: 'legacy', usesLookupTables: false);
    };
    api.onSample = (_) async => Uint8List.fromList([7, 7, 7]);
  });

  Future<void> openCheck(WidgetTester tester, {bool connected = true}) async {
    await pumpApp(tester, authorization: connected ? authorizationFor(testOwner) : null, api: api);
    await tester.tap(find.text('Vérifier'));
    await tester.pumpAndSettle();
  }

  Future<void> pasteAndCheck(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('txField')), text);
    await tester.tap(find.text('Analyser'));
    await tester.pumpAndSettle();
  }

  testWidgets('invalid paste shows not-a-transaction message without calling the bridge', (tester) async {
    await openCheck(tester);
    await pasteAndCheck(tester, '!!! nope');
    expect(find.text("Ce n'est pas une transaction que cette app sait lire."), findsOneWidget);
    expect(api.count('checkTransaction'), 0);
  });

  testWidgets('bridge refusal shows not-a-transaction message', (tester) async {
    api.onCheck = (_, _, _) async => throw PlatformException(code: 'invalidTransaction');
    await openCheck(tester);
    await pasteAndCheck(tester, base64.encode([1, 2, 3]));
    expect(find.text("Ce n'est pas une transaction que cette app sait lire."), findsOneWidget);
  });

  testWidgets('no alerts shows nothing-dangerous wording, never safe', (tester) async {
    await openCheck(tester);
    await pasteAndCheck(tester, base64.encode([1, 2, 3]));
    expect(find.text('Rien de dangereux détecté parmi les règles connues'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\bsûr\b|sans risque')), findsNothing);
    expect(checkedWallet, testOwner);
    expect(checkedBytes, [1, 2, 3]);
  });

  testWidgets('sample scam shows red verdict and three dangers', (tester) async {
    final semantics = tester.ensureSemantics();
    Uint8List? sampleChecked;
    api.onCheck = (tx, _, _) async {
      sampleChecked = tx;
      return scamResult;
    };
    await openCheck(tester);
    await tester.tap(find.text('Voir un exemple de piège'));
    await tester.pumpAndSettle();
    expect(sampleChecked, [7, 7, 7]);
    expect(find.text('EXEMPLE : NE JAMAIS SIGNER ÇA.'), findsOneWidget);
    expect(find.text('Dangereux : ne signe pas'), findsOneWidget);
    expect(find.textContaining('TOUS les jetons'), findsOneWidget);
    // Three dangers: the transaction is 5, each dangerous instruction is 4.
    expect(find.bySemanticsLabel('Risque très fort, niveau 5 sur 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Risque fort, niveau 4 sur 5'), findsNWidgets(3));
    expect(find.text('Instruction 1'), findsOneWidget);
    expect(find.text('Instruction 4'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('whole-transaction notes come first', (tester) async {
    api.onCheck = (_, _, _) async => CheckResultMsg(
          alerts: [
            AlertMsg(level: 'UNCHECKED', message: 'Appelle le programme Jup…', instruction: 0),
            AlertMsg(level: 'INFO', message: 'Les frais sont payés par Othe…r111, pas par ce wallet.', instruction: -1),
          ],
          verdict: 'UNCHECKED',
          feePayer: 'Other',
          version: 'v0',
          usesLookupTables: false,
        );
    await openCheck(tester);
    await pasteAndCheck(tester, base64.encode([1]));
    expect(find.textContaining("Programme illisible"), findsOneWidget);
    final txLabel = tester.getTopLeft(find.text('Transaction')).dy;
    final ixLabel = tester.getTopLeft(find.text('Instruction 1')).dy;
    expect(txLabel, lessThan(ixLabel));
  });

  testWidgets('without wallet asks for an address, then uses the typed one', (tester) async {
    await openCheck(tester, connected: false);
    await pasteAndCheck(tester, base64.encode([1]));
    expect(find.text('Connecte ton wallet ou tape son adresse.'), findsOneWidget);
    expect(api.count('checkTransaction'), 0);
    await tester.enterText(find.byKey(const Key('addressField')), '  $testOwner ');
    await tester.tap(find.text('Analyser'));
    await tester.pumpAndSettle();
    expect(checkedWallet, testOwner);
  });

  testWidgets('sharing to the app opens the check screen from home', (tester) async {
    api.sharedText = base64.encode([9, 9]);
    await pumpApp(tester, authorization: authorizationFor(testOwner), api: api);
    expect(checkedBytes, [9, 9]);
    expect(find.text('Rien de dangereux détecté parmi les règles connues'), findsOneWidget);
  });

  testWidgets('sharing while the app is open opens the check screen on resume', (tester) async {
    await pumpApp(tester, authorization: authorizationFor(testOwner), api: api);
    expect(checkedBytes, isNull);
    api.sharedText = base64.encode([8]);
    // The real Android sequence: away to the other app, then back.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(checkedBytes, [8]);
    expect(find.byKey(const Key('txField')), findsOneWidget);
  });

  testWidgets('sharing while another screen is open still opens the check screen', (tester) async {
    api.onScan = (_, _, _) async => [];
    await pumpApp(tester, authorization: authorizationFor(testOwner), api: api);
    await tester.tap(find.text('Réglages'));
    await tester.pumpAndSettle();
    api.sharedText = base64.encode([6]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(checkedBytes, [6]);
    expect(find.byKey(const Key('txField')), findsOneWidget);
  });
}
