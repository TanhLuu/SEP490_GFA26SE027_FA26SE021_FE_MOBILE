import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../domain/networking_messages.dart';

class IntroductionActionState {
  const IntroductionActionState({this.busy = false, this.error});
  final bool busy;
  final String? error;
}

class IntroductionActionCubit extends Cubit<IntroductionActionState> {
  IntroductionActionCubit(this.repository, this.company) : super(const IntroductionActionState());
  final NetworkingRepository repository;
  final String company;
  Future<bool> _run(Future<void> Function() action) async {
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

  Future<bool> send(String tenant, String? from, String? to, String message) async {
    if (from == null || to == null) {
      emit(const IntroductionActionState(error: 'Chọn đủ hai doanh nghiệp.'));
      return false;
    }
    if (from.toLowerCase() == to.toLowerCase()) {
      emit(const IntroductionActionState(error: 'Hai doanh nghiệp phải khác nhau.'));
      return false;
    }
    return _run(
      () => repository.sendIntroduction(
        company,
        tenantId: tenant,
        fromCompanyId: from,
        toCompanyId: to,
        message: message.trim().isEmpty ? null : message.trim(),
      ),
    );
  }

  Future<void> respond(String id, bool accept, {required Future<void> Function() onChanged}) async {
    await _run(() async {
      await repository.respondIntroduction(company, id, accept);
      await onChanged();
    });
  }

  Future<void> connect(
    String tenant,
    String target,
    String introduction, {
    required Future<void> Function(Connection) onConnected,
  }) async {
    await _run(() async {
      final connection = await repository.requestConnection(
        company,
        tenantId: tenant,
        targetCompanyId: target,
        sourceType: 'INTRODUCTION',
        sourceRefId: introduction,
      );
      await onConnected(connection);
    });
  }
}
