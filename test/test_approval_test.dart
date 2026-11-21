import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/bridge/guard_api.g.dart';
import 'package:seeker_wallet_guard/src/settings.dart';

import 'app_harness.dart';
import 'fakes.dart';

void main() {
  late FakeGuardApi api;
  late List<List<ApprovalMsg>> scans;

  setUp(() {
    scans = [[], [approval(unlimited: true, level: 'DANGER', amount: '18446744073709551615')]];
    api = FakeGuardApi();
    api.onScan = (_, _, _) async => scans.length > 1 ? scans.removeAt(0) : scans.first;
    api.onTestApproval = (_, _) async => Uint8List.fromList([3, 3]);
    api.onSend = (_, _) async => 'TESTSIG';
    api.onStatus = (_, _) async => 'confirmed';
  });

  Future<void> openApprovals(WidgetTester tester, {required bool isDebug, required SolanaNetwork network, FakeSigner? signer}) async {
    await pumpApp(tester,
        authorization: authorizationFor(testOwner), api: api, isDebug: isDebug, settings: AppSettings(network: network), signer: signer);
    await tester.tap(find.text('Mes autorisations'));
    await tester.pumpAndSettle();
  }

  testWidgets('test approval button only in debug on devnet', (tester) async {
    await openApprovals(tester, isDebug: true, network: SolanaNetwork.devnet);
    expect(find.text('Créer une autorisation de test'), findsOneWidget);
    expect(find.textContaining('Devnet seulement'), findsOneWidget);
  });

  testWidgets('no test approval button on mainnet', (tester) async {
    await openApprovals(tester, isDebug: true, network: SolanaNetwork.mainnet);
    expect(find.text('Créer une autorisation de test'), findsNothing);
  });

  testWidgets('no test approval button in release builds', (tester) async {
    await openApprovals(tester, isDebug: false, network: SolanaNetwork.devnet);
    expect(find.text('Créer une autorisation de test'), findsNothing);
  });

  testWidgets('test approval flow signs, sends, then rescans', (tester) async {
    Uint8List? sent;
    api.onSend = (b, rpc) async {
      sent = b;
      expect(rpc, 'https://api.devnet.solana.com');
      return 'TESTSIG';
    };
    final signer = FakeSigner((tx) async => Uint8List.fromList([...tx, 8]));
    await openApprovals(tester, isDebug: true, network: SolanaNetwork.devnet, signer: signer);
    await tester.tap(find.text('Créer une autorisation de test'));
    await tester.pumpAndSettle();
    expect(signer.calls, 1);
    expect(sent, [3, 3, 8]);
    expect(api.count('scanApprovals'), 2);
    expect(find.textContaining('illimité'), findsOneWidget);
    expect(find.text('Autorisation de test créée.'), findsOneWidget);
  });

  testWidgets('test approval not signed changes nothing', (tester) async {
    final signer = FakeSigner((_) async => throw PlatformException(code: 'x'));
    await openApprovals(tester, isDebug: true, network: SolanaNetwork.devnet, signer: signer);
    await tester.tap(find.text('Créer une autorisation de test'));
    await tester.pumpAndSettle();
    expect(api.count('sendSigned'), 0);
  });
}
