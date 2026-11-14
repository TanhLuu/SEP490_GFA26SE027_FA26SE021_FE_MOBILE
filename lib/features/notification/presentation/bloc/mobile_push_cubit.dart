import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/native_mobile_push.dart';
import '../../domain/notification_repository.dart';
import '../../domain/push_device_storage.dart';
import '../../domain/notification_models.dart';

enum MobilePushStatus { unavailable, off, enabling, enabled, denied, failed }

class MobilePushCubit extends Cubit<MobilePushStatus> {
  MobilePushCubit(this.repository, this.native, this.storage)
    : super(MobilePushStatus.unavailable) {
    _subscriptions.add(
      native.registered.listen(
        (fid) => _queue(() => _register(fid)),
        onError: (_) {
          if (!isClosed) emit(MobilePushStatus.failed);
        },
      ),
    );
    _subscriptions.add(
      native.arrived.listen((_) {
        if (_account != null) repository.refreshFromPush();
      }),
    );
    _subscriptions.add(
      native.opened.listen((id) {
        _pendingTap = id;
        _queue(_openPending);
      }),
    );
  }
  final NotificationRepository repository;
  final NativeMobilePush native;
  final PushDeviceStorage storage;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final _opens = StreamController<InAppNotification?>.broadcast();
  Stream<InAppNotification?> get opens => _opens.stream;
  String? _account;
  String? _pendingTap;
  Future<void> _operations = Future.value();
  Future<void> _queue(Future<void> Function() action) {
    return _operations = _operations
        .then((_) async {
          if (!isClosed) await action();
        })
        .catchError((Object _) {
          if (!isClosed && _account != null) emit(MobilePushStatus.failed);
        });
  }

  Future<void> bind(String account) {
    if (_account == account) return Future.value();
    _account = account;
    return _queue(() async {
      if (!await native.initialize() || !await repository.pushAvailable()) {
        emit(MobilePushStatus.unavailable);
        return;
      }
      if (_account != account) return;
      final previous = await storage.binding();
      if (previous != null && previous.accountId != account) {
        await native.unregister();
        await storage.saveBinding(null);
      }
      final permission = await native.permission();
      if (await storage.optedIn() && permission == PushPermission.allowed) {
        emit(MobilePushStatus.enabling);
        await native.register();
      } else {
        // Permission is requested only after the user taps the inbox control.
        emit(permission == PushPermission.denied ? MobilePushStatus.denied : MobilePushStatus.off);
      }
      await _openPending();
    });
  }

  Future<void> enable() => _queue(() async {
    if (_account == null || state == MobilePushStatus.unavailable) return;
    emit(MobilePushStatus.enabling);
    if (await native.permission(request: true) != PushPermission.allowed) {
      await storage.setOptedIn(false);
      emit(MobilePushStatus.denied);
      return;
    }
    await storage.setOptedIn(true);
    await native.register();
  });

  Future<void> _register(String fid) async {
    final account = _account;
    if (account == null ||
        !await storage.optedIn() ||
        await native.permission() != PushPermission.allowed) {
      return;
    }
    final old = await storage.binding();
    final id = await repository.registerPush(
      fid,
      previousDeviceId: old?.accountId == account ? old?.deviceId : null,
    );
    if (_account != account) return;
    await storage.saveBinding(PushDeviceBinding(account, id));
    emit(MobilePushStatus.enabled);
  }

  Future<void> disable() => _queue(() async {
    await storage.setOptedIn(false);
    await _removeBinding(revoke: true);
    if (!isClosed) emit(MobilePushStatus.off);
  });

  /// Called before IAM logout; unregistering cannot prevent local sign-out.
  Future<void> beforeSignOut({bool allDevices = false}) async {
    final account = _account;
    _account = null;
    _pendingTap = null;
    await _queue(() async {
      final binding = await storage.binding();
      try {
        if (allDevices && account != null) {
          await repository.revokeAllPush();
        } else if (binding != null && binding.accountId == account) {
          await repository.revokePush(binding.deviceId);
        }
      } catch (_) {
        /* Native unregister is the fallback if Notification/IAM/Gateway is unreachable. */
      } finally {
        await _removeBinding(revoke: false);
        emit(MobilePushStatus.unavailable);
      }
    });
  }

  /// The session is already invalid; never try its bearer token again.
  Future<void> signedOut() {
    if (_account == null) return Future.value();
    _account = null;
    _pendingTap = null;
    return _queue(() async {
      await _removeBinding(revoke: false);
      emit(MobilePushStatus.unavailable);
    });
  }

  Future<void> _removeBinding({required bool revoke}) async {
    final binding = await storage.binding();
    try {
      if (revoke && binding != null && binding.accountId == _account) {
        await repository.revokePush(binding.deviceId);
      }
    } finally {
      try {
        await native.unregister();
      } finally {
        await storage.saveBinding(null);
      }
    }
  }

  Future<void> _openPending() async {
    final id = _pendingTap;
    final account = _account;
    if (id == null || account == null) return;
    _pendingTap = null;
    if (id.isEmpty) {
      _opens.add(null);
      return;
    }
    try {
      final notification = await repository.get(id);
      if (_account != account) return;
      try {
        await repository.markRead(id);
      } catch (_) {
        /* Opening does not depend on read acknowledgement. */
      }
      if (_account == account) _opens.add(notification);
    } catch (_) {
      /* A foreign, deleted or unavailable notification cannot authorize a deep link. */
    }
  }

  Future<void> resume() => _queue(() async {
    if (_account == null || state == MobilePushStatus.unavailable) return;
    final permission = await native.permission();
    if (permission != PushPermission.allowed) {
      await _removeBinding(revoke: true);
      emit(MobilePushStatus.denied);
    } else if (await storage.optedIn()) {
      await native.register();
    }
  });
  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _operations;
    await native.dispose();
    await _opens.close();
    return super.close();
  }
}
