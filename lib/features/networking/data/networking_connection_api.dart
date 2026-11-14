part of 'networking_repository.dart';

mixin NetworkingConnectionApi on NetworkingTransport {
  Future<CommunityPage<Connection>> connections(
    String companyId,
    int page, {
    String? status,
    String? direction,
    String? keyword,
    String? tenantId,
    bool messaging = false,
  }) => _page(
    '${networkingRepositoryCompany(companyId)}/connections',
    page,
    Connection.fromJson,
    query: {
      'status': ?status,
      'direction': ?direction,
      'keyword': ?keyword,
      'tenantId': ?tenantId,
      if (messaging) 'messaging': true,
    },
  );

  Future<List<ConnectionParticipant>> connectionParticipants(
    String companyId,
    String connectionId,
  ) async {
    final rows = await api.get(
      '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}/participants',
      authenticated: true,
    );
    if (rows is! List) throw const AppFailure(FailureCategory.unexpected);
    return rows.map((row) => ConnectionParticipant.fromJson(jsonObject(row))).toList();
  }

  Future<ConnectionDetail> connection(String companyId, String connectionId) async {
    final base =
        '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}';
    final detail = jsonObject(
      await api.get(base, query: {'contextPage': 1, 'contextPageSize': 20}, authenticated: true),
    );
    return ConnectionDetail(
      Connection.fromJson(jsonObject(detail['connection'])),
      contexts: [
        for (final row in jsonRows(jsonObject(detail['contexts'])['items']))
          ConnectionContext.fromJson(row),
      ],
    );
  }

  Future<Connection> requestConnection(
    String companyId, {
    required String tenantId,
    required String targetCompanyId,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  }) async => Connection.fromJson(
    jsonObject(
      await _post('${networkingRepositoryCompany(companyId)}/connections', {
        'targetCompanyId': targetCompanyId,
        'tenantId': tenantId,
        'sourceType': sourceType,
        'sourceRefId': sourceRefId,
        'reason': reason,
      }),
    ),
  );

  /// `accept` / `decline` (recipient, PENDING), `close` (CONNECTED), `block` (PENDING/CONNECTED).
  Future<Connection> transition(
    String companyId,
    Connection connection,
    String command,
  ) async => Connection.fromJson(
    jsonObject(
      await _post(
        '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connection.connectionId)}/$command',
        {'expectedVersion': connection.version},
      ),
    ),
  );

  Future<Conversation?> conversation(String companyId, String connectionId) async {
    try {
      return Conversation.fromJson(
        jsonObject(
          await api.get(
            '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}/conversation',
            authenticated: true,
          ),
        ),
      );
    } on AppFailure catch (failure) {
      if (failure.category == FailureCategory.notFound) return null;
      rethrow;
    }
  }

  Future<Conversation> openConversation(
    String companyId,
    String connectionId,
  ) async => Conversation.fromJson(
    jsonObject(
      await _post(
        '${networkingRepositoryCompany(companyId)}/connections/${networkingRepositoryId(connectionId)}/conversation',
      ),
    ),
  );

  /// Newest first, as returned by the Backend.
  Future<CommunityPage<ChatMessage>> messages(
    String companyId,
    String conversationId, {
    int page = 1,
    int size = 30,
  }) => _page(
    '${networkingRepositoryCompany(companyId)}/conversations/${networkingRepositoryId(conversationId)}/messages',
    page,
    ChatMessage.fromJson,
    pageSize: size,
  );

  Future<void> sendMessage(String companyId, String conversationId, String content) => _post(
    '${networkingRepositoryCompany(companyId)}/conversations/${networkingRepositoryId(conversationId)}/messages',
    {'messageType': 'TEXT', 'content': content},
  );

  Future<void> clearConversationHistory(
    String companyId,
    String conversationId,
    String requestId,
  ) => _post(
    '${networkingRepositoryCompany(companyId)}/conversations/${networkingRepositoryId(conversationId)}/clear-history',
    {'clientRequestId': requestId},
  );

  Future<void> sendMessageFiles(
    String companyId,
    String conversationId,
    String content,
    List<ChatDraftFile> files,
  ) async {
    final form = FormData.fromMap({
      'content': content,
      'files': [for (final file in files) MultipartFile.fromBytes(file.bytes, filename: file.name)],
    });
    await api.upload(
      '${networkingRepositoryCompany(companyId)}/conversations/${networkingRepositoryId(conversationId)}/messages/files',
      form,
    );
  }

  Future<Uint8List> attachment(String companyId, String attachmentId) => api.download(
    '${networkingRepositoryCompany(companyId)}/attachments/${networkingRepositoryId(attachmentId)}/content',
  );

  Future<void> markRead(String companyId, String conversationId, String messageId) => _post(
    '${networkingRepositoryCompany(companyId)}/conversations/${networkingRepositoryId(conversationId)}/messages/${networkingRepositoryId(messageId)}/read',
  );
}
