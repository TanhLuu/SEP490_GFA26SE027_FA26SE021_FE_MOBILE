import '../../../../core/auth/access_context.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';
import '../../domain/company_repository.dart';

/// Re-runs IAM Company discovery; the Company is never typed in, stored or read from a registration.
class CompanyAccessCubit extends SubmissionCubit<ResolvedAccess?> {
  CompanyAccessCubit(this.repository);
  final CompanyRepository repository;
  Future<void> discover() => run(repository.discoverOwner);
  Future<ResolvedAccess?> check() async {
    await discover();
    final failure = state.failure;
    if (failure != null) throw failure;
    return state.result;
  }
}
