import 'dart:typed_data';

import '../../domain/membership_repository.dart';

/// One identity request shared by color and logo; failures are retried on the next screen.
abstract final class AssociationBrandingCache {
  static final _identities = <String, Future<AssociationIdentity>>{};
  static final _colors = <String, Future<String?>>{};
  static final _logos = <String, Future<Uint8List?>>{};
  static final knownColors = <String, String?>{};
  static final knownLogos = <String, Uint8List?>{};
  static Future<AssociationIdentity> _identity(MembershipRepository source, String id) =>
      _identities.putIfAbsent(id, () async {
        try {
          return await source.associationIdentity(id);
        } catch (_) {
          _identities.remove(id);
          rethrow;
        }
      });
  static Future<String?> color(MembershipRepository? source, String id) {
    if (source == null) return Future.value();
    return _colors.putIfAbsent(id, () async {
      try {
        return knownColors[id] = (await _identity(source, id)).primaryColor;
      } catch (_) {
        _colors.remove(id);
        return null;
      }
    });
  }

  static Future<Uint8List?> logo(MembershipRepository? source, String id) {
    if (source == null) return Future.value();
    return _logos.putIfAbsent(id, () async {
      try {
        final identity = await _identity(source, id);
        if (identity.subdomain.isEmpty || identity.logoUrl.isEmpty) return knownLogos[id] = null;
        return knownLogos[id] = await source.associationLogo(identity.subdomain);
      } catch (_) {
        _logos.remove(id);
        return null;
      }
    });
  }
}
