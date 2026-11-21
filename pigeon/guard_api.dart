import 'package:pigeon/pigeon.dart';

// Bridge between the Flutter UI and the Kotlin guard (codama-kotlin core).
// Regenerate with: dart run pigeon --input pigeon/guard_api.dart
//
// Security rule: no private key, seed phrase or wallet auth token ever appears in any type here.

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'seeker_wallet_guard',
    dartOut: 'lib/src/bridge/guard_api.g.dart',
    kotlinOut:
        'android/app/src/main/kotlin/io/github/solanachetis/seeker_wallet_guard/GuardApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'io.github.solanachetis.seeker_wallet_guard',
    ),
  ),
)
/// An open spending permission on one of the wallet's token accounts.
class ApprovalMsg {
  ApprovalMsg({
    required this.tokenAccount,
    required this.mint,
    required this.tokenProgram,
    required this.delegate,
    required this.amount,
    this.decimals,
    required this.unlimited,
    required this.level,
    required this.message,
  });

  String tokenAccount;
  String mint;
  String tokenProgram;
  String delegate;

  /// u64 in decimal: too large for a Dart int.
  String amount;
  int? decimals;
  bool unlimited;

  /// INFO, UNCHECKED, WARNING or DANGER.
  String level;
  String message;
}

class AlertMsg {
  AlertMsg({required this.level, required this.message, required this.instruction});

  String level;
  String message;

  /// 0-based instruction index; -1 for a note about the whole transaction.
  int instruction;
}

class CheckResultMsg {
  CheckResultMsg({
    required this.alerts,
    this.verdict,
    required this.feePayer,
    required this.version,
    required this.usesLookupTables,
  });

  List<AlertMsg> alerts;

  /// The most serious level, or null when there is nothing to say.
  String? verdict;
  String feePayer;

  /// "legacy" or "v0".
  String version;
  bool usesLookupTables;
}

@HostApi()
abstract class GuardHostApi {
  /// Open spending permissions of [owner], most serious first.
  @async
  List<ApprovalMsg> scanApprovals(String owner, String rpcUrl, String lang);

  /// Unsigned transaction removing the permission on [tokenAccount].
  @async
  Uint8List buildRevoke(String owner, String tokenAccount, String tokenProgram, String rpcUrl);

  /// Submits a signed transaction once. Returns its signature.
  @async
  String sendSigned(Uint8List signedTx, String rpcUrl);

  /// processed / confirmed / finalized / failed: … ; null while unknown.
  @async
  String? signatureStatus(String signature, String rpcUrl);

  @async
  CheckResultMsg checkTransaction(Uint8List tx, String wallet, String lang);

  /// A "claim your airdrop" drainer transaction aimed at [wallet], for showing only.
  @async
  Uint8List sampleScamTransaction(String wallet);

  /// Debug builds on devnet only: an unsigned transaction creating a test token and an unlimited permission.
  @async
  Uint8List createTestApproval(String owner, String rpcUrl);

  /// Text shared to the app from another app, once.
  String? takeSharedText();
}
