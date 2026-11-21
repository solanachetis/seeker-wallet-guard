import 'package:material_ui/material_ui.dart';

import 'risk.dart';
import 'strings.dart';
import 'theme.dart';

/// App bar title with a second, quieter line (wallet, network, freshness).
class BarTitle extends StatelessWidget {
  const BarTitle({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (subtitle != null)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: c.onShellMuted),
          ),
      ],
    );
  }
}

/// The first block of a screen, lifted onto the slate bar so the bar and the verdict read as one bulletin.
class SlateLead extends StatelessWidget {
  const SlateLead({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    return Stack(
      children: [
        Positioned(top: 0, left: 0, right: 0, height: 36, child: ColoredBox(color: c.shell)),
        Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 0), child: child),
      ],
    );
  }
}

/// A white sheet on the ground: one border, one soft shadow.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.raised = false});

  final Widget child;
  final EdgeInsets padding;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(raised ? 14 : 12),
        border: Border.all(color: c.line),
        boxShadow: raised ? [BoxShadow(color: c.shadow, offset: const Offset(0, 6), blurRadius: 18)] : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// The bulletin: huge level numeral, its word, the 1–5 scale with the current step outlined, one sentence.
class RiskCard extends StatelessWidget {
  const RiskCard({super.key, required this.level, required this.sentence, required this.s});

  final int level;
  final String sentence;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    final ink = c.levelInk(level);
    final word = s(riskWord(level));
    return Sheet(
      raised: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: s(S.riskSemantics, {'word': word, 'n': '$level'}),
            container: true,
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$level',
                  style: TextStyle(fontFamily: condensed, fontWeight: FontWeight.w800, fontSize: 84, height: 0.82, color: ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        word.toUpperCase(),
                        style: TextStyle(
                          fontFamily: condensed,
                          fontWeight: FontWeight.w700,
                          fontSize: 28,
                          height: 1,
                          letterSpacing: 0.4,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s(S.outOf5),
                        style: TextStyle(fontFamily: condensed, fontWeight: FontWeight.w600, fontSize: 18, color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ExcludeSemantics(child: RiskScale(level: level)),
          const SizedBox(height: 12),
          Text(sentence, style: TextStyle(fontSize: 15, height: 1.4, color: c.ink)),
        ],
      ),
    );
  }
}

/// Steps 1–5 side by side, the current one at full strength and outlined.
class RiskScale extends StatelessWidget {
  const RiskScale({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    return Row(
      children: [
        for (var n = 1; n <= 5; n++) ...[
          if (n > 1) const SizedBox(width: 4),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: n == level ? c.ink : const Color(0x00000000), width: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Opacity(
                  opacity: n == level ? 1 : 0.38,
                  child: RiskSwatch(level: n, height: 26, radius: 4, fontSize: 16),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One step's colour block with its numeral. Step 5 is hatched so it never relies on colour alone.
class RiskSwatch extends StatelessWidget {
  const RiskSwatch({super.key, required this.level, this.width, required this.height, this.radius = 8, this.fontSize = 24});

  final int level;
  final double? width;
  final double height;
  final double radius;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _SwatchPainter(level),
        child: SizedBox(
          width: width,
          height: height,
          child: Center(
            child: Text(
              '$level',
              style: TextStyle(
                fontFamily: condensed,
                fontWeight: FontWeight.w800,
                fontSize: fontSize,
                height: 1,
                color: GuardColors.onFill(level),
                shadows: level == 5 ? const [Shadow(color: GuardColors.hatch, blurRadius: 3)] : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.level);

  final int level;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = GuardColors.fill(level));
    if (level < 5) return;
    final stripe = Paint()
      ..color = GuardColors.hatch
      ..strokeWidth = 4.5;
    for (var x = -size.height; x < size.width + size.height; x += 12) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), stripe);
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.level != level;
}

/// The numbered square at the head of a permission or a finding.
class RiskSquare extends StatelessWidget {
  const RiskSquare({super.key, required this.level, required this.s});

  final int level;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: s(S.riskSemantics, {'word': s(riskWord(level)), 'n': '$level'}),
      container: true,
      excludeSemantics: true,
      child: RiskSwatch(level: level, width: 40, height: 40),
    );
  }
}

/// A quiet heading between blocks: more room above than below.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = GuardColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
      child: Semantics(
        header: true,
        child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.inkMuted)),
      ),
    );
  }
}

/// Amounts in condensed capitals with even-width figures.
TextStyle amountStyle(BuildContext context, {double size = 19}) => TextStyle(
      fontFamily: condensed,
      fontWeight: FontWeight.w700,
      fontSize: size,
      letterSpacing: 0.3,
      color: GuardColors.of(context).ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Revoke: violet filled on the permission that matters most, outlined on the others.
ButtonStyle revokeStyle(BuildContext context, {required bool primary}) {
  final c = GuardColors.of(context);
  return primary
      ? FilledButton.styleFrom(backgroundColor: c.action, foregroundColor: const Color(0xFFFFFFFF))
      : OutlinedButton.styleFrom(foregroundColor: c.actionInk, side: BorderSide(color: c.actionInk));
}
