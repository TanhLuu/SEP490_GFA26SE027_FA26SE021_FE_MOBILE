import 'package:bizconnect_mobile/core/auth/access_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('access context is resolved only for a SYSTEM role at its own IAM scope type', () {
    Map<String, Object?> answer(String scopeType, String code) => {
      'scopeType': scopeType,
      'scopeId': null,
      'roles': [
        {'code': code, 'type': 'SYSTEM'},
      ],
    };

    final platform = accessContextFromEffectivePermissions(answer('PLATFORM', 'SUPER_ADMIN'));
    expect((platform as ResolvedAccess).role, SystemRole.superAdmin);
    expect(platform.scopeId, isNull);
    // A role reported at an incompatible scope, a custom role or no role is never promoted.
    expect(
      accessContextFromEffectivePermissions(answer('PLATFORM', 'BUSINESS_OWNER')),
      isA<UnresolvedAccess>(),
    );
    expect(
      accessContextFromEffectivePermissions({
        'scopeType': 'TENANT',
        'roles': [
          {'code': 'BAN_SU_KIEN', 'type': 'CUSTOM'},
        ],
      }),
      isA<UnresolvedAccess>(),
    );
  });
}
