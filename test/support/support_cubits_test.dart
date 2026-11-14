import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/support/domain/support_draft_image.dart';
import 'package:bizconnect_mobile/features/support/domain/support_models.dart';
import 'package:bizconnect_mobile/features/support/domain/support_repository.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_detail_cubit.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_image_cubit.dart';
import 'package:bizconnect_mobile/features/support/presentation/bloc/support_list_cubit.dart';

class CubitSupportRepository implements SupportRepository {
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
  late CubitSupportRepository repository;
  setUp(() => repository = CubitSupportRepository());

  test('support list loads recipients and preserves requested page and total', () async {
    final cubit = SupportListCubit(repository, 'company-a');
    addTearDown(cubit.close);
    await Future.wait([cubit.load(page: 2), cubit.loadRecipients()]);
    expect(cubit.state.items!.single.id, 'request-a');
    expect(cubit.state.page, 2);
    expect(cubit.state.total, 41);
    expect(cubit.state.recipients.single.tenantId, 'tenant-a');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.loadingRecipients, isFalse);
  });

  test('support recipient failure leaves BizConnect creation available', () async {
    repository.failRecipients = true;
    final cubit = SupportListCubit(repository, 'company-a');
    addTearDown(cubit.close);
    await cubit.loadRecipients();
    expect(cubit.state.recipientError, contains('Bạn vẫn có thể gửi BizConnect'));
    expect(cubit.state.loadingRecipients, isFalse);
    expect(
      await cubit.create(const CreateSupportRequest('Tiêu đề', 'Mô tả', 'PLATFORM'), []),
      'request-a',
    );
    expect(repository.creates, 1);
  });

  test('support list failure can retry without losing pagination', () async {
    final cubit = SupportListCubit(repository, 'company-a');
    addTearDown(cubit.close);
    await cubit.load(page: 2);
    repository.failLoad = true;
    await cubit.load(page: 3);
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.page, 2);
    expect(cubit.state.items, isNotEmpty);
    repository.failLoad = false;
    await cubit.load(page: 3);
    expect(cubit.state.error, isNull);
    expect(cubit.state.page, 3);
  });

  test('support detail uses newest non-system author even while reading older messages', () async {
    final cubit = SupportDetailCubit(repository, 'company-a', 'request-a');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.canReply, isTrue);
    expect(cubit.state.messages.last.authorRole, 'SYSTEM');
    await cubit.load(page: 2);
    expect(cubit.state.lastAuthor, 'AA');
    expect(cubit.state.canReply, isTrue);
  });

  test('support detail load failure is recoverable', () async {
    repository.failLoad = true;
    final cubit = SupportDetailCubit(repository, 'company-a', 'request-a');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.loading, isFalse);
    repository.failLoad = false;
    await cubit.load();
    expect(cubit.state.request!.id, 'request-a');
    expect(cubit.state.error, isNull);
  });

  test('business must wait after its reply and resolved requests cannot be sent', () async {
    repository.role = 'BUSINESS';
    final cubit = SupportDetailCubit(repository, 'company-a', 'request-a');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.canReply, isFalse);
    await cubit.send('Không được gửi');
    expect(repository.sends, isEmpty);
    repository.role = 'AA';
    repository.status = SupportStatus.resolved;
    await cubit.load();
    expect(cubit.state.canReply, isFalse);
    await cubit.send('Không mở lại');
    expect(repository.sends, isEmpty);
  });

  test('successful reply uploads images first, clears drafts and returns to page one', () async {
    final cubit = SupportDetailCubit(repository, 'company-a', 'request-a');
    addTearDown(cubit.close);
    await cubit.load();
    cubit.addImage(SupportDraftImage('anh.png', Uint8List(12)));
    await cubit.send('  Nội dung  ');
    expect(repository.sends.single.body, 'Nội dung');
    expect(repository.sends.single.attachments, ['attachment-a']);
    expect(repository.uploads, 1);
    expect(cubit.state.images, isEmpty);
    expect(cubit.state.sentCount, 1);
    expect(cubit.state.page, 1);
    expect(cubit.state.canReply, isFalse);
  });

  test('uncertain retry reuses id, original version and uploaded attachment', () async {
    final cubit = SupportDetailCubit(repository, 'company-a', 'request-a');
    addTearDown(cubit.close);
    await cubit.load();
    cubit.addImage(SupportDraftImage('anh.png', Uint8List(12)));
    repository.failSend = true;
    await cubit.send('Phản hồi');
    expect(cubit.state.uncertain, isTrue);
    expect(cubit.state.images, hasLength(1));
    repository.version = 9;
    await cubit.load();
    repository.failSend = false;
    await cubit.send('Phản hồi');
    expect(repository.sends, hasLength(2));
    expect(repository.sends[0].id, repository.sends[1].id);
    expect(repository.sends[1].version, 4);
    expect(repository.uploads, 1);
    expect(cubit.state.uncertain, isFalse);
    expect(cubit.state.images, isEmpty);
  });

  test('support image cubit loads authenticated bytes', () async {
    final cubit = SupportImageCubit(repository, 'company-a', 'request-a', 'attachment-a');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.bytes, orderedEquals([1, 2, 3]));
    expect(cubit.state.error, isNull);
  });

  test('support image cubit exposes download errors and permits retry', () async {
    repository.failImage = true;
    final cubit = SupportImageCubit(repository, 'company-a', 'request-a', 'attachment-a');
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.error, isA<AppFailure>());
    repository.failImage = false;
    await cubit.load();
    expect(cubit.state.error, isNull);
    expect(cubit.state.bytes, isNotNull);
  });
}
