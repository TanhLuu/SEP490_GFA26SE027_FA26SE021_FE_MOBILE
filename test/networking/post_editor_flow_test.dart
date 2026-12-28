import 'dart:async';

import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'post_editor_flow_helpers.dart';

void main() {
  testWidgets('saving a new draft stays in its editor and subsequent saves update that draft', (
    tester,
  ) async {
    final repository = EditorPosts();
    final router = await openEditor(tester, repository);
    await fillNewPost(tester);

    await tapEditorAction(tester, 'Lưu bản nháp');

    final editor = currentEditor(tester);
    expect(editor.state.result?.status, 'DRAFT');
    expect(editor.state.result?.businessNeedId, 'draft-1');
    expect(find.text('Đã lưu bản nháp.'), findsOneWidget);
    expect(find.text('Mở trình soạn bài'), findsNothing);
    expect(repository.transitions, isEmpty);

    await editTitle(tester, 'Mua cà phê nhân đã cập nhật');
    await tapEditorAction(tester, 'Lưu bản nháp');
    await tapEditorAction(tester, 'Lưu bản nháp');

    expect(repository.created, 1);
    expect(repository.saves.map((call) => call.$1), [null, 'draft-1', 'draft-1']);
    expect(repository.saves.map((call) => call.$2['expectedVersion']), [null, 0, 1]);
    expect(editor.state.result?.title, 'Mua cà phê nhân đã cập nhật');
    expect(editor.state.result?.version, 2);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Mở trình soạn bài'), findsOneWidget);
  });

  testWidgets('publishing directly saves the entered content then activates the same post', (
    tester,
  ) async {
    final repository = EditorPosts();
    await openEditor(tester, repository);
    await fillNewPost(tester);

    await tapEditorAction(tester, 'Đăng ngay');

    expect(repository.created, 1);
    expect(repository.saves.single.$1, isNull);
    expect(repository.transitions, [('draft-1', 0, 'activate')]);
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
    expect(find.text('Đã đăng bài.'), findsOneWidget);
    expect(find.text('Đăng ngay'), findsNothing);

    await editTitle(tester, 'Nội dung mới sau khi đăng');
    await tapEditorAction(tester, 'Lưu thay đổi');
    expect(repository.saves.last.$2['expectedVersion'], 1);
    expect(repository.transitions, hasLength(1));
    expect(repository.posts['draft-1']?.status, 'ACTIVE');
    expect(find.text('Đã lưu thay đổi.'), findsOneWidget);
  });

  testWidgets('publication failure keeps the saved draft and retry never creates a duplicate', (
    tester,
  ) async {
    final repository = EditorPosts()
      ..activationFailure = const AppFailure(
        FailureCategory.forbidden,
        code: 'MEMBERSHIP_BENEFIT_LIMIT_REACHED',
      );
    await openEditor(tester, repository);
    await fillNewPost(tester);

    await tapEditorAction(tester, 'Đăng ngay');

    expect(currentEditor(tester).state.result?.businessNeedId, 'draft-1');
    expect(currentEditor(tester).state.result?.status, 'DRAFT');
    expect(find.text('Đã lưu bản nháp, chưa đăng được.'), findsOneWidget);
    expect(find.textContaining('Đã dùng hết hạn mức'), findsOneWidget);
    expect(find.text('Mở trình soạn bài'), findsNothing);

    repository.activationFailure = null;
    await editTitle(tester, 'Cập nhật trước khi thử đăng lại');
    await tapEditorAction(tester, 'Đăng ngay');

    expect(repository.created, 1);
    expect(repository.saves.map((call) => call.$1), [null, 'draft-1']);
    expect(repository.saves.last.$2['expectedVersion'], 0);
    expect(repository.transitions, [('draft-1', 0, 'activate'), ('draft-1', 1, 'activate')]);
    expect(repository.posts['draft-1']?.title, 'Cập nhật trước khi thử đăng lại');
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
  });

  testWidgets('rapid repeated publish taps submit only once while saving is pending', (
    tester,
  ) async {
    final gate = Completer<void>();
    final repository = EditorPosts()..saveGate = gate;
    await openEditor(tester, repository);
    await fillNewPost(tester);
    final scroll = find
        .byWidgetPredicate(
          (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(find.text('Đăng ngay'), 300, scrollable: scroll);

    await tester.tap(find.text('Đăng ngay'));
    await tester.tap(find.text('Đăng ngay'));
    await tester.pump();

    expect(repository.saves, hasLength(1));
    expect(repository.transitions, isEmpty);
    expect(currentEditor(tester).state.busy, isTrue);
    gate.complete();
    await tester.pumpAndSettle();
    expect(repository.created, 1);
    expect(repository.transitions, [('draft-1', 0, 'activate')]);
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
  });

  testWidgets('a publication timeout reads back the committed active post instead of reposting', (
    tester,
  ) async {
    final repository = EditorPosts()
      ..activationCommittedBeforeFailure = true
      ..activationFailure = const AppFailure(FailureCategory.network);
    await openEditor(tester, repository);
    await fillNewPost(tester);

    await tapEditorAction(tester, 'Đăng ngay');

    expect(repository.reads, ['draft-1']);
    expect(repository.saves, hasLength(1));
    expect(repository.transitions, hasLength(1));
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
    expect(currentEditor(tester).state.failure, isNull);
    expect(find.text('Đã đăng bài.'), findsOneWidget);
    expect(find.text('Đăng ngay'), findsNothing);
  });

  testWidgets('an unverified publication requires reload before the same draft can be retried', (
    tester,
  ) async {
    final repository = EditorPosts()
      ..readFailure = const AppFailure(FailureCategory.network)
      ..activationFailure = const AppFailure(FailureCategory.network);
    await openEditor(tester, repository);
    await fillNewPost(tester);

    await tapEditorAction(tester, 'Đăng ngay');

    expect(currentEditor(tester).state.requiresReload, isTrue);
    expect(find.text('Đã lưu bài, chưa xác nhận kết quả đăng.'), findsOneWidget);
    await tapEditorAction(tester, 'Đăng ngay');
    expect(repository.saves, hasLength(1));
    expect(repository.transitions, hasLength(1));

    repository.readFailure = null;
    repository.activationFailure = null;
    await tapEditorAction(tester, 'Tải lại bài đăng');
    expect(currentEditor(tester).state.requiresReload, isFalse);
    expect(currentEditor(tester).state.result?.businessNeedId, 'draft-1');
    await tapEditorAction(tester, 'Đăng ngay');
    expect(repository.created, 1);
    expect(repository.saves.last.$1, 'draft-1');
    expect(repository.saves.last.$2['expectedVersion'], 0);
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
  });

  testWidgets('version conflict keeps input until explicit reload, then saves the latest version', (
    tester,
  ) async {
    final repository = EditorPosts()..posts['existing'] = editorPost('existing', version: 7);
    final router = await openEditor(tester, repository, id: 'existing');
    await editTitle(tester, 'Nội dung đang sửa');
    repository.posts['existing'] = editorPost(
      'existing',
      version: 8,
      title: 'Nội dung trên máy khác',
    );

    await tapEditorAction(tester, 'Lưu bản nháp');

    expect(repository.saves.single.$2['expectedVersion'], 7);
    expect(currentEditor(tester).state.failure?.code, 'NEED_VERSION_CONFLICT');
    await tapEditorAction(tester, 'Tải phiên bản mới nhất');
    final title = tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Tiêu đề'));
    expect(title.controller?.text, 'Nội dung trên máy khác');
    expect(currentEditor(tester).state.result?.version, 8);

    await editTitle(tester, 'Nội dung sau khi tải lại');
    await tapEditorAction(tester, 'Lưu bản nháp');
    expect(repository.saves.last.$1, 'existing');
    expect(repository.saves.last.$2['expectedVersion'], 8);
    expect(currentEditor(tester).state.result?.version, 9);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở trình soạn bài'));
    await tester.pumpAndSettle();
    expect(currentEditor(tester).state.result?.version, 9);
    expect(currentEditor(tester).state.result?.title, 'Nội dung sau khi tải lại');
    expect(repository.created, 0);
  });

  testWidgets('resuming a paused post saves current edits before activating it', (tester) async {
    final repository = EditorPosts()
      ..posts['paused'] = editorPost('paused', status: 'PAUSED', version: 3);
    await openEditor(tester, repository, id: 'paused');
    await editTitle(tester, 'Nội dung mới khi công bố lại');

    await tapEditorAction(tester, 'Công bố bài đăng');

    expect(repository.saves.single.$1, 'paused');
    expect(repository.saves.single.$2['expectedVersion'], 3);
    expect(repository.transitions, [('paused', 4, 'activate')]);
    expect(repository.posts['paused']?.title, 'Nội dung mới khi công bố lại');
    expect(currentEditor(tester).state.result?.status, 'ACTIVE');
  });
}
