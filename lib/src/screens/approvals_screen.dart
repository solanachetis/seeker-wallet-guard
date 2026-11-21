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
import 'approval_detail_screen.dart';

/// The wallet's open spending permissions, most serious first, read from the network:
/// one level for the whole wallet, then one row per permission.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> with WidgetsBindingObserver {
  /// Coming back to the app after this long reads the network again: permissions may have changed meanwhile.
  static const _staleAfter = Duration(minutes: 1);

  List<ApprovalMsg>? _approvals;
  Object? _error;
  bool _loading = false;
  DateTime? _readAt;

  /// Token accounts with a revocation in flight, and those sent but not confirmed (no second send from the list).
  final _busy = <String>{};
  final _pending = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final readAt = _readAt;
    if (state != AppLifecycleState.resumed || _loading || readAt == null) return;
    if (widget.services.now().difference(readAt) >= _staleAfter) _scan();
  }

  Future<void> _scan() async {
    final controller = widget.services.controller;
    final owner = controller.owner;
    if (owner == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.services.repo.scanApprovals(owner, controller.settings.rpcUrl, controller.settings.lang);
      final sorted = [...list]..sort((a, b) => itemRisk(b.level).compareTo(itemRisk(a.level)));
      if (mounted) {
        setState(() {
          _approvals = sorted;
          _readAt = widget.services.now();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _tell(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _open(ApprovalMsg approval) async {
    final revoked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ApprovalDetailScreen(services: widget.services, approval: approval)),
    );
    if (revoked == true && mounted) {
      _tell(widget.services.controller.strings(S.revoked));
      await _scan();
    }
  }

  Future<void> _revoke(ApprovalMsg approval) async {
    final s = widget.services.controller.strings;
    if (!await confirmRevoke(context, s) || !mounted) return;
    setState(() => _busy.add(approval.tokenAccount));
    final outcome = await runRevoke(widget.services, approval);
    if (!mounted) return;
    setState(() {
      _busy.remove(approval.tokenAccount);
      if (outcome is RevokePending) _pending.add(approval.tokenAccount);
    });
    _tell(outcomeText(outcome, s));
    if (outcome is RevokeConfirmed) await _scan();
  }

  /// Debug + devnet: creates a test token with an unlimited permission, signed in the wallet.
  Future<void> _createTestApproval() async {
    final controller = widget.services.controller;
    final owner = controller.owner;
    if (owner == null) return;
    final s = controller.strings;
    final rpcUrl = controller.settings.rpcUrl;
    setState(() => _loading = true);
    final outcome = await safeOutcome(() async {
      final unsigned = await widget.services.repo.createTestApproval(owner, rpcUrl);
      return widget.services.revokeFlow().signSendAndWait(unsigned, rpcUrl);
    }, s);
    if (!mounted) return;
    setState(() => _loading = false);
    _tell(outcomeText(outcome, s, confirmed: S.testApprovalCreated));
    if (outcome is RevokeConfirmed) await _scan();
  }

  String _summary(int level, List<ApprovalMsg> approvals, AppStrings s) {
    if (approvals.isEmpty) return s(S.noApprovals);
    return s(switch (level) {
      >= 4 => S.summaryHigh,
      3 => S.summaryNotable,
      2 => S.summaryUncertain,
      _ => S.verdictNothing,
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.services.controller;
    final s = controller.strings;
    final c = GuardColors.of(context);
    final lang = controller.settings.lang;
    final approvals = _approvals;
    final owner = controller.owner ?? '';
    final readAt = _readAt;
    final subtitle = [
      s(S.walletIs, {'address': shortAddress(owner)}),
      controller.settings.network.label,
      if (readAt != null)
        s(S.readAt, {
          'time': '${readAt.hour.toString().padLeft(2, '0')}:${readAt.minute.toString().padLeft(2, '0')}',
        }),
    ].join(' · ');

    final List<Widget> children;
    if (_error != null) {
      children = [
        SlateLead(
          child: Sheet(
            raised: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(guardErrorText(_error!, s), style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
                const SizedBox(height: 14),
                FilledButton(onPressed: _scan, child: Text(s(S.retry))),
              ],
            ),
          ),
        ),
      ];
    } else if (approvals == null) {
      children = [
        const SlateLead(
          child: Sheet(raised: true, child: SizedBox(height: 160, child: Center(child: CircularProgressIndicator()))),
        ),
      ];
    } else {
      final level = overallRisk(approvals.map((a) => a.level));
      children = [
        SlateLead(child: RiskCard(level: level, sentence: _summary(level, approvals, s), s: s)),
        if (approvals.isNotEmpty)
          SectionTitle(approvals.length == 1 ? s(S.openOne) : s(S.openMany, {'n': '${approvals.length}'})),
        for (var i = 0; i < approvals.length; i++)
          _ApprovalRow(
            approval: approvals[i],
            primary: i == 0,
            busy: _busy.contains(approvals[i].tokenAccount),
            sent: _pending.contains(approvals[i].tokenAccount),
            s: s,
            lang: lang,
            onOpen: () => _open(approvals[i]),
            onRevoke: () => _revoke(approvals[i]),
          ),
        if (widget.services.showTestTools)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton(onPressed: _loading ? null : _createTestApproval, child: Text(s(S.createTestApproval))),
                const SizedBox(height: 4),
                Text(s(S.testApprovalNote), style: TextStyle(fontSize: 12, color: c.inkMuted)),
              ],
            ),
          ),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: BarTitle(title: s(S.myApprovals), subtitle: subtitle),
        actions: [
          IconButton(
            onPressed: _loading ? null : _scan,
            tooltip: s(S.refresh),
            icon: const Icon(Icons.refresh),
            color: c.onShell,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _scan,
        child: Stack(
          children: [
            ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: children,
            ),
            if (_loading && approvals != null) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _ApprovalRow extends StatelessWidget {
  const _ApprovalRow({
    required this.approval,
    required this.primary,
    required this.busy,
    required this.sent,
    required this.s,
    required this.lang,
    required this.onOpen,
    required this.onRevoke,
  });

  final ApprovalMsg approval;
  final bool primary;
  final bool busy;
  final bool sent;
  final AppStrings s;
  final String lang;
  final VoidCallback onOpen;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    final a = approval;
    final amount = formatAmount(a.amount, a.decimals, unlimited: a.unlimited, lang: lang);
    final Widget action;
    if (busy) {
      action = const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5));
    } else {
      final style = revokeStyle(context, primary: primary);
      final onPressed = sent ? null : onRevoke;
      final label = Text(s(S.revoke));
      action = primary
          ? FilledButton(style: style, onPressed: onPressed, child: label)
          : OutlinedButton(style: style, onPressed: onPressed, child: label);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: c.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: c.line)),
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                RiskSquare(level: itemRisk(a.level), s: s),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s(S.token, {'mint': shortAddress(a.mint)}),
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: c.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s(S.delegate, {'delegate': shortAddress(a.delegate)}),
                        style: TextStyle(fontSize: 13, color: c.inkMuted),
                      ),
                      const SizedBox(height: 4),
                      Text(amount.toUpperCase(), style: amountStyle(context)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                action,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
