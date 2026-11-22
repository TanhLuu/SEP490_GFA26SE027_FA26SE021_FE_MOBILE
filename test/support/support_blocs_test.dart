import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/support/domain/support_draft_image.dart';
import 'package:bizconnect_mobile/features/support/domain/support_models.dart';
import 'package:bizconnect_mobile/features/support/domain/support_repository.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_detail_bloc.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_image_bloc.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_list_bloc.dart';

class BlocSupportRepository implements SupportRepository {
  bool failLoad = false, failRecipients = false, failSend = false, failImage = false;
  String role = 'AA';
  SupportStatus status = SupportStatus.inProgress;
  int version = 4, uploads = 0, creates = 0;
  final sends = <({String id, int version, String body, List<String> attachments})>[];

  SupportRequest get request =>
      SupportRequest(id: 'request-a', subject: 'Hỗ trợ', status: status, version: version);

  @override
  Future<SupportPage<SupportRequest>> list(String company, {int page = 1}) async {
    if (failLoad) throw const AppFailure(FailureCategory.network);
    return SupportPage([request], page, 20, 41);
  }

  @override
  Future<List<SupportRecipient>> recipients(String company) async {
    if (failRecipients) throw const AppFailure(FailureCategory.network);
    return [const SupportRecipient('tenant-a', 'Hiệp hội A')];
  }

  @override
  Future<SupportRequest> create(
    String company,
    CreateSupportRequest fields, {
    List<SupportDraftImage> images = const [],
  }) async {
    creates++;
    if (failLoad) throw const AppFailure(FailureCategory.network);
    return request;
  }

  @override
  Future<SupportRequest> detail(String company, String id) async {
    if (failLoad) throw const AppFailure(FailureCategory.network);
    return request;
  }

  @override
  Future<SupportPage<SupportMessage>> messages(String company, String id, {int page = 1}) async =>
      SupportPage(
        [
          const SupportMessage(authorRole: 'SYSTEM'),
          SupportMessage(authorRole: page == 1 ? role : 'BUSINESS', body: 'Nội dung'),
        ],
        page,
        20,
        40,
      );

  @override
  Future<String> uploadImage(String company, String id, SupportDraftImage image) async {
    uploads++;
    return 'attachment-a';
  }

  @override
  Future<void> send(
    String company,
    String id,
    String action,
    String body,
    int version,
    String clientRequestId, {
    List<String> attachmentIds = const [],
  }) async {
    sends.add((id: clientRequestId, version: version, body: body, attachments: attachmentIds));
    if (failSend) throw const AppFailure(FailureCategory.network);
    role = 'BUSINESS';
  }

  @override
  Future<Uint8List> imageBytes(String company, String id, String attachmentId) async {
    if (failImage) throw const AppFailure(FailureCategory.network);
    return Uint8List.fromList([1, 2, 3]);
  }
}

void main() {
  late BlocSupportRepository repository;
  setUp(() => repository = BlocSupportRepository());

  test('support list loads recipients and preserves requested page and total', () async {
    final bloc = SupportListBloc(repository, 'company-a');
    addTearDown(bloc.close);
    await Future.wait([
      bloc.ask(SupportListLoadRequested(page: 2)),
      bloc.ask(SupportListLoadRecipientsRequested()),
    ]);
    expect(bloc.state.items!.single.id, 'request-a');
    expect(bloc.state.page, 2);
    expect(bloc.state.total, 41);
    expect(bloc.state.recipients.single.tenantId, 'tenant-a');
    expect(bloc.state.loading, isFalse);
    expect(bloc.state.loadingRecipients, isFalse);
  });

  test('support recipient failure leaves BizConnect creation available', () async {
    repository.failRecipients = true;
    final bloc = SupportListBloc(repository, 'company-a');
    addTearDown(bloc.close);
    bloc.add(SupportListLoadRecipientsRequested());
    await pumpEventQueue();
    expect(bloc.state.recipientError, contains('Bạn vẫn có thể gửi BizConnect'));
    expect(bloc.state.loadingRecipients, isFalse);
    expect(
      await bloc.ask(
        SupportListCreateRequested(const CreateSupportRequest('Tiêu đề', 'Mô tả', 'PLATFORM'), []),
      ),
      'request-a',
    );
    expect(repository.creates, 1);
  });

  test('support list failure can retry without losing pagination', () async {
    final bloc = SupportListBloc(repository, 'company-a');
    addTearDown(bloc.close);
    bloc.add(SupportListLoadRequested(page: 2));
    await pumpEventQueue();
    repository.failLoad = true;
    bloc.add(SupportListLoadRequested(page: 3));
    await pumpEventQueue();
    expect(bloc.state.error, isNotNull);
    expect(bloc.state.page, 2);
    expect(bloc.state.items, isNotEmpty);
    repository.failLoad = false;
    bloc.add(SupportListLoadRequested(page: 3));
    await pumpEventQueue();
    expect(bloc.state.error, isNull);
    expect(bloc.state.page, 3);
  });

  test('support detail uses newest non-system author even while reading older messages', () async {
    final bloc = SupportDetailBloc(repository, 'company-a', 'request-a');
    addTearDown(bloc.close);
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.canReply, isTrue);
    expect(bloc.state.messages.last.authorRole, 'SYSTEM');
    bloc.add(SupportDetailLoadRequested(page: 2));
    await pumpEventQueue();
    expect(bloc.state.lastAuthor, 'AA');
    expect(bloc.state.canReply, isTrue);
  });

  test('support detail load failure is recoverable', () async {
    repository.failLoad = true;
    final bloc = SupportDetailBloc(repository, 'company-a', 'request-a');
    addTearDown(bloc.close);
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.error, isNotNull);
    expect(bloc.state.loading, isFalse);
    repository.failLoad = false;
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.request!.id, 'request-a');
    expect(bloc.state.error, isNull);
  });

  test('business must wait after its reply and resolved requests cannot be sent', () async {
    repository.role = 'BUSINESS';
    final bloc = SupportDetailBloc(repository, 'company-a', 'request-a');
    addTearDown(bloc.close);
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.canReply, isFalse);
    bloc.add(const SupportDetailSendRequested('Không được gửi'));
    await pumpEventQueue();
    expect(repository.sends, isEmpty);
    repository.role = 'AA';
    repository.status = SupportStatus.resolved;
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.canReply, isFalse);
    bloc.add(const SupportDetailSendRequested('Không mở lại'));
    await pumpEventQueue();
    expect(repository.sends, isEmpty);
  });

  test('successful reply uploads images first, clears drafts and returns to page one', () async {
    final bloc = SupportDetailBloc(repository, 'company-a', 'request-a');
    addTearDown(bloc.close);
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    bloc.add(SupportDetailAddImageRequested(SupportDraftImage('anh.png', Uint8List(12))));
    bloc.add(const SupportDetailSendRequested('  Nội dung  '));
    await pumpEventQueue();
    expect(repository.sends.single.body, 'Nội dung');
    expect(repository.sends.single.attachments, ['attachment-a']);
    expect(repository.uploads, 1);
    expect(bloc.state.images, isEmpty);
    expect(bloc.state.sentCount, 1);
    expect(bloc.state.page, 1);
    expect(bloc.state.canReply, isFalse);
  });

  test('uncertain retry reuses id, original version and uploaded attachment', () async {
    final bloc = SupportDetailBloc(repository, 'company-a', 'request-a');
    addTearDown(bloc.close);
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    bloc.add(SupportDetailAddImageRequested(SupportDraftImage('anh.png', Uint8List(12))));
    repository.failSend = true;
    bloc.add(const SupportDetailSendRequested('Phản hồi'));
    await pumpEventQueue();
    expect(bloc.state.uncertain, isTrue);
    expect(bloc.state.images, hasLength(1));
    repository.version = 9;
    bloc.add(SupportDetailLoadRequested());
    await pumpEventQueue();
    repository.failSend = false;
    bloc.add(const SupportDetailSendRequested('Phản hồi'));
    await pumpEventQueue();
    expect(repository.sends, hasLength(2));
    expect(repository.sends[0].id, repository.sends[1].id);
    expect(repository.sends[1].version, 4);
    expect(repository.uploads, 1);
    expect(bloc.state.uncertain, isFalse);
    expect(bloc.state.images, isEmpty);
  });

  test('support image bloc loads authenticated bytes', () async {
    final bloc = SupportImageBloc(repository, 'company-a', 'request-a', 'attachment-a');
    addTearDown(bloc.close);
    bloc.add(const SupportImageLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.bytes, orderedEquals([1, 2, 3]));
    expect(bloc.state.error, isNull);
  });

  test('support image bloc exposes download errors and permits retry', () async {
    repository.failImage = true;
    final bloc = SupportImageBloc(repository, 'company-a', 'request-a', 'attachment-a');
    addTearDown(bloc.close);
    bloc.add(const SupportImageLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.error, isA<AppFailure>());
    repository.failImage = false;
    bloc.add(const SupportImageLoadRequested());
    await pumpEventQueue();
    expect(bloc.state.error, isNull);
    expect(bloc.state.bytes, isNotNull);
  });
}
