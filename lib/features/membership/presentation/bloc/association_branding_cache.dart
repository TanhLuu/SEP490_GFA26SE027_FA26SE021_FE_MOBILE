import 'package:flutter/foundation.dart';

import '../../domain/membership_repository.dart';

/// One identity request shared by color and logo, reused for [lifetime]; failures are retried on
/// the next screen.
abstract final class AssociationBrandingCache {
  static const lifetime = Duration(minutes: 10);
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;
  static final _askedAt = <String, DateTime>{};
  static final _identities = <String, Future<AssociationIdentity>>{};
  static final _colors = <String, Future<String?>>{};
  static final _logos = <String, Future<Uint8List?>>{};

  /// The last answers: shown while the association is asked again, and kept when that fails.
  static final knownColors = <String, String?>{};
  static final knownLogos = <String, Uint8List?>{};

  static void _dropIfOld(String id) {
    final asked = _askedAt[id];
    if (asked == null || clock().difference(asked) < lifetime) return;
    _askedAt.remove(id);
    _identities.remove(id);
    _colors.remove(id);
    _logos.remove(id);
  }

  static Future<AssociationIdentity> _identity(MembershipRepository source, String id) =>
      _identities.putIfAbsent(id, () async {
        _askedAt[id] = clock();
        try {
          return await source.associationIdentity(id);
        } catch (_) {
          _identities.remove(id);
          rethrow;
        }
      });
  static Future<String?> color(MembershipRepository? source, String id) {
    if (source == null) return Future.value(knownColors[id]);
    _dropIfOld(id);
    return _colors.putIfAbsent(id, () async {
      try {
        return knownColors[id] = (await _identity(source, id)).primaryColor;
      } catch (_) {
        _colors.remove(id);
        return knownColors[id];
      }
    });
  }

  static Future<Uint8List?> logo(MembershipRepository? source, String id) {
    if (source == null) return Future.value(knownLogos[id]);
    _dropIfOld(id);
    return _logos.putIfAbsent(id, () async {
      try {
        final identity = await _identity(source, id);
        if (identity.subdomain.isEmpty || identity.logoUrl.isEmpty) return knownLogos[id] = null;
        return knownLogos[id] = await source.associationLogo(identity.subdomain);
      } catch (_) {
        _logos.remove(id);
        return knownLogos[id];
      }
    });
  }
}
