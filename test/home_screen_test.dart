import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/settings.dart';

import 'app_harness.dart';
import 'fakes.dart';

void main() {
  testWidgets('home shows network, unofficial notice and connect button when disconnected', (tester) async {
    await pumpApp(tester);
    expect(find.text('Réseau : Mainnet'), findsOneWidget);
    expect(find.textContaining('non officielle'), findsWidgets);
    expect(find.textContaining('même réseau (Mainnet)'), findsOneWidget);
    expect(find.byType(SeekerConnectButton), findsOneWidget);
    expect(find.text('Mes autorisations'), findsNothing);
    expect(find.text('Tester une transaction'), findsOneWidget);
  });

  testWidgets('connected wallet shows its short address and the permissions button', (tester) async {
    await pumpApp(tester, authorization: authorizationFor(testOwner));
    expect(find.text('Wallet : Owne…1111'), findsOneWidget);
    expect(find.text('Mes autorisations'), findsOneWidget);
    expect(find.byType(SeekerConnectButton), findsNothing);
  });

  testWidgets('connect button connects through the wallet session', (tester) async {
    final h = await pumpApp(tester);
    h.session.next = authorizationFor(testOwner);
    await tester.tap(find.byType(SeekerConnectButton));
    await tester.pumpAndSettle();
    expect(h.session.log, contains('connect'));
    expect(find.text('Wallet : Owne…1111'), findsOneWidget);
  });

  testWidgets('a declined connection keeps the app usable', (tester) async {
    final h = await pumpApp(tester);
    await tester.tap(find.byType(SeekerConnectButton));
    await tester.pumpAndSettle();
    expect(h.controller.authorization, isNull);
    expect(find.byType(SeekerConnectButton), findsOneWidget);
  });

  testWidgets('disconnect forgets the wallet', (tester) async {
    final h = await pumpApp(tester, authorization: authorizationFor(testOwner));
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(h.session.log, contains('disconnect'));
    expect(find.byType(SeekerConnectButton), findsOneWidget);
  });

  testWidgets('english when chosen', (tester) async {
    await pumpApp(tester, settings: const AppSettings(lang: 'en', network: SolanaNetwork.devnet));
    expect(find.text('Network: Devnet'), findsOneWidget);
    expect(find.text('Check a transaction'), findsOneWidget);
  });
}
