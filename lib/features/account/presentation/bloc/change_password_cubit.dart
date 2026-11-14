import 'package:bizconnect_mobile/features/auth/auth_api.dart';

import '../../domain/account_repository.dart';

class ChangePasswordCubit extends SubmissionCubit<void> {
  ChangePasswordCubit(this._repository);
  final AccountRepository _repository;

  Future<void> submit({required String currentPassword, required String newPassword}) => run(
    () => _repository.changePassword(currentPassword: currentPassword, newPassword: newPassword),
  );
}
