import 'strings.dart';

/// Where one guard finding sits on the 1–5 danger scale.
/// An unreadable program is "uncertain", below a known risky action, and never counted as harmless.
int itemRisk(String? level) => switch (level) {
      'DANGER' => 4,
      'WARNING' => 3,
      'UNCHECKED' => 2,
      _ => 1,
    };

/// A wallet or a transaction is as risky as its worst finding; two dangers or more make 5.
int overallRisk(Iterable<String?> levels) {
  var worst = 1;
  var dangers = 0;
  for (final level in levels) {
    final n = itemRisk(level);
    if (n > worst) worst = n;
    if (level == 'DANGER') dangers++;
  }
  return dangers >= 2 ? 5 : worst;
}

/// The words for step [n] (1–5).
S riskWord(int n) => const [S.risk1, S.risk2, S.risk3, S.risk4, S.risk5][n.clamp(1, 5) - 1];
