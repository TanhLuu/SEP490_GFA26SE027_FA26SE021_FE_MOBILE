import 'dart:async';
import 'dart:typed_data';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/company_logo_cache.dart';
import '../../domain/company_repository.dart';

class CompanyLogoCubit extends LoadCubit<Uint8List?> {
  CompanyLogoCubit(CompanyRepository? repository, String company)
    : super(() => CompanyLogoCache.read(repository, company)) {
    _subscription = CompanyLogoCache.changes.listen((_) => load());
  }
  late final StreamSubscription<void> _subscription;
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
