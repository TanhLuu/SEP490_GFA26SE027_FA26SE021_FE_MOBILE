part of 'networking_repository.dart';

mixin NetworkingTransport {
  ApiClient get api;
  RealtimeHub? get hub;

  Stream<bool>? get realtimeConnection => hub?.connection;

  /// New messages in [conversationId] (metadata only; re-read through [messages]).
  /// Resolves null when realtime is unavailable.
  Future<RealtimeSubscription?> watchConversation(
    String conversationId,
    void Function() onMessage,
  ) async => await hub?.listen(
    'MessageSent',
    (payload) {
      if ('${payload['conversationId']}'.toLowerCase() == conversationId.toLowerCase()) onMessage();
    },
    join: HubCall('Subscribe', [conversationId]),
    leave: HubCall('Unsubscribe', [conversationId]),
  );

  /// New AI partner suggestions for the owner's Company.
  Future<RealtimeSubscription?> watchRecommendations(
    String companyId,
    void Function() onUpdated,
  ) async => await hub?.listen(
    'RecommendationsUpdated',
    (_) => onUpdated(),
    join: HubCall('SubscribeRecommendations', [companyId]),
    leave: HubCall('UnsubscribeRecommendations', [companyId]),
  );

  Future<CommunityPage<T>> _page<T>(
    String path,
    int page,
    T Function(Map<String, dynamic>) item, {
    Map<String, Object?> query = const {},
    int pageSize = 20,
  }) async => CommunityPage.fromJson(
    await api.get(path, query: {'page': page, 'pageSize': pageSize, ...query}, authenticated: true),
    item,
  );

  Future<dynamic> _post(String path, [Object? body]) =>
      api.post(path, body: body ?? const {}, authenticated: true, replayOnUnauthorized: false);

  String? _keyword(String keyword) => keyword.trim().isEmpty ? null : keyword.trim();
}
