import 'package:flutter_test/flutter_test.dart';
import 'package:seeker_wallet_guard/src/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('rpc url must be https', () {
    expect(isValidRpcUrl('http://x'), isFalse);
    expect(isValidRpcUrl('https://'), isFalse);
    expect(isValidRpcUrl('https://rpc.example'), isTrue);
    expect(isValidRpcUrl('  https://rpc.example/path?k=1  '), isTrue);
    expect(isValidRpcUrl('ftp://rpc.example'), isFalse);
    expect(isValidRpcUrl(''), isFalse);
  });

  test('networks', () {
    expect(SolanaNetwork.mainnet.chain, 'solana:mainnet');
    expect(SolanaNetwork.devnet.chain, 'solana:devnet');
    expect(SolanaNetwork.mainnet.defaultRpc, 'https://api.mainnet-beta.solana.com');
    expect(SolanaNetwork.devnet.defaultRpc, 'https://api.devnet.solana.com');
  });

  test('defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SettingsStore().load();
    expect(s.network, SolanaNetwork.mainnet);
    expect(s.rpcUrl, 'https://api.mainnet-beta.solana.com');
    expect(s.lang, 'fr');
    expect(s.customRpc, isNull);
  });

  test('saved settings come back', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore();
    await store.save(const AppSettings(network: SolanaNetwork.devnet, customRpcs: {SolanaNetwork.devnet: 'https://my.rpc'}, lang: 'en'));
    final s = await store.load();
    expect(s.network, SolanaNetwork.devnet);
    expect(s.rpcUrl, 'https://my.rpc');
    expect(s.lang, 'en');
  });

  test('custom rpc cleared falls back to the network default', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore();
    await store.save(const AppSettings(network: SolanaNetwork.devnet, customRpcs: {SolanaNetwork.devnet: 'https://my.rpc'}, lang: 'fr'));
    await store.save(const AppSettings(network: SolanaNetwork.devnet, lang: 'fr'));
    expect((await store.load()).rpcUrl, 'https://api.devnet.solana.com');
  });

  test('corrupted stored values fall back to defaults', () async {
    SharedPreferences.setMockInitialValues({'network': 'moon', 'customRpc.mainnet': 'http://bad', 'lang': 'xx'});
    final s = await SettingsStore().load();
    expect(s.network, SolanaNetwork.mainnet);
    expect(s.customRpc, isNull);
    expect(s.lang, 'fr');
  });

  test('a custom server only applies to its own network', () {
    const s = AppSettings(network: SolanaNetwork.mainnet);
    final withMain = s.withCustomRpc('https://main.rpc');
    expect(withMain.rpcUrl, 'https://main.rpc');
    expect(withMain.copyWith(network: SolanaNetwork.devnet).rpcUrl, 'https://api.devnet.solana.com');
    expect(withMain.copyWith(network: SolanaNetwork.devnet).copyWith(network: SolanaNetwork.mainnet).rpcUrl, 'https://main.rpc');
  });
}
