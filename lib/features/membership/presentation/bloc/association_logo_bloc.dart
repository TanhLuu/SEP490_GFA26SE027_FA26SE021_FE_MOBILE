import '../../../../core/bloc/load_bloc.dart';
import 'dart:typed_data';
import '../../domain/membership_repository.dart';
import 'association_branding_cache.dart';

class AssociationLogoBloc extends LoadBloc<Uint8List?> {
  AssociationLogoBloc(MembershipRepository? repository, String tenant)
    : super(() => AssociationBrandingCache.logo(repository, tenant));
}
