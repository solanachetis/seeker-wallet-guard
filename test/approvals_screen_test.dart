import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/bridge/guard_api.g.dart';
import 'package:seeker_wallet_guard/src/level_style.dart';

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
    final h = await pumpApp(tester, authorization: authorizationFor(testOwner), api: api, signer: signer);
    await tester.tap(find.text('Mes autorisations'));
    await tester.pumpAndSettle();
    return h;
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

  testWidgets('unlimited row shows illimité and red', (tester) async {
    scans = [[unlimited, approval()]];
    await openApprovals(tester);
    expect(find.textContaining('illimité'), findsOneWidget);
    expect(find.textContaining('2,5'), findsOneWidget);
    expect(find.text('Dangereux'), findsOneWidget);
    expect(find.text('À vérifier'), findsOneWidget);
    expect(levelStyle('DANGER').color, levelStyle('DANGER').color);
    expect(levelStyle('DANGER').color, isNot(levelStyle('WARNING').color));
    expect(levelStyle(null).color, levelStyle('INFO').color);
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
    await tester.tap(find.textContaining('illimité'));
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
    await tester.tap(find.textContaining('illimité'));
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
    expect(find.textContaining('illimité'), findsOneWidget);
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
