import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/guard_repository.dart';

import 'fakes.dart';

void main() {
  test('platform error mapped', () async {
    final api = FakeGuardApi()..onScan = (_, _, _) async => throw PlatformException(code: 'rpcRateLimited', message: 'slow');
    final e = await GuardRepository(api).scanApprovals('a', 'https://x', 'fr').then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<GuardException>().having((g) => g.code, 'code', GuardErrorCode.rpcRateLimited));
  });

  test('unknown code is internal', () async {
    final api = FakeGuardApi()..onSend = (_, _) async => throw PlatformException(code: 'zzz');
    final e = await GuardRepository(api).sendSigned(Uint8List(1), 'https://x').then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<GuardException>().having((g) => g.code, 'code', GuardErrorCode.internal));
  });

  test('every bridge code is known', () {
    for (final code in ['rpcFailed', 'rpcRateLimited', 'invalidTransaction', 'unsupported', 'internal']) {
      expect(guardErrorCodeFrom(code).name, code);
    }
  });

  test('success passes through', () async {
    final api = FakeGuardApi()..onScan = (_, _, _) async => [approval()];
    expect(await GuardRepository(api).scanApprovals('a', 'https://x', 'fr'), hasLength(1));
  });
}
