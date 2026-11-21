import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../bridge/guard_api.g.dart';
import '../level_style.dart';
import '../paste.dart';
import '../strings.dart';

/// Paste (or share) a transaction a site asks you to sign, and see what it would do, before signing it.
class CheckScreen extends StatefulWidget {
  const CheckScreen({super.key, required this.services, this.initialText});

  final AppServices services;

  /// A transaction shared to the app, checked as soon as the screen opens.
  final String? initialText;

  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> with WidgetsBindingObserver {
  final _tx = TextEditingController();
  final _address = TextEditingController();
  CheckResultMsg? _result;
  String? _message;
  bool _example = false;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initial = widget.initialText;
    if (initial != null) {
      _tx.text = initial;
      _check();
    } else {
      _takeShared();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tx.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _takeShared();
  }

  Future<void> _takeShared() async {
    String? shared;
    try {
      shared = await widget.services.repo.takeSharedText();
    } catch (_) {
      shared = null;
    }
    if (shared == null || !mounted) return;
    _tx.text = shared;
    await _check();
  }

  /// The wallet to protect: the connected one, or the typed address.
  String? get _wallet {
    final owner = widget.services.controller.owner;
    if (owner != null) return owner;
    final typed = _address.text.trim();
    return looksLikeAddress(typed) ? typed : null;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) setState(() => _tx.text = data!.text!);
  }

  Future<void> _check() => _run(example: false, bytes: () async => decodePastedTransaction(_tx.text));

  Future<void> _showExample() =>
      _run(example: true, bytes: () async => widget.services.repo.sampleScamTransaction(_wallet!));

  Future<void> _run({required bool example, required Future<Uint8List?> Function() bytes}) async {
    final s = widget.services.controller.strings;
    final wallet = _wallet;
    setState(() {
      _result = null;
      _example = false;
      _message = null;
    });
    if (wallet == null) {
      setState(() => _message = s(S.needAddress));
      return;
    }
    setState(() => _working = true);
    try {
      final tx = await bytes();
      if (tx == null) {
        _message = s(S.notATransaction);
        return;
      }
      final result = await widget.services.repo.checkTransaction(tx, wallet, widget.services.controller.settings.lang);
      _result = result;
      _example = example;
    } catch (e) {
      _message = guardErrorText(e, s);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    final s = controller.strings;
    final theme = Theme.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: Text(s(S.checkTransaction))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s(S.limitsNote), style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            if (controller.owner == null) ...[
              TextField(
                key: const Key('addressField'),
                controller: _address,
                autocorrect: false,
                decoration: InputDecoration(labelText: s(S.walletAddressHint), border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const Key('txField'),
              controller: _tx,
              minLines: 3,
              maxLines: 6,
              autocorrect: false,
              decoration: InputDecoration(hintText: s(S.pasteHint), border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(onPressed: _working ? null : _paste, child: Text(s(S.paste))),
                FilledButton(onPressed: _working ? null : _check, child: Text(s(S.analyse))),
                TextButton(onPressed: _working ? null : _showExample, child: Text(s(S.showExample))),
              ],
            ),
            if (_working) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            if (result != null) ...[
              const SizedBox(height: 16),
              if (_example)
                Text(s(S.exampleBanner), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              _Verdict(level: result.verdict, s: s),
              const SizedBox(height: 8),
              for (final alert in [
                ...result.alerts.where((a) => a.instruction < 0),
                ...result.alerts.where((a) => a.instruction >= 0),
              ])
                _AlertRow(alert: alert, s: s),
            ],
          ],
        ),
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.level, required this.s});

  final String? level;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final style = levelStyle(level);
    return DecoratedBox(
      decoration: BoxDecoration(color: style.color, borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          s(verdictText(level)),
          style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert, required this.s});

  final AlertMsg alert;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final style = levelStyle(alert.level);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                alert.instruction < 0 ? s(S.wholeTransaction) : s(S.instruction, {'n': '${alert.instruction + 1}'}),
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(width: 8),
              Text(s(style.label), style: TextStyle(color: style.color, fontWeight: FontWeight.w600)),
            ],
          ),
          Text(alert.message),
        ],
      ),
    );
  }
}
