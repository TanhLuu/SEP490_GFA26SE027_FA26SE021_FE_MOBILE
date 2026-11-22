import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/networking_repository.dart';

part 'company_name_event.dart';

class CompanyNameBloc extends Bloc<CompanyNameEvent, String?> {
  CompanyNameBloc(this.repository, this.tenantId, this.companyId) : super(null) {
    on<CompanyNameLoadRequested>(_onLoad);
  }
  final NetworkingRepository repository;
  final String tenantId;
  final String companyId;
  Future<void> _onLoad(CompanyNameLoadRequested event, Emitter<String?> emit) async {
    try {
      final profile = await repository.company(tenantId, companyId);
      if (!isClosed && profile.displayName.isNotEmpty) emit(profile.displayName);
    } catch (_) {
      // Private/missing identities remain unnamed; never expose or reuse another scope's label.
      if (!isClosed) emit(null);
    }
  }
}
