import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'settings.dart';

/// The connection to the wallet: configure for a network, restore, connect, disconnect.
abstract class WalletSession {
  Future<void> configure(SolanaNetwork network);
  Future<StoredAuthorization?> restore();
  Future<StoredAuthorization> connect();
  Future<void> disconnect();
}

/// Through Seeker Connect: on a Seeker, the Seeker Wallet opens directly.
class SeekerConnectSession implements WalletSession {
  const SeekerConnectSession();

  /// What the wallet shows the user. The address is the app's public source code.
  static const identity = DappIdentity(
    name: 'Seeker Wallet Guard (unofficial)',
    uri: 'https://github.com/solanachetis/seeker-wallet-guard',
    icon: 'favicon.ico',
  );

  @override
  Future<void> configure(SolanaNetwork network) =>
      SeekerConnect.configure(SeekerConnectConfig(identity: identity, chain: network.chain));

  @override
  Future<StoredAuthorization?> restore() => SeekerConnect.restore();

  @override
  Future<StoredAuthorization> connect() => SeekerConnect.connect();

  @override
  Future<void> disconnect() => SeekerConnect.disconnect();
}
