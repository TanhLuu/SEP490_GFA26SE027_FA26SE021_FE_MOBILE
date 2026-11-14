import '../../../../core/auth/auth_models.dart';
import '../../../../core/auth/session_gateway.dart';
import '../../domain/auth_repository.dart';

/// What a login or MFA step resolved to.
sealed class SignInOutcome {
  const SignInOutcome();
}

final class SignedIn extends SignInOutcome {
  const SignedIn(this.session);
  final SessionContext session;
}

final class InitialPasswordRequired extends SignInOutcome {
  const InitialPasswordRequired(this.challenge);
  final LoginNeedsInitialPassword challenge;
}

final class MfaRequired extends SignInOutcome {
  const MfaRequired(this.challenge);
  final MfaChallenge challenge;
}

/// IAM requires TOTP enrollment first. Mobile does not enroll factors, so the user completes it on
/// BizConnect Web. No session exists and no role is inferred from this answer.
final class MfaEnrollmentOnWeb extends SignInOutcome {
  const MfaEnrollmentOnWeb();
}
