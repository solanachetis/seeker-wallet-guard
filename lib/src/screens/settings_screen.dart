import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../settings.dart';
import '../strings.dart';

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
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(s(S.settings))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s(S.network), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<SolanaNetwork>(
                  segments: [
                    for (final n in SolanaNetwork.values) ButtonSegment(value: n, label: Text(n.label)),
                  ],
                  selected: {settings.network},
                  onSelectionChanged: (v) async {
                    await controller.changeNetwork(v.first);
                    if (mounted) setState(() => _rpc.text = controller.settings.customRpc ?? '');
                  },
                ),
                const SizedBox(height: 4),
                Text(s(S.networkChangeNote), style: theme.textTheme.bodySmall),
                const SizedBox(height: 24),
                Text(s(S.language), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'fr', label: Text('Français')),
                    ButtonSegment(value: 'en', label: Text('English')),
                  ],
                  selected: {settings.lang},
                  onSelectionChanged: (v) => controller.changeLang(v.first),
                ),
                const SizedBox(height: 24),
                Text(s(S.rpcServer), style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(settings.rpcUrl, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('rpcField'),
                  controller: _rpc,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(hintText: s(S.rpcHint), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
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
                    child: Text(_rpcMessage!, style: TextStyle(color: _rpcError ? theme.colorScheme.error : null)),
                  ),
                const SizedBox(height: 4),
                Text(s(S.rpcPublicNote), style: theme.textTheme.bodySmall),
                const SizedBox(height: 24),
                Text(s(S.about), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(s(S.aboutText)),
                const SizedBox(height: 8),
                Text(s(S.limitsNote)),
              ],
            ),
          ),
        );
      },
    );
  }
}
