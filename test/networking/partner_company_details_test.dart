import 'package:bizconnect_mobile/features/company/data/company_profile_mapping.dart';
import 'package:bizconnect_mobile/app/theme/app_theme.dart';
import 'package:bizconnect_mobile/features/networking/domain/networking_models.dart';
import 'package:bizconnect_mobile/features/networking/presentation/widgets/partner_company_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const company = CompanyProfile(
  companyId: 'partner',
  displayName: 'TanhTanh',
  description: 'Giới thiệu từ danh bạ',
  industries: ['Sản xuất', 'Dịch vụ'],
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('public partner details fit narrow phones in $brightness', (tester) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forBrightness(brightness),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: PartnerCompanyDetails(
                  company: company,
                  onRetry: () {},
                  profile: companyProfileFromJson({
                    'company': {
                      'verified': true,
                      'description': 'Giới thiệu đã công khai',
                      'foundedDate': '2004-01-12',
                      'phone': '0123456789',
                      'email': 'contact@example.test',
                      'address': 'Địa chỉ công khai',
                      'taxId': 'must-not-render',
                    },
                  }),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('12/01/2004'), findsOneWidget);
      expect(find.text('Giới thiệu đã công khai'), findsOneWidget);
      expect(find.text('Giới thiệu từ danh bạ'), findsNothing);
      expect(find.text('must-not-render'), findsNothing);
      await tester.scrollUntilVisible(find.text('Địa chỉ công khai'), 180);
      expect(find.text('contact@example.test'), findsOneWidget);
      expect(find.text('Chưa có thông tin công khai'), findsNothing);
      expect(find.text('Người đại diện'), findsNothing);
      expect(find.text('Tên doanh nghiệp'), findsNothing);
      expect(find.text('Ngành nghề'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unpublished details remain unavailable, without made up values', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PartnerCompanyDetails(
              company: company,
              profile: companyProfileFromJson({'company': {}}),
              onRetry: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Giới thiệu từ danh bạ'), findsOneWidget);
    expect(find.text('Doanh nghiệp chưa công khai thông tin liên hệ.'), findsOneWidget);
    expect(find.text('Chưa có thông tin công khai'), findsNothing);
    expect(find.text('Ngày thành lập'), findsNothing);
    expect(find.text('Hồ sơ đã được nền tảng duyệt'), findsNothing);
  });

  testWidgets('public profile failure provides retry and preserves B2B identity', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PartnerCompanyDetails(
              company: company,
              profile: null,
              failed: true,
              onRetry: () => retries++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Thử lại'));
    expect(retries, 1);
    expect(find.text('Giới thiệu từ danh bạ'), findsOneWidget);
    expect(find.text('Thông tin liên hệ'), findsNothing);
    expect(find.text('Chưa có thông tin công khai'), findsNothing);
  });
}
