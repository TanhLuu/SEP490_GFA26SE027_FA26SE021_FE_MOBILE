import 'dart:async';
import 'dart:typed_data';
import '../../../../core/error/app_failure.dart';
import '../../domain/company_repository.dart';

/// An absent logo is cached; transient failures can be retried on the next screen.
abstract final class CompanyLogoCache {
  static final _logos = <String, Future<Uint8List?>>{};
  static final _changes = StreamController<void>.broadcast(sync: true);
  static Stream<void> get changes => _changes.stream;
  static void forget(String companyId) {
    _logos.remove(companyId.toLowerCase());
    _changes.add(null);
  }

  static Future<Uint8List?> read(CompanyRepository? repository, String companyId) {
    final id = companyId.toLowerCase();
    if (repository == null || id.isEmpty) return Future.value();
    return _logos.putIfAbsent(
      id,
      () => repository
          .logo(companyId)
          .then<Uint8List?>((bytes) => bytes.isEmpty ? null : bytes)
          .catchError((Object error) {
            if (!(error is AppFailure && error.statusCode == 404)) _logos.remove(id);
            return null;
          }),
    );
  }
}
