import '../../../../core/auth/auth_models.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../../domain/account_repository.dart';

class ProfileCubit extends SubmissionCubit<AuthAccount> {
  ProfileCubit(this._repository);
  final AccountRepository _repository;

  Future<void> save({required String displayName, required String phone}) {
    final trimmedPhone = phone.trim();
    return run(
      () => _repository.updateProfile(
        displayName: displayName.trim(),
        phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      ),
    );
  }
}
