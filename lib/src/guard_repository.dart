import 'package:flutter/services.dart';

import 'bridge/guard_api.g.dart';

/// Why a call to the Kotlin guard failed.
enum GuardErrorCode { rpcFailed, rpcRateLimited, invalidTransaction, unsupported, internal }

GuardErrorCode guardErrorCodeFrom(String code) =>
    GuardErrorCode.values.where((c) => c.name == code).firstOrNull ?? GuardErrorCode.internal;

class GuardException implements Exception {
  const GuardException(this.code, [this.message]);

  final GuardErrorCode code;
  final String? message;

  @override
  String toString() => 'GuardException(${code.name}): $message';
}

/// The Kotlin guard (codama-kotlin core) as Dart calls; bridge errors become [GuardException].
class GuardRepository {
  GuardRepository([GuardHostApi? api]) : _api = api ?? GuardHostApi();

  final GuardHostApi _api;

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (e) {
      throw GuardException(guardErrorCodeFrom(e.code), e.message);
    }
  }

  Future<List<ApprovalMsg>> scanApprovals(String owner, String rpcUrl, String lang) =>
      _guard(() => _api.scanApprovals(owner, rpcUrl, lang));

  Future<Uint8List> buildRevoke(String owner, String tokenAccount, String tokenProgram, String rpcUrl) =>
      _guard(() => _api.buildRevoke(owner, tokenAccount, tokenProgram, rpcUrl));

  Future<String> sendSigned(Uint8List signedTx, String rpcUrl) => _guard(() => _api.sendSigned(signedTx, rpcUrl));

  Future<String?> signatureStatus(String signature, String rpcUrl) =>
      _guard(() => _api.signatureStatus(signature, rpcUrl));

  Future<CheckResultMsg> checkTransaction(Uint8List tx, String wallet, String lang) =>
      _guard(() => _api.checkTransaction(tx, wallet, lang));

  Future<Uint8List> sampleScamTransaction(String wallet) => _guard(() => _api.sampleScamTransaction(wallet));

  Future<Uint8List> createTestApproval(String owner, String rpcUrl) =>
      _guard(() => _api.createTestApproval(owner, rpcUrl));

  Future<String?> takeSharedText() => _guard(() => _api.takeSharedText());
}
