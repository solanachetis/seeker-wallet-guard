import 'dart:typed_data';

import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

/// Has the wallet sign one transaction. The user approves it in the wallet.
abstract class WalletSigner {
  Future<Uint8List> signOne(Uint8List tx);
}

/// Signs through the Seeker Wallet (Seeker Connect). Never sends: the app submits the signed bytes itself.
class SeekerConnectSigner implements WalletSigner {
  const SeekerConnectSigner();

  @override
  Future<Uint8List> signOne(Uint8List tx) async => (await SeekerConnect.signTransactions([tx])).first;
}
