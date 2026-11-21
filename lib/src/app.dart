import 'package:material_ui/material_ui.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'app_controller.dart';
import 'guard_repository.dart';
import 'revoke_flow.dart';
import 'screens/check_screen.dart';
import 'screens/home_screen.dart';
import 'settings.dart';
import 'wallet_signer.dart';

/// What the screens need, in one place (real ones in main.dart, fakes in tests).
class AppServices {
  AppServices({
    required this.controller,
    required this.repo,
    required this.signer,
    required this.isDebug,
    this.sleep,
  });

  final AppController controller;
  final GuardRepository repo;
  final WalletSigner signer;
  final bool isDebug;

  /// Pause between status polls (null: real time).
  final Future<void> Function(Duration)? sleep;

  RevokeFlow revokeFlow() => RevokeFlow(repo, signer, sleep: sleep);

  /// Test helpers appear in debug builds on devnet only.
  bool get showTestTools => isDebug && controller.settings.network == SolanaNetwork.devnet;
}

class SeekerWalletGuardApp extends StatefulWidget {
  const SeekerWalletGuardApp({super.key, required this.services});

  final AppServices services;

  @override
  State<SeekerWalletGuardApp> createState() => _SeekerWalletGuardAppState();
}

class _SeekerWalletGuardAppState extends State<SeekerWalletGuardApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openShared());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _openShared();
  }

  /// "Share → Seeker Wallet Guard" from another app: open the check screen with the text, whatever screen is open.
  Future<void> _openShared() async {
    String? shared;
    try {
      shared = await widget.services.repo.takeSharedText();
    } catch (_) {
      shared = null;
    }
    final navigator = _navigator.currentState;
    if (shared == null || navigator == null || !mounted) return;
    navigator.push(MaterialPageRoute<void>(builder: (_) => CheckScreen(services: widget.services, initialText: shared)));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        title: 'Seeker Wallet Guard',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), brightness: Brightness.light),
        darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), brightness: Brightness.dark),
        builder: (context, child) => SeekerConnectDialogs(
          strings: controller.settings.lang == 'fr' ? SeekerConnectStrings.fr : const SeekerConnectStrings(),
          child: child!,
        ),
        home: HomeScreen(services: widget.services),
      ),
    );
  }
}
