import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/bridge/guard_api.g.dart';

import 'app_harness.dart';
import 'fakes.dart';

void main() {
  late FakeGuardApi api;
  late List<List<ApprovalMsg>> scans;

  setUp(() {
    scans = [];
    api = FakeGuardApi();
    api.onScan = (_, _, _) async => scans.length > 1 ? scans.removeAt(0) : scans.first;
    api.onBuildRevoke = (_, _, _, _) async => Uint8List.fromList([1]);
    api.onSend = (_, _) async => 'SIGNATURE123';
  });

  Future<Harness> openApprovals(WidgetTester tester, {FakeSigner? signer}) async {
    return pumpApp(tester, authorization: authorizationFor(testOwner), api: api, signer: signer);
  }

  final unlimited = approval(account: 'AcctUnlimited', amount: '18446744073709551615', unlimited: true, level: 'DANGER', message: 'Permet à Dele…abcd de dépenser TOUS les jetons de Acct…ited, sans limite, sans te redemander.');

  testWidgets('scan asks the connected wallet, the chosen rpc and the language', (tester) async {
    String? args;
    api.onScan = (owner, rpc, lang) async {
      args = '$owner|$rpc|$lang';
      return [];
    };
    await openApprovals(tester);
    expect(args, '$testOwner|https://api.mainnet-beta.solana.com|fr');
  });

  testWidgets('empty list message', (tester) async {
    scans = [[]];
    await openApprovals(tester);
    expect(find.text('Aucune autorisation de dépense ouverte.'), findsOneWidget);
  });

  testWidgets('wallet level is its worst permission; each row has its own step', (tester) async {
    final semantics = tester.ensureSemantics();
    scans = [[approval(), unlimited]];
    await openApprovals(tester);
    expect(find.text('ILLIMITÉ'), findsOneWidget);
    expect(find.textContaining('2,5'), findsOneWidget);
    expect(find.text('2 autorisations ouvertes'), findsOneWidget);
    expect(find.textContaining('peut dépenser un jeton sans limite'), findsOneWidget);
    // The card and the unlimited row say 4; the limited row says 3.
    expect(find.bySemanticsLabel('Risque fort, niveau 4 sur 5'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Risque marqué, niveau 3 sur 5'), findsOneWidget);
    // Most serious first, whatever order the network gave.
    expect(tester.getTopLeft(find.text('ILLIMITÉ')).dy, lessThan(tester.getTopLeft(find.textContaining('2,5')).dy));
    semantics.dispose();
  });

  testWidgets('no permission is level 1 with the empty sentence, never safe', (tester) async {
    final semantics = tester.ensureSemantics();
    scans = [[]];
    await openApprovals(tester);
    expect(find.bySemanticsLabel('Risque faible, niveau 1 sur 5'), findsOneWidget);
    expect(find.text('Aucune autorisation de dépense ouverte.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('revoke straight from the list, after the same confirmation', (tester) async {
    scans = [[unlimited], []];
    api.onStatus = (_, _) async => 'confirmed';
    await openApprovals(tester);
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    expect(find.text('Révoquer cette autorisation ?'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(api.count('sendSigned'), 1);
    expect(api.count('scanApprovals'), 2);
    expect(find.text('Autorisation révoquée.'), findsOneWidget);
    expect(find.text('Aucune autorisation de dépense ouverte.'), findsOneWidget);
  });

  testWidgets('a revocation sent from the list but not confirmed cannot be sent again', (tester) async {
    scans = [[unlimited]];
    api.onStatus = (_, _) async => null;
    await openApprovals(tester);
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vérifie plus tard'), findsOneWidget);
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    expect(find.text('Révoquer cette autorisation ?'), findsNothing);
    expect(api.count('sendSigned'), 1);
  });

  /// Away to another app (the wallet, for instance), then back.
  void leaveAndComeBack(WidgetTester tester) {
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
  }

  testWidgets('coming back to the app reads again when the last read is over a minute old', (tester) async {
    scans = [[]];
    var now = DateTime(2026, 11, 21, 18, 35);
    await pumpApp(tester, authorization: authorizationFor(testOwner), api: api, clock: () => now);
    expect(find.textContaining('lu à 18:35'), findsOneWidget);
    now = now.add(const Duration(seconds: 30));
    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(api.count('scanApprovals'), 1);
    now = now.add(const Duration(hours: 3));
    leaveAndComeBack(tester);
    await tester.pumpAndSettle();
    expect(api.count('scanApprovals'), 2);
    expect(find.textContaining('lu à 21:35'), findsOneWidget);
  });

  testWidgets('rate limited shows saturated message and retry reads again', (tester) async {
    var calls = 0;
    api.onScan = (_, _, _) async {
      calls++;
      if (calls == 1) throw PlatformException(code: 'rpcRateLimited');
      return [];
    };
    await openApprovals(tester);
    expect(find.textContaining('Le serveur est saturé'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune autorisation de dépense ouverte.'), findsOneWidget);
  });

  testWidgets('network failure message', (tester) async {
    api.onScan = (_, _, _) async => throw PlatformException(code: 'rpcFailed');
    await openApprovals(tester);
    expect(find.text('Impossible de lire le réseau.'), findsOneWidget);
  });

  Future<void> revokeFirst(WidgetTester tester) async {
    await tester.tap(find.text('ILLIMITÉ'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tout ce jeton, sans limite'), findsOneWidget);
    expect(find.textContaining('ne veut pas dire arnaque'), findsOneWidget);
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    expect(find.text('Révoquer cette autorisation ?'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
  }

  testWidgets('revoke confirmed rescans from network', (tester) async {
    scans = [[unlimited], []];
    api.onStatus = (_, _) async => 'confirmed';
    await openApprovals(tester);
    await revokeFirst(tester);
    expect(api.count('scanApprovals'), 2);
    expect(find.text('Aucune autorisation de dépense ouverte.'), findsOneWidget);
    expect(find.text('Autorisation révoquée.'), findsOneWidget);
  });

  testWidgets('cancel in the confirmation opens nothing', (tester) async {
    scans = [[unlimited]];
    final signer = FakeSigner((tx) async => tx);
    await openApprovals(tester, signer: signer);
    await tester.tap(find.text('ILLIMITÉ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Révoquer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(signer.calls, 0);
    expect(api.count('buildRevoke'), 0);
  });

  testWidgets('revoke not signed keeps the row', (tester) async {
    scans = [[unlimited]];
    final signer = FakeSigner((_) async => throw const SeekerConnectException(SeekerConnectErrorCode.sessionClosed, 'x'));
    await openApprovals(tester, signer: signer);
    await revokeFirst(tester);
    expect(find.text("Pas signé : rien n'a changé."), findsOneWidget);
    expect(api.count('sendSigned'), 0);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('ILLIMITÉ'), findsOneWidget);
  });

  testWidgets('revoke pending shows check-later and no retry button', (tester) async {
    scans = [[unlimited]];
    api.onStatus = (_, _) async => null;
    await openApprovals(tester);
    await revokeFirst(tester);
    expect(find.textContaining('Vérifie plus tard'), findsOneWidget);
    expect(find.textContaining('SIGNATURE123'), findsOneWidget);
    expect(find.text('Révoquer'), findsNothing);
    expect(api.count('sendSigned'), 1);
  });

  testWidgets('revoke failure shows the reason', (tester) async {
    scans = [[unlimited]];
    api.onStatus = (_, _) async => 'failed: {"InstructionError":[0,"Custom"]}';
    await openApprovals(tester);
    await revokeFirst(tester);
    expect(find.textContaining('Échec'), findsOneWidget);
  });
}
