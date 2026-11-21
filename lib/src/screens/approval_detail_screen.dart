import 'package:material_ui/material_ui.dart';

import '../amounts.dart';
import '../app.dart';
import '../bridge/guard_api.g.dart';
import '../level_style.dart';
import '../revoke_flow.dart';
import '../risk.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Asks before opening the wallet: what will happen and what it costs.
Future<bool> confirmRevoke(BuildContext context, AppStrings s) async {
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(s(S.revokeConfirmTitle)),
      content: Text(s(S.revokeConfirmBody)),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s(S.cancel))),
        FilledButton(
          style: revokeStyle(context, primary: true),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(s(S.confirm)),
        ),
      ],
    ),
  );
  return go == true;
}

/// Builds the revocation, has the wallet sign it, sends it once and waits for the network. Never throws.
Future<RevokeOutcome> runRevoke(AppServices services, ApprovalMsg approval) {
  final controller = services.controller;
  final owner = controller.owner;
  if (owner == null) return Future.value(RevokeFailed(controller.strings(S.notConnected)));
  return safeOutcome(
    () => services.revokeFlow().run(
      owner: owner,
      tokenAccount: approval.tokenAccount,
      tokenProgram: approval.tokenProgram,
      rpcUrl: controller.settings.rpcUrl,
    ),
    controller.strings,
  );
}

/// One spending permission: its level, what it allows, who can spend, and the "Revoke" button.
/// Pops `true` once the network confirmed the revocation.
class ApprovalDetailScreen extends StatefulWidget {
  const ApprovalDetailScreen({super.key, required this.services, required this.approval});

  final AppServices services;
  final ApprovalMsg approval;

  @override
  State<ApprovalDetailScreen> createState() => _ApprovalDetailScreenState();
}

class _ApprovalDetailScreenState extends State<ApprovalDetailScreen> {
  bool _working = false;
  RevokeOutcome? _outcome;

  Future<void> _revoke() async {
    if (!await confirmRevoke(context, widget.services.controller.strings) || !mounted) return;
    setState(() => _working = true);
    final outcome = await runRevoke(widget.services, widget.approval);
    if (!mounted) return;
    if (outcome is RevokeConfirmed) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _working = false;
      _outcome = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    final s = controller.strings;
    final c = GuardColors.of(context);
    final a = widget.approval;
    final amount = formatAmount(a.amount, a.decimals, unlimited: a.unlimited, lang: controller.settings.lang);
    // After a send that is not confirmed yet, no second attempt from here: it may still land.
    final canRevoke = !_working && _outcome is! RevokePending;
    final label = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.inkMuted);
    return Scaffold(
      appBar: AppBar(
        title: BarTitle(
          title: s(S.token, {'mint': shortAddress(a.mint)}),
          subtitle: controller.settings.network.label,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SlateLead(
            child: RiskCard(
              level: itemRisk(a.level),
              sentence: a.unlimited ? s(S.detailUnlimitedSentence) : s(S.detailSentence, {'amount': amount}),
              s: s,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Sheet(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s(S.amountLabel), style: label),
                  Text(amount.toUpperCase(), style: amountStyle(context, size: 30)),
                  Divider(height: 28, color: c.line),
                  Text(s(S.spenderLabel), style: label),
                  const SizedBox(height: 2),
                  SelectableText(
                    a.delegate,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(a.message, style: TextStyle(fontSize: 14, height: 1.4, color: c.ink)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(s(S.notScam), style: TextStyle(fontSize: 13, height: 1.4, color: c.inkMuted)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canRevoke)
                  FilledButton(
                    style: revokeStyle(context, primary: true).copyWith(
                      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
                    ),
                    onPressed: _revoke,
                    child: Text(s(S.revoke), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                if (_working) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(s(S.working), style: TextStyle(color: c.inkMuted)),
                ],
                if (_outcome != null) ...[
                  const SizedBox(height: 16),
                  SelectableText(outcomeText(_outcome!, s), style: TextStyle(fontSize: 14, height: 1.4, color: c.ink)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
