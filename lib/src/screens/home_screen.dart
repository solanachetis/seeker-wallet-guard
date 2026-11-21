import 'package:material_ui/material_ui.dart';
import 'package:seeker_connect_flutter/seeker_connect_flutter.dart';

import '../app.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'approvals_screen.dart';
import 'check_screen.dart';
import 'settings_screen.dart';

/// The app's frame: three tabs (permissions, check, settings) under one navigation bar.
/// Each tab keeps its state while another one is shown.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.strings;
        final owner = controller.owner;
        final tabs = [
          owner == null
              ? ConnectView(services: widget.services)
              : ApprovalsScreen(key: ValueKey('$owner|${controller.settings.rpcUrl}'), services: widget.services),
          CheckScreen(services: widget.services),
          SettingsScreen(services: widget.services),
        ];
        return Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              for (var i = 0; i < tabs.length; i++)
                Offstage(offstage: i != _tab, child: TickerMode(enabled: i == _tab, child: tabs[i])),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.shield_outlined),
                selectedIcon: const Icon(Icons.shield),
                label: s(S.navApprovals),
              ),
              NavigationDestination(
                icon: const Icon(Icons.manage_search_outlined),
                selectedIcon: const Icon(Icons.manage_search),
                label: s(S.navCheck),
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings),
                label: s(S.settings),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// No wallet yet: what the app does, which network it reads, and the Seeker Connect button.
class ConnectView extends StatefulWidget {
  const ConnectView({super.key, required this.services});

  final AppServices services;

  @override
  State<ConnectView> createState() => _ConnectViewState();
}

class _ConnectViewState extends State<ConnectView> {
  String? _error;
  bool _connecting = false;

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

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    final s = controller.strings;
    final c = GuardColors.of(context);
    final network = controller.settings.network.label;
    return Scaffold(
      appBar: AppBar(title: BarTitle(title: s(S.appTitle), subtitle: s(S.networkIs, {'network': network}))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SlateLead(
            child: Sheet(
              raised: true,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s(S.connectLead),
                    style: TextStyle(fontSize: 19, height: 1.35, fontWeight: FontWeight.w500, color: c.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(s(S.notConnected), style: TextStyle(fontSize: 14, color: c.inkMuted)),
                  const SizedBox(height: 20),
                  Center(
                    child: SeekerConnectButton(onPressed: _connecting ? null : _connect, enabled: !_connecting),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: c.error)),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.swap_horiz, size: 20, color: c.inkMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s(S.networkReminder, {'network': network}),
                    style: TextStyle(fontSize: 14, height: 1.4, color: c.ink),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(s(S.unofficial), style: TextStyle(fontSize: 13, height: 1.4, color: c.inkMuted)),
          ),
        ],
      ),
    );
  }
}
