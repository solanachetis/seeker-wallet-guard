import 'package:flutter/foundation.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'settings.dart';
import 'strings.dart';
import 'wallet_session.dart';

/// The app's state: settings and the connected wallet.
class AppController extends ChangeNotifier {
  AppController({
    required this._settings,
    this._authorization,
    required this._session,
    required this._store,
  });

  final WalletSession _session;
  final SettingsStore _store;
  AppSettings _settings;
  StoredAuthorization? _authorization;

  AppSettings get settings => _settings;
  StoredAuthorization? get authorization => _authorization;

  /// The connected wallet's address, or null.
  String? get owner => _authorization?.accounts.firstOrNull?.address;

  AppStrings get strings => AppStrings.of(_settings.lang);

  /// Opens the wallet to authorize. Throws [SeekerConnectException] when it fails or is declined.
  Future<void> connect() async {
    _authorization = await _session.connect();
    notifyListeners();
  }

  /// Forgets the wallet here (the wallet keeps its own list of authorized apps).
  Future<void> disconnect() async {
    try {
      await _session.disconnect();
    } finally {
      _authorization = null;
      notifyListeners();
    }
  }

  /// The wallet authorizes one network at a time: switching disconnects, then configures the new chain.
  Future<void> changeNetwork(SolanaNetwork network) async {
    if (network == _settings.network) return;
    try {
      await _session.disconnect();
    } catch (_) {
      // forgotten locally below in any case
    }
    _authorization = null;
    await _session.configure(network);
    _settings = _settings.copyWith(network: network);
    await _store.save(_settings);
    notifyListeners();
  }

  Future<void> changeLang(String lang) async {
    _settings = _settings.copyWith(lang: lang == 'en' ? 'en' : 'fr');
    await _store.save(_settings);
    notifyListeners();
  }

  /// Saves the user's RPC server (null: back to the public one). False when [url] is not `https://…`.
  Future<bool> setCustomRpc(String? url) async {
    if (url != null && !isValidRpcUrl(url)) return false;
    _settings = _settings.withCustomRpc(url?.trim());
    await _store.save(_settings);
    notifyListeners();
    return true;
  }
}
