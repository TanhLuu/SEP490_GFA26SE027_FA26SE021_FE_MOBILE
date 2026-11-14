import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/networking_repository.dart';

class CompanyNameCubit extends Cubit<String?> {
  CompanyNameCubit(this.repository, this.tenantId, this.companyId) : super(null);
  final NetworkingRepository repository;
  final String tenantId;
  final String companyId;
  Future<void> load() async {
    try {
      final profile = await repository.company(tenantId, companyId);
      if (!isClosed && profile.displayName.isNotEmpty) emit(profile.displayName);
    } catch (_) {
      // Private/missing identities remain unnamed; never expose or reuse another scope's label.
      if (!isClosed) emit(null);
    }
  }
}
