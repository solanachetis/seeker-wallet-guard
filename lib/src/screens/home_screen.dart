import 'package:material_ui/material_ui.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import '../amounts.dart';
import '../app.dart';
import '../strings.dart';
import 'approvals_screen.dart';
import 'check_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  String? _error;
  bool _connecting = false;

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

  /// "Share → Seeker Wallet Guard" from another app: open the check screen with it.
  /// Only while home is on top; an open check screen takes the text itself.
  Future<void> _openShared() async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    String? shared;
    try {
      shared = await widget.services.repo.takeSharedText();
    } catch (_) {
      shared = null;
    }
    if (shared == null || !mounted) return;
    _open(CheckScreen(services: widget.services, initialText: shared));
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      await widget.services.controller.connect();
    } on SeekerConnectException {
      // The Seeker Connect cards already tell the user what happened.
    } catch (e) {
      _error = widget.services.controller.strings(S.connectFailed, {'reason': '$e'});
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.strings;
        final network = controller.settings.network.label;
        final owner = controller.owner;
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(s(S.appTitle))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s(S.unofficial), style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                Text(s(S.networkIs, {'network': network}), style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(s(S.networkReminder, {'network': network})),
                const SizedBox(height: 24),
                if (owner == null) ...[
                  Text(s(S.notConnected)),
                  const SizedBox(height: 12),
                  Center(child: SeekerConnectButton(onPressed: _connecting ? null : _connect, enabled: !_connecting)),
                ] else ...[
                  Text(s(S.walletIs, {'address': shortAddress(owner)}), style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _open(ApprovalsScreen(services: widget.services)),
                    child: Text(s(S.myApprovals)),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _open(CheckScreen(services: widget.services)),
                  child: Text(s(S.checkTransaction)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _open(SettingsScreen(services: widget.services)),
                  child: Text(s(S.settings)),
                ),
                if (owner != null) ...[
                  const SizedBox(height: 12),
                  TextButton(onPressed: controller.disconnect, child: Text(s(S.disconnect))),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
