import 'package:flutter/widgets.dart';

import 'guard_repository.dart';
import 'revoke_flow.dart';
import 'strings.dart';

/// How a guard level looks: its label and color. Nothing is ever shown as "safe".
class LevelStyle {
  const LevelStyle(this.label, this.color);
  final S label;
  final Color color;
}

const _red = Color(0xFFC62828);
const _orange = Color(0xFFEF6C00);
const _green = Color(0xFF2E7D32);

LevelStyle levelStyle(String? level) => switch (level) {
      'DANGER' => const LevelStyle(S.levelDanger, _red),
      'WARNING' => const LevelStyle(S.levelWarning, _orange),
      'UNCHECKED' => const LevelStyle(S.levelUnchecked, _orange),
      _ => const LevelStyle(S.levelInfo, _green),
    };

/// The verdict sentence for the most serious level of a transaction (null: no alert).
S verdictText(String? level) => switch (level) {
      'DANGER' => S.verdictDanger,
      'WARNING' => S.verdictWarning,
      'UNCHECKED' => S.verdictUnchecked,
      _ => S.verdictNothing,
    };

/// What to tell people about a signed-and-sent transaction.
String outcomeText(RevokeOutcome outcome, AppStrings s, {S confirmed = S.revoked}) => switch (outcome) {
      RevokeConfirmed() => s(confirmed),
      RevokeNotSigned() => s(S.notSigned),
      RevokePending(:final signature) => '${s(S.pending)}\n${s(S.signature, {'signature': signature})}',
      RevokeFailed(:final reason, :final code) =>
        s(S.failed, {'reason': code == null ? reason : guardErrorText(GuardException(code), s)}),
    };

/// Runs [send] and turns any unexpected error into a [RevokeFailed], so a screen never gets an exception.
Future<RevokeOutcome> safeOutcome(Future<RevokeOutcome> Function() send, AppStrings s) async {
  try {
    return await send();
  } on GuardException catch (e) {
    return RevokeFailed(guardErrorText(e, s), code: e.code);
  } catch (e) {
    return RevokeFailed(s(S.unexpectedError));
  }
}

/// What to tell people when the Kotlin guard failed.
String guardErrorText(Object error, AppStrings s) {
  if (error is GuardException) {
    return switch (error.code) {
      GuardErrorCode.rpcRateLimited => s(S.rateLimited),
      GuardErrorCode.rpcFailed => s(S.rpcFailed),
      GuardErrorCode.invalidTransaction => s(S.notATransaction),
      _ => s(S.unexpectedError),
    };
  }
  return s(S.unexpectedError);
}
