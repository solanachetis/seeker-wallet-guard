import 'package:shared_preferences/shared_preferences.dart';

/// The network the app reads and the wallet must be on.
enum SolanaNetwork {
  mainnet('solana:mainnet', 'https://api.mainnet-beta.solana.com', 'Mainnet'),
  devnet('solana:devnet', 'https://api.devnet.solana.com', 'Devnet');

  const SolanaNetwork(this.chain, this.defaultRpc, this.label);

  /// Seeker Connect chain id.
  final String chain;

  /// Public Solana RPC server: no API key, rate limited.
  final String defaultRpc;
  final String label;
}

/// `https://` followed by a host.
bool isValidRpcUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

class AppSettings {
  const AppSettings({this.network = SolanaNetwork.mainnet, this.customRpc, this.lang = 'fr'});

  final SolanaNetwork network;

  /// The user's own RPC server, or null for the network's public one.
  final String? customRpc;

  /// "fr" or "en".
  final String lang;

  String get rpcUrl => customRpc ?? network.defaultRpc;

  AppSettings copyWith({SolanaNetwork? network, String? lang}) =>
      AppSettings(network: network ?? this.network, customRpc: customRpc, lang: lang ?? this.lang);

  AppSettings withCustomRpc(String? url) => AppSettings(network: network, customRpc: url, lang: lang);
}

/// Settings kept on the phone (shared preferences). Nothing private is stored here.
class SettingsStore {
  static const _network = 'network';
  static const _customRpc = 'customRpc';
  static const _lang = 'lang';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final network = SolanaNetwork.values.where((n) => n.name == prefs.getString(_network)).firstOrNull ?? SolanaNetwork.mainnet;
    final rpc = prefs.getString(_customRpc);
    final lang = prefs.getString(_lang);
    return AppSettings(
      network: network,
      customRpc: rpc != null && isValidRpcUrl(rpc) ? rpc.trim() : null,
      lang: lang == 'en' ? 'en' : 'fr',
    );
  }

  Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_network, s.network.name);
    await prefs.setString(_lang, s.lang);
    if (s.customRpc == null) {
      await prefs.remove(_customRpc);
    } else {
      await prefs.setString(_customRpc, s.customRpc!.trim());
    }
  }
}
