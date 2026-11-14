import '../../domain/auth_repository.dart';
import '../../domain/auth_validators.dart';
import 'submission_cubit.dart';

class RegistrationCubit extends SubmissionCubit<String> {
  RegistrationCubit(this._repository);
  final AuthRepository _repository;

  /// Resolves to the normalized email the verification instructions were sent to.
  Future<void> submit({
    required String displayName,
    required String email,
    required String phone,
    required String password,
  }) => run(() async {
    final normalizedEmail = AuthValidators.normalizeEmail(email);
    final trimmedPhone = phone.trim();
    await _repository.register(
      RegistrationRequest(
        email: normalizedEmail,
        password: password,
        displayName: displayName.trim(),
        phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      ),
    );
    return normalizedEmail;
  });
}
