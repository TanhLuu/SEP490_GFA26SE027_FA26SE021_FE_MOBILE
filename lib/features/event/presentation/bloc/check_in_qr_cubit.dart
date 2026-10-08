import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../data/event_repository.dart';
import '../../domain/event_models.dart';

final class CheckInQrState {
  const CheckInQrState({this.token, this.loading = false, this.failure, this.unusable = false});

  /// Held in memory for this screen only; dropped when the cubit closes.
  final CheckInToken? token;
  final bool loading;
  final AppFailure? failure;

  /// The Backend answered but the code is malformed or already expired: nothing is shown.
  final bool unusable;
}

/// The Business Owner's own event check-in QR (participant surface only; scanning and manual
/// check-in are staff actions that do not exist on Mobile).
class CheckInQrCubit extends Cubit<CheckInQrState> {
  CheckInQrCubit(this._repository, this._tenantId, this._eventId, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const CheckInQrState());
  final EventRepository _repository;
  final String _tenantId;
  final String _eventId;
  final DateTime Function() _clock;

  Future<void> issue() async {
    if (state.loading) return;
    emit(CheckInQrState(token: state.token, loading: true));
    try {
      final token = await _repository.issueCheckInToken(_tenantId, _eventId);
      if (isClosed) return;
      emit(
        token.usableAt(_clock())
            ? CheckInQrState(token: token)
            : const CheckInQrState(unusable: true),
      );
    } catch (error) {
      // Never keep showing an earlier code after a failed issuance.
      if (!isClosed) emit(CheckInQrState(failure: communityFailure(error)));
    }
  }
}
