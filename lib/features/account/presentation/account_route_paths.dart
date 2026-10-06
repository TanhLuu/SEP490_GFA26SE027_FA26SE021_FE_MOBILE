/// Route locations owned by the account feature (registered in lib/app/router).
/// Account self-service is account-level: reachable for every authenticated user, whatever the
/// resolved access context.
abstract final class AccountRoutePaths {
  /// Account hub (inside the Business Owner shell for business owners).
  static const account = '/account';
  static const profile = '/account/profile';
  static const password = '/account/password';
  static const sessions = '/account/sessions';
  static const devices = '/account/devices';
  static const twoFactor = '/account/two-factor';

  static bool contains(String location) => location == account || location.startsWith('$account/');
}
