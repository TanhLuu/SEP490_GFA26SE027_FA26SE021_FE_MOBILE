export 'networking_repository_helpers.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_readers.dart';
import '../../../core/network/realtime_hub.dart';
import '../../community/domain/community_models.dart';
import '../domain/networking_models.dart';
import '../domain/trade_details.dart';
import 'networking_activity_mapping.dart';
import 'networking_repository_helpers.dart';
import '../domain/networking_repository.dart';

export '../domain/networking_repository.dart';

part 'networking_transport.dart';
part 'networking_discovery_api.dart';
part 'networking_recommendation_api.dart';
part 'networking_connection_api.dart';
part 'networking_meeting_api.dart';

class ApiNetworkingRepository
    with
        NetworkingTransport,
        NetworkingDiscoveryApi,
        NetworkingRecommendationApi,
        NetworkingConnectionApi,
        NetworkingMeetingApi
    implements NetworkingRepository {
  ApiNetworkingRepository(this.api, {this.hub});
  @override
  final ApiClient api;
  @override
  /// B2B realtime hub; null keeps every screen on HTTP polling (tests, missing configuration).
  final RealtimeHub? hub;
}
