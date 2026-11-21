import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import 'src/app.dart';
import 'src/app_controller.dart';
import 'src/guard_repository.dart';
import 'src/settings.dart';
import 'src/wallet_session.dart';
import 'src/wallet_signer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SettingsStore();
  final settings = await store.load();
  const session = SeekerConnectSession();
  await session.configure(settings.network);

  // A previous connection, without opening the wallet; dropped if it was for another network.
  StoredAuthorization? authorization;
  try {
    authorization = await session.restore();
    if (authorization != null && authorization.chain != settings.network.chain) {
      await session.disconnect();
      authorization = null;
    }
  } catch (_) {
    authorization = null;
  }

  runApp(SeekerWalletGuardApp(
    services: AppServices(
      controller: AppController(settings: settings, authorization: authorization, session: session, store: store),
      repo: GuardRepository(),
      signer: const SeekerConnectSigner(),
      isDebug: kDebugMode,
    ),
  ));
}
