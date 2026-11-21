import 'guard_repository.dart';
import 'revoke_flow.dart';
import 'strings.dart';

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
