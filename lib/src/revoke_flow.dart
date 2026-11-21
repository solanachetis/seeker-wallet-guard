import 'dart:typed_data';

import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'guard_repository.dart';
import 'wallet_signer.dart';

/// How a signed-and-sent transaction ended.
sealed class RevokeOutcome {
  const RevokeOutcome();
}

/// The network confirmed it.
class RevokeConfirmed extends RevokeOutcome {
  const RevokeConfirmed(this.signature);
  final String signature;
}

/// The wallet did not sign (closed with the ×, declined, cancelled): nothing was sent.
class RevokeNotSigned extends RevokeOutcome {
  const RevokeNotSigned();
}

/// It failed. [code] when the bridge said why; [reason] for people.
class RevokeFailed extends RevokeOutcome {
  const RevokeFailed(this.reason, {this.code});
  final String reason;
  final GuardErrorCode? code;
}

/// Sent but not confirmed in time. Check before trying again: it may still land.
class RevokePending extends RevokeOutcome {
  const RevokePending(this.signature);
  final String signature;
}

/// Build → sign in the wallet → send once → wait for confirmation. Never resends.
class RevokeFlow {
  RevokeFlow(
    this._repo,
    this._signer, {
    this.poll = const Duration(seconds: 1),
    this.maxPolls = 30,
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep ?? Future<void>.delayed;

  final GuardRepository _repo;
  final WalletSigner _signer;
  final Duration poll;
  final int maxPolls;
  final Future<void> Function(Duration) _sleep;

  static const _notSigned = {
    SeekerConnectErrorCode.sessionClosed,
    SeekerConnectErrorCode.requestDeclined,
    SeekerConnectErrorCode.cancelled,
  };

  Future<RevokeOutcome> run({
    required String owner,
    required String tokenAccount,
    required String tokenProgram,
    required String rpcUrl,
  }) async {
    final Uint8List unsigned;
    try {
      unsigned = await _repo.buildRevoke(owner, tokenAccount, tokenProgram, rpcUrl);
    } on GuardException catch (e) {
      return RevokeFailed(e.message ?? e.code.name, code: e.code);
    }
    return signSendAndWait(unsigned, rpcUrl);
  }

  /// Signs [unsigned] in the wallet, sends it once, and waits for the network.
  Future<RevokeOutcome> signSendAndWait(Uint8List unsigned, String rpcUrl) async {
    final Uint8List signed;
    try {
      signed = await _signer.signOne(unsigned);
    } on SeekerConnectException catch (e) {
      if (_notSigned.contains(e.code)) return const RevokeNotSigned();
      return RevokeFailed(e.message);
    }

    final String signature;
    try {
      signature = await _repo.sendSigned(signed, rpcUrl);
    } on GuardException catch (e) {
      return RevokeFailed(e.message ?? e.code.name, code: e.code);
    }

    for (var i = 0; i < maxPolls; i++) {
      String? status;
      try {
        status = await _repo.signatureStatus(signature, rpcUrl);
      } on GuardException {
        status = null; // a busy server is not an answer: keep waiting, never resend
      }
      if (status != null && status.startsWith('failed')) return RevokeFailed(status);
      if (status == 'confirmed' || status == 'finalized') return RevokeConfirmed(signature);
      if (i < maxPolls - 1) await _sleep(poll);
    }
    return RevokePending(signature);
  }
}
