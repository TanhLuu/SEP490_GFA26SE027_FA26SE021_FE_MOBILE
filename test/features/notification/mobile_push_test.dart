import 'dart:async';
import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/core/network/api_client.dart';
import 'package:bizconnect_mobile/features/notification/data/native_mobile_push.dart';
import 'package:bizconnect_mobile/features/notification/data/notification_repository.dart';
import 'package:bizconnect_mobile/features/notification/data/push_device_storage.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/mobile_push_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 15));

void main() {
  test(
    'missing Firebase configuration leaves the inbox usable without registering a device',
    () async {
      final f = Fixture()..native.ready = false;
      await f.cubit.bind('account-a');
      expect(f.cubit.state, MobilePushStatus.unavailable);
      expect(f.repository.registrations, isEmpty);
      expect(f.native.permissionRequests, 0);
      await f.close();
    },
  );
  test('first login waits for explicit user consent; denial creates no device record', () async {
    final f = Fixture();
    await f.cubit.bind('account-a');
    expect(f.cubit.state, MobilePushStatus.off);
    expect(f.native.registerCalls, 0);
    f.native.authorization = PushPermission.denied;
    await f.cubit.enable();
    expect(f.cubit.state, MobilePushStatus.denied);
    expect(f.native.permissionRequests, 1);
    expect(f.repository.registrations, isEmpty);
    await f.close();
  });
  test(
    'permission opt-in registers the FID, and rotation retires the previous own device',
    () async {
      final f = Fixture();
      await f.cubit.bind('account-a');
      await f.cubit.enable();
      await settle();
      expect(f.cubit.state, MobilePushStatus.enabled);
      expect(f.repository.registrations.single, ('synthetic-fid', null));
      f.native.registrations.add('rotated-fid');
      await settle();
      expect(f.repository.registrations.last, ('rotated-fid', 'device-1'));
      expect((await f.storage.binding())?.deviceId, 'device-2');
      await f.close();
    },
  );
  test('device sharing does not reuse another accounts server device identifier', () async {
    final f = Fixture();
    f.storage.current = const PushDeviceBinding('old-account', 'old-device');
    f.storage.optIn = true;
    await f.cubit.bind('new-account');
    await settle();
    expect(f.native.unregisterCalls, 1);
    expect(f.repository.registrations.single.$2, isNull);
    expect(f.storage.current?.accountId, 'new-account');
    await f.close();
  });
  test('turning push off revokes the binding and unregisters native FCM', () async {
    final f = Fixture()..storage.optIn = true;
    await f.cubit.bind('account-a');
    await settle();
    await f.cubit.disable();
    expect(f.repository.revocations, ['device-1']);
    expect(f.native.unregisterCalls, 1);
    expect(f.storage.current, isNull);
    expect(f.storage.optIn, isFalse);
    expect(f.cubit.state, MobilePushStatus.off);
    await f.close();
  });
  test('logout still removes the native registration when the backend is offline', () async {
    final f = Fixture()..storage.optIn = true;
    await f.cubit.bind('account-a');
    await settle();
    f.repository.revokeFails = true;
    await f.cubit.beforeSignOut();
    expect(f.native.unregisterCalls, 1);
    expect(f.storage.current, isNull);
    expect(f.cubit.state, MobilePushStatus.unavailable);
    f.native.registrations.add('late-fid');
    await settle();
    expect(f.repository.registrations, hasLength(1));
    await f.close();
  });
  test('logout all revokes all own device registrations', () async {
    final f = Fixture()..storage.optIn = true;
    await f.cubit.bind('account-a');
    await settle();
    await f.cubit.beforeSignOut(allDevices: true);
    expect(f.repository.revokeAllCalls, 1);
    expect(f.native.unregisterCalls, 1);
    await f.close();
  });
  test('foreground FCM refreshes the inbox without creating another navigation or popup', () async {
    final f = Fixture();
    await f.cubit.bind('account-a');
    var refreshes = 0;
    final changes = f.repository.changes.listen((_) => refreshes++);
    final opens = <InAppNotification?>[];
    final clicks = f.cubit.opens.listen(opens.add);
    f.native.foreground.add(null);
    await settle();
    expect(refreshes, 1);
    expect(opens, isEmpty);
    await changes.cancel();
    await clicks.cancel();
    await f.close();
  });
  test('notification clicks load the signed-in recipients view before opening a page', () async {
    final f = Fixture();
    await f.cubit.bind('account-a');
    final opened = <InAppNotification?>[];
    final subscription = f.cubit.opens.listen(opened.add);
    f.native.clicks.add('owned-notification');
    await settle();
    expect(f.repository.getCalls, ['owned-notification']);
    expect(opened.single?.id, 'owned-notification');
    expect(f.repository.reads, ['owned-notification']);
    f.repository.foreign = true;
    f.native.clicks.add('foreign-notification');
    await settle();
    expect(opened, hasLength(1));
    expect(f.repository.reads, hasLength(1));
    await subscription.cancel();
    await f.close();
  });
  test('permission removed in Android settings revokes the server binding on resume', () async {
    final f = Fixture()..storage.optIn = true;
    await f.cubit.bind('account-a');
    await settle();
    f.native.authorization = PushPermission.denied;
    await f.cubit.resume();
    expect(f.repository.revocations, ['device-1']);
    expect(f.cubit.state, MobilePushStatus.denied);
    await f.close();
  });
}

class Fixture {
  final repository = FakeNotifications();
  final native = FakeNative();
  final storage = MemoryPushStorage();
  late final cubit = MobilePushCubit(repository, native, storage);
  Future<void> close() => cubit.close();
}

class FakeNotifications extends NotificationRepository {
  FakeNotifications() : super(ApiClient(baseUrl: 'https://gateway.invalid'));
  final registrations = <(String, String?)>[];
  final revocations = <String>[];
  final getCalls = <String>[];
  final reads = <String>[];
  var revokeAllCalls = 0;
  var revokeFails = false;
  var foreign = false;
  @override
  Future<bool> pushAvailable() async => true;
  @override
  Future<String> registerPush(String fid, {String? previousDeviceId}) async {
    registrations.add((fid, previousDeviceId));
    return 'device-${registrations.length}';
  }

  @override
  Future<void> revokePush(String id) async {
    revocations.add(id);
    if (revokeFails) throw const AppFailure(FailureCategory.network);
  }

  @override
  Future<void> revokeAllPush() async {
    revokeAllCalls++;
  }

  @override
  Future<InAppNotification> get(String id) async {
    getCalls.add(id);
    if (foreign) throw const AppFailure(FailureCategory.notFound);
    return InAppNotification(
      id: id,
      topicCode: 'SURVEY_OPENED',
      title: 'Khảo sát',
      body: 'Thông báo',
      createdAt: DateTime.utc(2026, 10, 15),
    );
  }

  @override
  Future<void> markRead(String id) async {
    reads.add(id);
  }
}

class FakeNative implements NativeMobilePush {
  var ready = true;
  var authorization = PushPermission.allowed;
  var permissionRequests = 0;
  var registerCalls = 0;
  var unregisterCalls = 0;
  final registrations = StreamController<String>.broadcast();
  final clicks = StreamController<String>.broadcast();
  final foreground = StreamController<void>.broadcast();
  @override
  Stream<String> get registered => registrations.stream;
  @override
  Stream<String> get opened => clicks.stream;
  @override
  Stream<void> get arrived => foreground.stream;
  @override
  Future<bool> initialize() async => ready;
  @override
  Future<PushPermission> permission({bool request = false}) async {
    if (request) permissionRequests++;
    return authorization;
  }

  @override
  Future<void> register() async {
    registerCalls++;
    registrations.add('synthetic-fid');
  }

  @override
  Future<void> unregister() async {
    unregisterCalls++;
  }

  @override
  Future<void> dispose() async {
    await registrations.close();
    await clicks.close();
    await foreground.close();
  }
}

class MemoryPushStorage implements PushDeviceStorage {
  bool optIn = false;
  PushDeviceBinding? current;
  @override
  Future<bool> optedIn() async => optIn;
  @override
  Future<void> setOptedIn(bool value) async {
    optIn = value;
  }

  @override
  Future<PushDeviceBinding?> binding() async => current;
  @override
  Future<void> saveBinding(PushDeviceBinding? value) async {
    current = value;
  }
}
