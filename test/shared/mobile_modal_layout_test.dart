import 'package:bizconnect_mobile/features/company/domain/company_industry.dart';
import 'package:bizconnect_mobile/features/networking/presentation/pages/connection_pages.dart';
import 'package:bizconnect_mobile/features/networking/presentation/bloc/networking_blocs.dart';
import 'package:bizconnect_mobile/core/widgets/app_ui.dart';
import 'package:bizconnect_mobile/core/widgets/d_list.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/community_widgets.dart';
import 'package:bizconnect_mobile/core/widgets/record_form.dart';
import 'package:bizconnect_mobile/core/widgets/confirm_sheet.dart';
import 'package:bizconnect_mobile/features/membership/presentation/pages/membership_package_review.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_repository.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/industry_selector.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/networking/domain/trade_details.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/trade_fields.dart';
import 'package:bizconnect_mobile/features/community/domain/community_repository.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/bloc/community_blocs.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/business_association_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Associations extends Fake implements CommunityRepository {
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => const [
    CommunityAssociation(tenantId: 'tenant-a', name: 'abc (abc)', membershipStatus: 'ACTIVE'),
  ];
}

class _Units extends Fake implements NetworkingRepository {
  @override
  Future<CommunityPage<MeasurementUnit>> measurementUnits(
    int page, {
    String search = '',
    int pageSize = 20,
  }) async => const CommunityPage([MeasurementUnit('unit-a', 'Đơn vị kiểm tra')], 1, 1, 20);
}

class _Industries extends Fake implements CompanyRepository {
  @override
  Future<List<CompanyIndustry>> industryCatalog(int page, String search) async => [
    const CompanyIndustry(industryId: 'industry-a', name: 'Ngành nghề kiểm tra', code: '100'),
  ];
}

class _ManyAssociations extends Fake implements CommunityRepository {
  @override
  Future<List<CommunityAssociation>> associations(String companyId) async => [
    for (var i = 0; i < 30; i++)
      CommunityAssociation(
        tenantId: 'tenant-$i',
        name: 'Hiệp hội doanh nghiệp và công nghệ $i',
        membershipStatus: 'ACTIVE',
      ),
  ];
}

class _Meetings extends Bloc<MeetingProposalEvent, MeetingProposalState>
    implements MeetingProposalBloc {
  _Meetings() : super(const MeetingProposalState());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('B2B meeting fields keep separate control bounds at large text', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bloc = _Meetings();
    addTearDown(() => bloc.close().ignore());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: BlocProvider<MeetingProposalBloc>.value(
          value: bloc,
          child: const Scaffold(body: MeetingProposalForm(choices: {'t': 'Hiệp hội'})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final place = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Đường dẫn họp',
    );
    await tester.scrollUntilVisible(place, 100, scrollable: find.byType(Scrollable).first);
    expect(
      tester.getTopLeft(place).dy - tester.getBottomLeft(find.byType(SegmentedChoice<String>)).dy,
      greaterThanOrEqualTo(16),
    );
    final duration = find.byType(ParticipationViewFilter);
    await tester.scrollUntilVisible(duration, 200, scrollable: find.byType(Scrollable).first);
    expect(
      tester.getTopLeft(duration).dy - tester.getBottomLeft(find.byType(DFactGroup)).dy,
      greaterThanOrEqualTo(16),
    );
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(320, 640), const Size(640, 320)]) {
    for (final scale in [1.0, 2.0]) {
      for (final keyboard in [0.0, 140.0]) {
        testWidgets('Picker and action sheets stay usable $size / $scale / keyboard $keyboard', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          Object? result;
          final units = _Units();
          await tester.pumpWidget(
            RepositoryProvider<CompanyRepository>.value(
              value: _Industries(),
              child: MaterialApp(
                theme: AppTheme.light(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ListView(
                      children: [
                        TextButton(
                          onPressed: () async {
                            result = await chooseMeasurementUnit(context, units);
                          },
                          child: const Text('Đơn vị'),
                        ),
                        TextButton(
                          onPressed: () async {
                            result = await showIndustrySelector(context);
                          },
                          child: const Text('Ngành'),
                        ),
                        TextButton(
                          onPressed: () async {
                            result = await showRecordForm(
                              context,
                              title: 'Thông tin doanh nghiệp',
                              fields: const [RecordField('name', 'Tên', required: true)],
                            );
                          },
                          child: const Text('Biểu mẫu'),
                        ),
                        TextButton(
                          onPressed: () async {
                            result = await showConfirmSheet(
                              context,
                              title: 'Xác nhận thay đổi',
                              message: List.filled(
                                12,
                                'Thông tin cần kiểm tra trước khi tiếp tục.',
                              ).join(' '),
                              confirmLabel: 'Xác nhận thay đổi',
                            );
                          },
                          child: const Text('Xác nhận'),
                        ),
                        TextButton(
                          onPressed: () async {
                            result = await showPackageReview(
                              context,
                              title: 'Kiểm tra gói hội viên',
                              message: List.filled(
                                12,
                                'Điều kiện áp dụng cho gói hội viên.',
                              ).join(' '),
                              confirmLabel: 'Tiếp tục',
                            );
                          },
                          child: const Text('Gói'),
                        ),
                        TextButton(
                          onPressed: () async {
                            result = await showFilterSheet(
                              context,
                              builder: (_, _) => Column(
                                children: [
                                  for (var i = 0; i < 10; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 16),
                                      child: TextField(
                                        decoration: InputDecoration(labelText: 'Trường $i'),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                          child: const Text('Bộ lọc'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          for (final pick in ['Đơn vị', 'Ngành']) {
            await tester.ensureVisible(find.text(pick));
            await tester.tap(find.text(pick));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final outer = find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(CustomScrollView),
            );
            await tester.drag(outer.first, const Offset(0, -260));
            await tester.pumpAndSettle();
            final choice = find.text(pick == 'Đơn vị' ? 'Đơn vị kiểm tra' : 'Ngành nghề kiểm tra');
            await tester.ensureVisible(choice);
            await tester.tap(choice);
            await tester.pumpAndSettle();
            if (pick == 'Đơn vị') {
              expect((result as MeasurementUnit).id, 'unit-a');
            } else {
              expect((result as CompanyIndustry).industryId, 'industry-a');
            }
            expect(tester.takeException(), isNull);
          }
          await tester.ensureVisible(find.text('Biểu mẫu'));
          await tester.tap(find.text('Biểu mẫu'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byType(TextFormField));
          await tester.enterText(find.byType(TextFormField), 'Công ty A');
          await tester.ensureVisible(find.text('Lưu thông tin'));
          await tester.tap(find.text('Lưu thông tin'));
          await tester.pumpAndSettle();
          expect(result, {'name': 'Công ty A'});
          for (final section in ['Xác nhận', 'Gói', 'Bộ lọc']) {
            await tester.ensureVisible(find.text(section));
            await tester.tap(find.text(section));
            await tester.pumpAndSettle();
            final action = find.text(
              section == 'Xác nhận'
                  ? 'Hủy'
                  : section == 'Gói'
                  ? 'Quay lại'
                  : 'Áp dụng',
            );
            await tester.ensureVisible(action);
            await tester.tap(action);
            await tester.pumpAndSettle();
            expect(result, section == 'Bộ lọc');
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }
  testWidgets('Association sheet scrolls many long names and returns the selected tenant', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final scope = CommunityScopeBloc(_ManyAssociations(), 'company-a');
    addTearDown(() => scope.close().ignore());
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: BlocProvider.value(
          value: scope,
          child: const Scaffold(body: BusinessAssociationBar(location: '/home', compact: true)),
        ),
      ),
    );
    await tester.tap(find.byType(BusinessAssociationBar));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final last = find.text('Hiệp hội doanh nghiệp và công nghệ 29');
    await tester.ensureVisible(last);
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(scope.state.current?.tenantId, 'tenant-29');
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('B2B trade fields leave room for helper text at scale $scale', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey<BusinessTradeFieldsState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: MediaQueryData(size: const Size(320, 900), textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  BusinessTradeFields(
                    key: key,
                    initial: const TradeDetails(price: 1000),
                    buying: true,
                    enabled: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final price = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Ngân sách tối đa (VNĐ)',
      );
      final basis = find.byType(DropdownButtonFormField<String>);
      final quantity = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Số lượng cần mua',
      );
      expect(
        tester.getTopLeft(basis).dy - tester.getBottomLeft(price).dy,
        greaterThanOrEqualTo(16),
      );
      expect(
        tester.getTopLeft(quantity).dy - tester.getBottomLeft(basis).dy,
        greaterThanOrEqualTo(16),
      );
      expect(key.currentState!.readInput(), const TradeDetails(price: 1000).toInput());
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Selected association popup clips its highlight inside the rounded menu', (
    tester,
  ) async {
    final scope = CommunityScopeBloc(_Associations(), 'company-a');
    addTearDown(() => scope.close().ignore());
    scope.add(CommunityScopeLoadRequested());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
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
    await tester.tap(find.byTooltip('Các hiệp hội của tôi'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PopupMenuButton<String>>(find.byType(PopupMenuButton<String>)).clipBehavior,
      Clip.antiAlias,
    );
    await tester.tap(find.byType(CheckedPopupMenuItem<String>));
    await tester.pumpAndSettle();
    expect(scope.state.current?.tenantId, 'tenant-a');
    expect(tester.takeException(), isNull);
  });
}
