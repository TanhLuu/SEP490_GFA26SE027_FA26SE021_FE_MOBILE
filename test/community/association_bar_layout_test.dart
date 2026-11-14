import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/business_association_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class AssociationRepository implements CommunityRepository {
  static const association = CommunityAssociation(
    tenantId: 'tenant-a',
    name: 'Hiệp hội doanh nghiệp đa quốc gia thành phố Hồ Chí Minh',
    membershipStatus: 'ACTIVE',
  );
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => [association];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final width in [240.0, 320.0, 600.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets('Association name, status and menu fit at $width / $scale / $brightness', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final scope = CommunityScopeBloc(AssociationRepository(), 'company-a');
          addTearDown(() => scope.close().ignore());
          scope.add(CommunityScopeLoadRequested());
          await tester.pump();
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.forBrightness(brightness),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: BlocProvider.value(
                value: scope,
                child: const Scaffold(
                  body: Padding(
                    padding: EdgeInsets.all(20),
                    child: BusinessAssociationBar(location: '/home'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.text('Hiệp hội đang xem')).width, greaterThan(80));
          expect(find.text(AssociationRepository.association.name), findsOneWidget);
          expect(
            find.text('Đang hoạt động').evaluate().isNotEmpty ||
                find.byTooltip('Đang hoạt động').evaluate().isNotEmpty,
            isTrue,
          );
          final bandHeight = tester.getSize(find.byType(BusinessAssociationBar)).height;
          expect(bandHeight, lessThanOrEqualTo(80 * scale));
          await tester.tap(find.byTooltip('Các hiệp hội của tôi'));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(CheckedPopupMenuItem<String>));
          await tester.pumpAndSettle();
          expect(find.byType(CheckedPopupMenuItem<String>), findsNothing);
          expect(scope.state.current?.tenantId, 'tenant-a');
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
