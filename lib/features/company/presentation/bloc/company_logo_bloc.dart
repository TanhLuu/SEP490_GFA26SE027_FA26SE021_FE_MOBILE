import '../../../../core/bloc/load_bloc.dart';
import 'dart:async';
import 'dart:typed_data';
import 'company_logo_cache.dart';
import '../../domain/company_repository.dart';

class CompanyLogoBloc extends LoadBloc<Uint8List?> {
  CompanyLogoBloc(CompanyRepository? repository, String company)
    : super(() => CompanyLogoCache.read(repository, company)) {
    _subscription = CompanyLogoCache.changes.listen((_) => add(LoadRequested()));
  }
  late final StreamSubscription<void> _subscription;
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
