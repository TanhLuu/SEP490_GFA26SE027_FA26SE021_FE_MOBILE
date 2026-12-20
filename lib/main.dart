import 'dart:async';

import 'features/company/data/business_registration_repository.dart';
import 'features/company/data/verification_repository.dart';
import 'features/support/data/support_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app/app.dart';
import 'app/config/app_config.dart';
import 'app/theme/appearance.dart';
import 'core/auth/access_context.dart';
import 'core/auth/session_gateway.dart';
import 'core/auth/session_token_manager.dart';
import 'core/network/api_client.dart';
import 'core/network/realtime_hub.dart';
import 'core/storage/session_storage.dart';
import 'features/account/data/iam_account_repository.dart';
import 'features/auth/data/iam_auth_repository.dart';
import 'features/community/data/community_repository.dart';
import 'features/company/data/company_repository.dart';
import 'features/membership/data/membership_repository.dart';
import 'features/ai_assistant/data/assistant_repository.dart';
import 'features/event/data/event_repository.dart';
import 'features/networking/data/networking_repository.dart';
import 'features/notification/data/notification_repository.dart';
import 'features/notification/data/native_mobile_push.dart';
import 'features/notification/data/push_device_storage.dart';
import 'features/notification/presentation/bloc/mobile_push_bloc.dart';
import 'features/payment/data/payment_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  if (config == null) {
    runApp(const ConfigurationErrorApp());
    return;
  }

  // Composition root. The token manager refreshes through the same Gateway client it authorizes.
  final api = ApiClient(baseUrl: config.apiGatewayUrl);
  final tokens = SessionTokenManager(
    storage: SecureSessionStorage(),
    refresher: (refreshToken) => IamSessionGateway.refresh(api, refreshToken),
  );
  api.tokens = tokens;
  final community = ApiCommunityRepository(api, sessionKey: () => tokens.cacheScope);
  // Realtime hubs authenticate with the same session and close when it ends.
  final b2bHub = SignalRRealtimeHub(
    gatewayUrl: config.apiGatewayUrl,
    path: HubPaths.b2bMessages,
    tokens: tokens,
  );
  final notificationHub = SignalRRealtimeHub(
    gatewayUrl: config.apiGatewayUrl,
    path: HubPaths.notifications,
    tokens: tokens,
  );
  // Article reads that failed offline go out again when the app returns to the foreground.
  AppLifecycleListener(onResume: () => unawaited(community.sendPendingReads()));
  tokens.cleared.listen((_) {
    community.clearCoverCache();
    community.forgetPendingReads();
    b2bHub.stop();
    notificationHub.stop();
  });

  final notifications = ApiNotificationRepository(api, hub: notificationHub);
  final mobilePush = MobilePushBloc(
    notifications,
    FirebaseNativeMobilePush(),
    const SecurePushDeviceStorage(),
  );
  // The saved light/dark choice is read first so the first frame already has the right colors.
  final appearance = AppearanceController(storage: const FlutterSecureStorage());
  await appearance.load();
  runApp(
    BizConnectApp(
      appearance: appearance,
      authRepository: IamAuthRepository(api),
      accountRepository: IamAccountRepository(api),
      companyRepository: ApiCompanyRepository(api),
      businessRegistrationRepository: ApiBusinessRegistrationRepository(api),
      verificationRepository: ApiVerificationRepository(api),
      supportRepository: ApiSupportRepository(api),
      membershipRepository: ApiMembershipRepository(api),
      paymentRepository: ApiPaymentRepository(api, const SecurePaymentAttemptStore()),
      communityRepository: community,
      eventRepository: ApiEventRepository(api),
      networkingRepository: ApiNetworkingRepository(api, hub: b2bHub),
      assistantRepository: ApiAssistantRepository(api),
      notificationRepository: notifications,
      mobilePush: mobilePush,
      session: IamSessionGateway(api: api, tokens: tokens, access: IamAccessResolver(api)),
    ),
  );
}
