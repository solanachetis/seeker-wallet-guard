import 'package:material_ui/material_ui.dart';

import '../amounts.dart';
import '../app.dart';
import '../settings.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _rpc =
      TextEditingController(text: widget.services.controller.settings.customRpc ?? '');
  String? _rpcMessage;
  bool _rpcError = false;

  @override
  void dispose() {
    _rpc.dispose();
    super.dispose();
  }

  Future<void> _saveRpc(String? url) async {
    final controller = widget.services.controller;
    final ok = await controller.setCustomRpc(url);
    if (!mounted) return;
    setState(() {
      _rpcError = !ok;
      _rpcMessage = controller.strings(ok ? S.rpcSaved : S.rpcInvalid);
      if (ok && url == null) _rpc.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.strings;
        final settings = controller.settings;
        final c = GuardColors.of(context);
        final owner = controller.owner;
        final note = TextStyle(fontSize: 13, height: 1.4, color: c.inkMuted);
        final body = TextStyle(fontSize: 14.5, height: 1.4, color: c.ink);
        Widget block(List<Widget> children) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Sheet(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
              ),
            );
        return Scaffold(
          appBar: AppBar(title: BarTitle(title: s(S.settings))),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              SectionTitle(s(S.wallet)),
              block([
                if (owner == null)
                  Text(s(S.notConnected), style: body)
                else ...[
                  Text(
                    shortAddress(owner),
                    style: amountStyle(context, size: 22),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: controller.disconnect, child: Text(s(S.disconnect))),
                ],
              ]),
              SectionTitle(s(S.network)),
              block([
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<SolanaNetwork>(
                    showSelectedIcon: false,
                    segments: [
                      for (final n in SolanaNetwork.values) ButtonSegment(value: n, label: Text(n.label)),
                    ],
                    selected: {settings.network},
                    onSelectionChanged: (v) async {
                      await controller.changeNetwork(v.first);
                      if (mounted) setState(() => _rpc.text = controller.settings.customRpc ?? '');
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Text(s(S.networkChangeNote), style: note),
              ]),
              SectionTitle(s(S.language)),
              block([
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'fr', label: Text('Français')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {settings.lang},
                    onSelectionChanged: (v) => controller.changeLang(v.first),
                  ),
                ),
              ]),
              SectionTitle(s(S.rpcServer)),
              block([
                Text(settings.rpcUrl, style: note),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('rpcField'),
                  controller: _rpc,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(hintText: s(S.rpcHint)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(onPressed: () => _saveRpc(_rpc.text), child: Text(s(S.rpcSave))),
                    const SizedBox(width: 8),
                    TextButton(onPressed: () => _saveRpc(null), child: Text(s(S.rpcDefault))),
                  ],
                ),
                if (_rpcMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_rpcMessage!, style: body.copyWith(color: _rpcError ? c.error : null)),
                  ),
                const SizedBox(height: 8),
                Text(s(S.rpcPublicNote), style: note),
              ]),
              SectionTitle(s(S.about)),
              block([
                Text(s(S.aboutText), style: body),
                const SizedBox(height: 10),
                Text(s(S.limitsNote), style: body),
              ]),
            ],
          ),
        );
      },
    );
  }
}
