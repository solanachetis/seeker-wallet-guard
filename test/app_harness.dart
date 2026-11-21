import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/app.dart';
import 'package:seeker_wallet_guard/src/app_controller.dart';
import 'package:seeker_wallet_guard/src/guard_repository.dart';
import 'package:seeker_wallet_guard/src/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

class Harness {
  Harness(this.session, this.controller, this.api, this.signer);

  final FakeWalletSession session;
  final AppController controller;
  final FakeGuardApi api;
  final FakeSigner signer;
}

/// The whole app with a fake wallet, a fake Kotlin bridge and no waiting between status polls.
Future<Harness> pumpApp(
  WidgetTester tester, {
  AppSettings settings = const AppSettings(),
  StoredAuthorization? authorization,
  FakeGuardApi? api,
  FakeSigner? signer,
  bool isDebug = false,
  DateTime Function()? clock,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.binding.setSurfaceSize(const Size(500, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final session = FakeWalletSession();
  final controller = AppController(settings: settings, authorization: authorization, session: session, store: SettingsStore());
  final fakeApi = api ?? FakeGuardApi();
  final fakeSigner = signer ?? FakeSigner((tx) async => Uint8List.fromList([...tx, 1]));
  final services = AppServices(
    controller: controller,
    repo: GuardRepository(fakeApi),
    signer: fakeSigner,
    isDebug: isDebug,
    sleep: (_) async {},
    clock: clock,
  );
  await tester.pumpWidget(SeekerWalletGuardApp(services: services));
  await tester.pumpAndSettle();
  return Harness(session, controller, fakeApi, fakeSigner);
}
