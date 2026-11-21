import 'package:flutter/services.dart';

import 'package:seeker_wallet_guard/src/bridge/guard_api.g.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';
import 'package:seeker_wallet_guard/src/settings.dart';
import 'package:seeker_wallet_guard/src/wallet_session.dart';
import 'package:seeker_wallet_guard/src/wallet_signer.dart';

/// The Kotlin bridge, replaced by closures. Unset calls throw.
class FakeGuardApi implements GuardHostApi {
  Future<List<ApprovalMsg>> Function(String owner, String rpcUrl, String lang)? onScan;
  Future<Uint8List> Function(String owner, String tokenAccount, String tokenProgram, String rpcUrl)? onBuildRevoke;
  Future<String> Function(Uint8List signed, String rpcUrl)? onSend;
  Future<String?> Function(String signature, String rpcUrl)? onStatus;
  Future<CheckResultMsg> Function(Uint8List tx, String wallet, String lang)? onCheck;
  Future<Uint8List> Function(String wallet)? onSample;
  Future<Uint8List> Function(String owner, String rpcUrl)? onTestApproval;
  String? sharedText;

  final calls = <String>[];

  T _need<T>(T? f, String name) {
    calls.add(name);
    if (f == null) throw StateError('$name not faked');
    return f;
  }

  @override
  Future<List<ApprovalMsg>> scanApprovals(String owner, String rpcUrl, String lang) =>
      _need(onScan, 'scanApprovals')(owner, rpcUrl, lang);

  @override
  Future<Uint8List> buildRevoke(String owner, String tokenAccount, String tokenProgram, String rpcUrl) =>
      _need(onBuildRevoke, 'buildRevoke')(owner, tokenAccount, tokenProgram, rpcUrl);

  @override
  Future<String> sendSigned(Uint8List signedTx, String rpcUrl) => _need(onSend, 'sendSigned')(signedTx, rpcUrl);

  @override
  Future<String?> signatureStatus(String signature, String rpcUrl) => _need(onStatus, 'signatureStatus')(signature, rpcUrl);

  @override
  Future<CheckResultMsg> checkTransaction(Uint8List tx, String wallet, String lang) =>
      _need(onCheck, 'checkTransaction')(tx, wallet, lang);

  @override
  Future<Uint8List> sampleScamTransaction(String wallet) => _need(onSample, 'sampleScamTransaction')(wallet);

  @override
  Future<Uint8List> createTestApproval(String owner, String rpcUrl) =>
      _need(onTestApproval, 'createTestApproval')(owner, rpcUrl);

  @override
  Future<String?> takeSharedText() async {
    calls.add('takeSharedText');
    final t = sharedText;
    sharedText = null;
    return t;
  }

  int count(String name) => calls.where((c) => c == name).length;

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix => '';

  @override
  // ignore: non_constant_identifier_names
  BinaryMessenger? get pigeonVar_binaryMessenger => null;
}

/// The wallet, replaced by a closure.
class FakeSigner implements WalletSigner {
  FakeSigner(this.onSign);

  Future<Uint8List> Function(Uint8List tx) onSign;
  int calls = 0;

  @override
  Future<Uint8List> signOne(Uint8List tx) {
    calls++;
    return onSign(tx);
  }
}

ApprovalMsg approval({
  String account = 'Acct1111',
  String amount = '2500000',
  int? decimals = 6,
  bool unlimited = false,
  String level = 'WARNING',
  String message = 'Lets 7Bc…x9 spend up to 2.5 from Acct…1111 without asking you again.',
}) =>
    ApprovalMsg(
      tokenAccount: account,
      mint: 'MintAAAAzzzz',
      tokenProgram: 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA',
      delegate: 'Dele1234abcd',
      amount: amount,
      decimals: decimals,
      unlimited: unlimited,
      level: level,
      message: message,
    );

/// The wallet connection, recorded instead of opening the Seeker Wallet.
class FakeWalletSession implements WalletSession {
  FakeWalletSession({this.restored});

  StoredAuthorization? restored;
  StoredAuthorization? next;
  final log = <String>[];

  @override
  Future<void> configure(SolanaNetwork network) async => log.add('configure:${network.name}');

  @override
  Future<StoredAuthorization?> restore() async {
    log.add('restore');
    return restored;
  }

  @override
  Future<StoredAuthorization> connect() async {
    log.add('connect');
    final a = next;
    if (a == null) throw const SeekerConnectException(SeekerConnectErrorCode.authorizationDeclined, 'no');
    return a;
  }

  @override
  Future<void> disconnect() async => log.add('disconnect');
}

StoredAuthorization authorizationFor(String address, {String chain = 'solana:mainnet'}) => StoredAuthorization(
      accounts: [SeekerAccount(address: address, publicKey: Uint8List(32))],
      walletUriBase: null,
      chain: chain,
      capabilities: const SeekerWalletCapabilities(),
    );

const testOwner = 'Owner111111111111111111111111111111111111111';
