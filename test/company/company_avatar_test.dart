import 'dart:convert';
import 'dart:typed_data';

import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/widgets/d_list.dart';
import 'package:bizconnect_mobile/features/company/data/company_repository.dart';
import 'package:bizconnect_mobile/features/company/presentation/widgets/company_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Logos extends Fake implements CompanyRepository {
  final calls = <String>[];
  late Future<Uint8List> Function(String) read;
  @override
  Future<Uint8List> logo(String companyId) {
    calls.add(companyId);
    return read(companyId);
  }
}

// A small, valid PNG is enough to exercise the real image decoder and cache invalidation.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aQ1sAAAAASUVORK5CYII=',
);

Widget _host(_Logos repository, {String id = 'company-a', int count = 1}) =>
    RepositoryProvider<CompanyRepository>.value(
      value: repository,
      child: MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (var i = 0; i < count; i++)
                CompanyAvatar(key: ValueKey(i), companyId: id, name: 'An Bình'),
            ],
          ),
        ),
      ),
    );

Future<void> _reset(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  CompanyAvatar.forget('company-a');
  CompanyAvatar.forget('company-b');
}

void main() {
  testWidgets('repeated company identities share one logo request', (tester) async {
    await _reset(tester);
    final repository = _Logos()..read = (_) async => png;
    await tester.pumpWidget(_host(repository, count: 2));
    await tester.pumpAndSettle();
    expect(repository.calls, ['company-a']);
    expect(find.byType(Image), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing a logo refreshes all already mounted avatars', (tester) async {
    await _reset(tester);
    final repository = _Logos()..read = (_) async => png;
    await tester.pumpWidget(_host(repository, count: 2));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(2));
    repository.read = (_) async =>
        throw const AppFailure(FailureCategory.notFound, statusCode: 404);
    CompanyAvatar.forget('company-a');
    await tester.pumpAndSettle();
    expect(repository.calls, ['company-a', 'company-a']);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(DInitials), findsNWidgets(2));
  });

  testWidgets('a missing logo is cached across later screens', (tester) async {
    await _reset(tester);
    final repository = _Logos()
      ..read = (_) async => throw const AppFailure(FailureCategory.notFound, statusCode: 404);
    await tester.pumpWidget(_host(repository));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_host(repository));
    await tester.pumpAndSettle();
    expect(repository.calls, ['company-a']);
    expect(find.byType(DInitials), findsOneWidget);
  });

  testWidgets('temporary failures can retry on the next screen', (tester) async {
    await _reset(tester);
    final repository = _Logos()
      ..read = (_) async => throw const AppFailure(FailureCategory.network);
    await tester.pumpWidget(_host(repository));
    await tester.pumpAndSettle();
    expect(find.byType(DInitials), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    repository.read = (_) async => png;
    await tester.pumpWidget(_host(repository));
    await tester.pumpAndSettle();
    expect(repository.calls.length, 2);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('changing the company never reuses the previous company image', (tester) async {
    await _reset(tester);
    final repository = _Logos()..read = (_) async => png;
    await tester.pumpWidget(_host(repository));
    await tester.pumpAndSettle();
    repository.read = (_) async =>
        throw const AppFailure(FailureCategory.notFound, statusCode: 404);
    await tester.pumpWidget(_host(repository, id: 'company-b'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['company-a', 'company-b']);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(DInitials), findsOneWidget);
  });

  testWidgets('previews without a repository still render initials', (tester) async {
    await _reset(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: CompanyAvatar(companyId: 'company-a', name: 'An Bình'),
      ),
    );
    expect(find.byType(DInitials), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
