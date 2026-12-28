export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_messages.dart';

part 'introduction_action_event.dart';

class IntroductionActionState {
  const IntroductionActionState({this.busy = false, this.error});
  final bool busy;
  final String? error;
}

class IntroductionActionBloc extends Bloc<IntroductionActionEvent, IntroductionActionState> {
  IntroductionActionBloc(this.repository, this.company) : super(const IntroductionActionState()) {
    on<IntroductionActionSendRequested>(_onSend);
    on<IntroductionActionRespondRequested>(
      (event, emit) => event.settle(() => _onRespond(event, emit)),
    );
    on<IntroductionActionConnectRequested>(
      (event, emit) => event.settle(() => _onConnect(event, emit)),
    );
  }
  final NetworkingRepository repository;
  final String company;
  Future<bool> _run(Emitter<IntroductionActionState> emit, Future<void> Function() action) async {
    if (state.busy) return false;
    emit(const IntroductionActionState(busy: true));
    try {
      await action();
      if (!isClosed) emit(const IntroductionActionState());
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(
          IntroductionActionState(
            error: networkingMessage(communityFailure(error), networkingCopy),
          ),
        );
      }
      return false;
    }
  }

  Future<void> _onSend(
    IntroductionActionSendRequested event,
    Emitter<IntroductionActionState> emit,
  ) {
    final IntroductionActionSendRequested(:tenant, :from, :to, :message) = event;
    return event.settle(() async {
      if (from == null || to == null) {
        emit(const IntroductionActionState(error: 'Vui lòng chọn đủ hai doanh nghiệp.'));
        return false;
      }
      if (from.toLowerCase() == to.toLowerCase()) {
        emit(const IntroductionActionState(error: 'Hai doanh nghiệp phải khác nhau.'));
        return false;
      }
      if (from.toLowerCase() == company.toLowerCase() ||
          to.toLowerCase() == company.toLowerCase()) {
        emit(
          const IntroductionActionState(
            error:
                'Không thể tự giới thiệu doanh nghiệp của bạn. Hãy gửi lời mời kết nối trực tiếp.',
          ),
        );
        return false;
      }
      return _run(
        emit,
        () => repository.sendIntroduction(
          company,
          tenantId: tenant,
          fromCompanyId: from,
          toCompanyId: to,
          message: message.trim().isEmpty ? null : message.trim(),
        ),
      );
    });
  }

  Future<void> _onRespond(
    IntroductionActionRespondRequested event,
    Emitter<IntroductionActionState> emit,
  ) async {
    final IntroductionActionRespondRequested(:id, :accept, :onChanged) = event;
    await _run(emit, () async {
      await repository.respondIntroduction(company, id, accept);
      await onChanged();
    });
  }

  Future<void> _onConnect(
    IntroductionActionConnectRequested event,
    Emitter<IntroductionActionState> emit,
  ) async {
    final IntroductionActionConnectRequested(:tenant, :target, :introduction, :onConnected) = event;
    await _run(emit, () async {
      final connection = await repository.requestConnection(
        company,
        tenantId: tenant,
        targetCompanyId: target,
        sourceType: 'INTRODUCTION',
        sourceRefId: introduction,
        reason: event.reason,
      );
      await onConnected(connection);
    });
  }
}
