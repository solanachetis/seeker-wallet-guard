import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../bridge/guard_api.g.dart';
import '../level_style.dart';
import '../paste.dart';
import '../risk.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Paste (or share) a transaction a site asks you to sign, and see what it would do, before signing it.
class CheckScreen extends StatefulWidget {
  const CheckScreen({super.key, required this.services, this.initialText});

  final AppServices services;

  /// A transaction shared to the app, checked as soon as the screen opens.
  final String? initialText;

  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> {
  final _tx = TextEditingController();
  final _address = TextEditingController();
  final _scroll = ScrollController();
  final _resultKey = GlobalKey();
  CheckResultMsg? _result;
  String? _message;
  bool _example = false;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialText;
    if (initial != null) {
      _tx.text = initial;
      _check();
    }
  }

  @override
  void dispose() {
    _tx.dispose();
    _address.dispose();
    _scroll.dispose();
    super.dispose();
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
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _resultKey.currentContext;
        if (target != null && target.mounted) {
          Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
        }
      });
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
    final c = GuardColors.of(context);
    final result = _result;
    final alerts = result == null
        ? const <AlertMsg>[]
        : [...result.alerts.where((a) => a.instruction < 0), ...result.alerts.where((a) => a.instruction >= 0)];
    return Scaffold(
      appBar: AppBar(title: BarTitle(title: s(S.checkTransaction), subtitle: controller.settings.network.label)),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SlateLead(
            child: Sheet(
              raised: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s(S.limitsNote), style: TextStyle(fontSize: 14, height: 1.4, color: c.inkMuted)),
                  const SizedBox(height: 14),
                  if (controller.owner == null) ...[
                    TextField(
                      key: const Key('addressField'),
                      controller: _address,
                      autocorrect: false,
                      decoration: InputDecoration(labelText: s(S.walletAddressHint)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    key: const Key('txField'),
                    controller: _tx,
                    minLines: 3,
                    maxLines: 6,
                    autocorrect: false,
                    style: TextStyle(fontSize: 13.5, color: c.ink, fontFeatures: const [FontFeature.tabularFigures()]),
                    decoration: InputDecoration(hintText: s(S.pasteHint)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _working ? null : _paste,
                        icon: const Icon(Icons.content_paste, size: 18),
                        label: Text(s(S.paste)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(onPressed: _working ? null : _check, child: Text(s(S.analyse))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(onPressed: _working ? null : _showExample, child: Text(s(S.showExample))),
                  ),
                  if (_working) const LinearProgressIndicator(),
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_message!, style: TextStyle(fontSize: 14, height: 1.4, color: c.error)),
                    ),
                ],
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            if (_example)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  s(S.exampleBanner).toUpperCase(),
                  style: TextStyle(
                    fontFamily: condensed,
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                    letterSpacing: 0.4,
                    color: c.levelInk(5),
                  ),
                ),
              ),
            Padding(
              key: _resultKey,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: RiskCard(
                level: overallRisk(result.alerts.map((a) => a.level)),
                sentence: s(verdictText(result.verdict)),
                s: s,
              ),
            ),
            if (alerts.isNotEmpty) SectionTitle(s(S.whatItDoes)),
            for (final alert in alerts) _AlertRow(alert: alert, s: s),
          ],
        ],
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
    final c = GuardColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Sheet(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RiskSquare(level: itemRisk(alert.level), s: s),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.instruction < 0 ? s(S.wholeTransaction) : s(S.instruction, {'n': '${alert.instruction + 1}'}),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.inkMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(alert.message, style: TextStyle(fontSize: 14.5, height: 1.4, color: c.ink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
