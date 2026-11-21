import 'package:material_ui/material_ui.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'app_controller.dart';
import 'guard_repository.dart';
import 'revoke_flow.dart';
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

class SeekerWalletGuardApp extends StatelessWidget {
  const SeekerWalletGuardApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final controller = services.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        title: 'Seeker Wallet Guard',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), brightness: Brightness.light),
        darkTheme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D6B), brightness: Brightness.dark),
        builder: (context, child) => SeekerConnectDialogs(
          strings: controller.settings.lang == 'fr' ? SeekerConnectStrings.fr : const SeekerConnectStrings(),
          child: child!,
        ),
        home: HomeScreen(services: services),
      ),
    );
  }
}
