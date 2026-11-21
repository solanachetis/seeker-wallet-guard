import 'package:material_ui/material_ui.dart';

import '../amounts.dart';
import '../app.dart';
import '../bridge/guard_api.g.dart';
import '../level_style.dart';
import '../revoke_flow.dart';
import '../strings.dart';
import 'approval_detail_screen.dart';

/// The wallet's open spending permissions, most serious first, read from the network.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  List<ApprovalMsg>? _approvals;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _scan();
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
      if (mounted) setState(() => _approvals = list);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(ApprovalMsg approval) async {
    final revoked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ApprovalDetailScreen(services: widget.services, approval: approval)),
    );
    if (revoked == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.services.controller.strings(S.revoked))));
      await _scan();
    }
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(outcomeText(outcome, s, confirmed: S.testApprovalCreated))),
    );
    if (outcome is RevokeConfirmed) await _scan();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.services.controller.strings;
    final lang = widget.services.controller.settings.lang;
    final approvals = _approvals;
    final testTools = widget.services.showTestTools
        ? Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton(onPressed: _loading ? null : _createTestApproval, child: Text(s(S.createTestApproval))),
                Text(s(S.testApprovalNote), style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          )
        : null;
    final Widget body;
    if (_error != null) {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(guardErrorText(_error!, s)),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: _scan, child: Text(s(S.retry)))),
        ],
      );
    } else if (approvals == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (approvals.isEmpty) {
      body = ListView(children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(s(S.noApprovals))),
        ?testTools,
      ]);
    } else {
      body = ListView(
        children: [
          ?testTools,
          for (final a in approvals)
            ListTile(
              title: Text(s(S.token, {'mint': shortAddress(a.mint)})),
              subtitle: Text(
                '${s(S.allowedAmount, {'amount': formatAmount(a.amount, a.decimals, unlimited: a.unlimited, lang: lang)})}\n'
                '${s(S.delegate, {'delegate': shortAddress(a.delegate)})}',
              ),
              isThreeLine: true,
              trailing: _LevelChip(level: a.level, s: s),
              onTap: () => _open(a),
            ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(s(S.myApprovals))),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _scan,
          child: Stack(children: [body, if (_loading && approvals != null) const LinearProgressIndicator()]),
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.level, required this.s});

  final String? level;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final style = levelStyle(level);
    return DecoratedBox(
      decoration: BoxDecoration(color: style.color, borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(s(style.label), style: const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w600)),
      ),
    );
  }
}
