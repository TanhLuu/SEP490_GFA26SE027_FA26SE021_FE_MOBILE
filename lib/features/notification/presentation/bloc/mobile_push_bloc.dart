import '../../../../core/bloc/bloc_reply.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/native_mobile_push.dart';
import '../../domain/notification_repository.dart';
import '../../domain/push_device_storage.dart';
import '../../domain/notification_models.dart';

export '../../../../core/bloc/bloc_reply.dart';

part 'mobile_push_event.dart';

enum MobilePushStatus { unavailable, off, enabling, enabled, denied, failed }

class MobilePushBloc extends Bloc<MobilePushEvent, MobilePushStatus> {
  MobilePushBloc(this.repository, this.native, this.storage) : super(MobilePushStatus.unavailable) {
    on<MobilePushBindRequested>(_onBind);
    on<MobilePushEnableRequested>(_onEnable);
    on<MobilePushDisableRequested>(_onDisable);
    on<MobilePushBeforeSignOutRequested>(
      (event, emit) => event.settle(() => _onBeforeSignOut(event, emit)),
    );
    on<MobilePushSignedOutRequested>(_onSignedOut);
    on<MobilePushResumeRequested>(_onResume);
    on<_DeviceRegistered>((event, emit) => _queue(emit, () => _register(emit, event.fid)));
    on<_RegistrationFailed>((event, emit) => emit(MobilePushStatus.failed));
    on<_NotificationTapped>((event, emit) => _queue(emit, _openPending));
    _subscriptions.add(
      native.registered.listen(
        (fid) => add(_DeviceRegistered(fid)),
        onError: (_) {
          if (!isClosed) add(const _RegistrationFailed());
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
        add(const _NotificationTapped());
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
  Future<void> _queue(Emitter<MobilePushStatus> emit, Future<void> Function() action) {
    return _operations = _operations
        .then((_) async {
          if (!isClosed) await action();
        })
        .catchError((Object _) {
          if (!isClosed && _account != null) emit(MobilePushStatus.failed);
        });
  }

  Future<void> _onBind(MobilePushBindRequested event, Emitter<MobilePushStatus> emit) {
    final MobilePushBindRequested(:account) = event;
    if (_account == account) return Future.value();
    _account = account;
    return _queue(emit, () async {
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
      var permission = await native.permission();
      var wanted = await storage.optedIn();
      if (wanted == null) {
        // Notifications start on: the first sign-in on this phone shows Android's question, once.
        permission = await native.permission(request: true);
        await storage.setOptedIn(wanted = true);
      }
      if (_account != account) return;
      if (wanted && permission == PushPermission.allowed) {
        emit(MobilePushStatus.enabling);
        await native.register();
      } else {
        emit(permission == PushPermission.denied ? MobilePushStatus.denied : MobilePushStatus.off);
      }
      await _openPending();
    });
  }

  Future<void> _onEnable(MobilePushEnableRequested event, Emitter<MobilePushStatus> emit) =>
      _queue(emit, () async {
        if (_account == null || state == MobilePushStatus.unavailable) return;
        emit(MobilePushStatus.enabling);
        // Kept even when Android refuses: allowing it later in the system settings is then enough.
        await storage.setOptedIn(true);
        if (await native.permission(request: true) != PushPermission.allowed) {
          emit(MobilePushStatus.denied);
          return;
        }
        await native.register();
      });

  Future<void> _register(Emitter<MobilePushStatus> emit, String fid) async {
    final account = _account;
    if (account == null ||
        await storage.optedIn() != true ||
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

  Future<void> _onDisable(MobilePushDisableRequested event, Emitter<MobilePushStatus> emit) =>
      _queue(emit, () async {
        await storage.setOptedIn(false);
        await _removeBinding(revoke: true);
        if (!isClosed) emit(MobilePushStatus.off);
      });

  Future<void> _onBeforeSignOut(
    MobilePushBeforeSignOutRequested event,
    Emitter<MobilePushStatus> emit,
  ) async {
    final MobilePushBeforeSignOutRequested(:allDevices) = event;
    final account = _account;
    _account = null;
    _pendingTap = null;
    await _queue(emit, () async {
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

  Future<void> _onSignedOut(MobilePushSignedOutRequested event, Emitter<MobilePushStatus> emit) {
    if (_account == null) return Future.value();
    _account = null;
    _pendingTap = null;
    return _queue(emit, () async {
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

  Future<void> _onResume(MobilePushResumeRequested event, Emitter<MobilePushStatus> emit) =>
      _queue(emit, () async {
        if (_account == null || state == MobilePushStatus.unavailable) return;
        final permission = await native.permission();
        if (permission != PushPermission.allowed) {
          await _removeBinding(revoke: true);
          emit(MobilePushStatus.denied);
        } else if (await storage.optedIn() == true) {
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
