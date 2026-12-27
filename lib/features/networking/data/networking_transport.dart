part of 'networking_repository.dart';

mixin NetworkingTransport {
  ApiClient get api;
  RealtimeHub? get hub;

  /// New messages in [conversationId] (metadata only; re-read through [messages]).
  /// Null when realtime is not configured.
  RealtimeSubscription? watchConversation(
    String conversationId,
    void Function() onMessage, {
    required void Function(bool live) onLive,
  }) => hub?.listen(
    const ['MessageSent'],
    (payload) {
      if ('${payload['conversationId']}'.toLowerCase() == conversationId.toLowerCase()) onMessage();
    },
    join: HubCall('Subscribe', [conversationId]),
    leave: HubCall('Unsubscribe', [conversationId]),
    onLive: onLive,
  );

  /// New AI partner suggestions for the owner's Company.
  RealtimeSubscription? watchRecommendations(String companyId, void Function() onUpdated) =>
      hub?.listen(
        const ['RecommendationsUpdated'],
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
