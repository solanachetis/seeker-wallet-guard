import 'package:material_ui/material_ui.dart';

import '../amounts.dart';
import '../app.dart';
import '../bridge/guard_api.g.dart';
import '../guard_repository.dart';
import '../level_style.dart';
import '../revoke_flow.dart';
import '../strings.dart';

/// One spending permission: what it allows, and the "Revoke" button.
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
    final s = widget.services.controller.strings;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s(S.revokeConfirmTitle)),
        content: Text(s(S.revokeConfirmBody)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(s(S.cancel))),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(s(S.confirm))),
        ],
      ),
    );
    if (go != true || !mounted) return;
    final controller = widget.services.controller;
    final owner = controller.owner;
    if (owner == null) return;
    setState(() => _working = true);
    final outcome = await widget.services.revokeFlow().run(
          owner: owner,
          tokenAccount: widget.approval.tokenAccount,
          tokenProgram: widget.approval.tokenProgram,
          rpcUrl: controller.settings.rpcUrl,
        );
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

  String _outcomeText(RevokeOutcome outcome, AppStrings s) => switch (outcome) {
        RevokeConfirmed() => s(S.revoked),
        RevokeNotSigned() => s(S.notSigned),
        RevokePending(:final signature) => '${s(S.pending)}\n${s(S.signature, {'signature': signature})}',
        RevokeFailed(:final reason, :final code) =>
          s(S.failed, {'reason': code == null ? reason : guardErrorText(GuardException(code), s)}),
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    final s = controller.strings;
    final a = widget.approval;
    final style = levelStyle(a.level);
    final amount = formatAmount(a.amount, a.decimals, unlimited: a.unlimited, lang: controller.settings.lang);
    final theme = Theme.of(context);
    // After a send that is not confirmed yet, no second attempt from here: it may still land.
    final canRevoke = !_working && _outcome is! RevokePending;
    return Scaffold(
      appBar: AppBar(title: Text(s(S.token, {'mint': shortAddress(a.mint)}))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s(style.label), style: theme.textTheme.titleLarge?.copyWith(color: style.color)),
            const SizedBox(height: 12),
            Text(a.unlimited ? s(S.detailUnlimitedSentence) : s(S.detailSentence, {'amount': amount}),
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(a.message),
            const SizedBox(height: 12),
            Text(s(S.delegate, {'delegate': a.delegate})),
            const SizedBox(height: 12),
            Text(s(S.notScam), style: theme.textTheme.bodySmall),
            const SizedBox(height: 24),
            if (canRevoke) FilledButton(onPressed: _revoke, child: Text(s(S.revoke))),
            if (_working) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(s(S.working)),
            ],
            if (_outcome != null) ...[
              const SizedBox(height: 16),
              SelectableText(_outcomeText(_outcome!, s)),
            ],
          ],
        ),
      ),
    );
  }
}
