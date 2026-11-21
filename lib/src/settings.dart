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
  const AppSettings({this.network = SolanaNetwork.mainnet, this.customRpcs = const {}, this.lang = 'fr'});

  final SolanaNetwork network;

  /// The user's own RPC server for each network; a network without one uses its public server.
  /// One per network, so a devnet server never answers for mainnet (and the other way round).
  final Map<SolanaNetwork, String> customRpcs;

  /// "fr" or "en".
  final String lang;

  /// The user's RPC server for the current network, or null.
  String? get customRpc => customRpcs[network];

  String get rpcUrl => customRpc ?? network.defaultRpc;

  AppSettings copyWith({SolanaNetwork? network, String? lang}) =>
      AppSettings(network: network ?? this.network, customRpcs: customRpcs, lang: lang ?? this.lang);

  /// Sets (or clears, with null) the custom server of the current network only.
  AppSettings withCustomRpc(String? url) {
    final rpcs = Map<SolanaNetwork, String>.of(customRpcs);
    if (url == null) {
      rpcs.remove(network);
    } else {
      rpcs[network] = url;
    }
    return AppSettings(network: network, customRpcs: Map.unmodifiable(rpcs), lang: lang);
  }
}

/// Settings kept on the phone (shared preferences). Nothing private is stored here.
class SettingsStore {
  static const _network = 'network';
  static const _lang = 'lang';
  static String _customRpc(SolanaNetwork n) => 'customRpc.${n.name}';

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final network = SolanaNetwork.values.where((n) => n.name == prefs.getString(_network)).firstOrNull ?? SolanaNetwork.mainnet;
    final lang = prefs.getString(_lang);
    final rpcs = <SolanaNetwork, String>{
      for (final n in SolanaNetwork.values)
        if (prefs.getString(_customRpc(n)) case final url? when isValidRpcUrl(url)) n: url.trim(),
    };
    return AppSettings(network: network, customRpcs: Map.unmodifiable(rpcs), lang: lang == 'en' ? 'en' : 'fr');
  }

  Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_network, s.network.name);
    await prefs.setString(_lang, s.lang);
    for (final n in SolanaNetwork.values) {
      final url = s.customRpcs[n];
      if (url == null) {
        await prefs.remove(_customRpc(n));
      } else {
        await prefs.setString(_customRpc(n), url.trim());
      }
    }
  }
}
