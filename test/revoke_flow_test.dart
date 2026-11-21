import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/guard_repository.dart';
import 'package:seeker_wallet_guard/src/revoke_flow.dart';

import 'fakes.dart';

void main() {
  late FakeGuardApi api;
  late FakeSigner signer;
  late List<String?> statuses;

  Future<void> noSleep(Duration _) async {}

  RevokeFlow flow({int maxPolls = 30}) =>
      RevokeFlow(GuardRepository(api), signer, maxPolls: maxPolls, sleep: noSleep);

  Future<RevokeOutcome> run({int maxPolls = 30}) =>
      flow(maxPolls: maxPolls).run(owner: 'Me', tokenAccount: 'Acct', tokenProgram: 'Prog', rpcUrl: 'https://x');

  setUp(() {
    statuses = [];
    api = FakeGuardApi();
    api.onBuildRevoke = (_, _, _, _) async => Uint8List.fromList([1, 2]);
    api.onSend = (_, _) async => 'SIG';
    api.onStatus = (_, _) async => statuses.isEmpty ? null : statuses.removeAt(0);
    signer = FakeSigner((tx) async => Uint8List.fromList([...tx, 9]));
  });

  test('confirmed after polling', () async {
    statuses = [null, 'processed', 'confirmed'];
    final out = await run();
    expect(out, isA<RevokeConfirmed>().having((o) => o.signature, 'signature', 'SIG'));
    expect(api.count('sendSigned'), 1);
    expect(api.count('signatureStatus'), 3);
  });

  test('signed bytes are the ones sent', () async {
    Uint8List? sent;
    api.onSend = (b, _) async {
      sent = b;
      return 'SIG';
    };
    statuses = ['finalized'];
    await run();
    expect(sent, [1, 2, 9]);
  });

  test('session closed means not signed and nothing sent', () async {
    signer.onSign = (_) async => throw const SeekerConnectException(SeekerConnectErrorCode.sessionClosed, 'closed');
    expect(await run(), isA<RevokeNotSigned>());
    expect(api.count('sendSigned'), 0);
  });

  test('declined and cancelled are not signed too', () async {
    for (final code in [SeekerConnectErrorCode.requestDeclined, SeekerConnectErrorCode.cancelled]) {
      signer.onSign = (_) async => throw SeekerConnectException(code, 'x');
      expect(await run(), isA<RevokeNotSigned>());
    }
  });

  test('other wallet error is a failure', () async {
    signer.onSign = (_) async => throw const SeekerConnectException(SeekerConnectErrorCode.walletError, 'boom');
    expect(await run(), isA<RevokeFailed>());
    expect(api.count('sendSigned'), 0);
  });

  test('timeout is pending, never resent', () async {
    final out = await run(maxPolls: 3);
    expect(out, isA<RevokePending>().having((o) => o.signature, 'signature', 'SIG'));
    expect(api.count('sendSigned'), 1);
    expect(api.count('signatureStatus'), 3);
  });

  test('on-chain failure', () async {
    statuses = ['failed: {"InstructionError":[0,"Custom"]}'];
    expect(await run(), isA<RevokeFailed>());
  });

  test('send failure is a failure with the bridge code, nothing pending', () async {
    api.onSend = (_, _) async => throw PlatformException(code: 'rpcRateLimited');
    final out = await run();
    expect(out, isA<RevokeFailed>().having((o) => o.code, 'code', GuardErrorCode.rpcRateLimited));
  });

  test('status read errors keep polling then end pending', () async {
    api.onStatus = (_, _) async => throw PlatformException(code: 'rpcFailed');
    final out = await run(maxPolls: 2);
    expect(out, isA<RevokePending>());
    expect(api.count('sendSigned'), 1);
  });

  test('build failure is a failure and the wallet is not opened', () async {
    api.onBuildRevoke = (_, _, _, _) async => throw PlatformException(code: 'rpcFailed');
    expect(await run(), isA<RevokeFailed>());
    expect(signer.calls, 0);
  });

  test('signSendAndWait works on any unsigned transaction', () async {
    statuses = ['confirmed'];
    final out = await flow().signSendAndWait(Uint8List.fromList([5]), 'https://x');
    expect(out, isA<RevokeConfirmed>());
  });
}
