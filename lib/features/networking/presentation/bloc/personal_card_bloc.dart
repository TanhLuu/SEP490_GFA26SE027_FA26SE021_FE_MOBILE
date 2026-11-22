import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

part 'personal_card_event.dart';

final class PersonalCardState {
  const PersonalCardState({this.card, this.busy = false, this.failure});
  final PersonalBusinessCardData? card;
  final bool busy;
  final AppFailure? failure;
}

class PersonalCardBloc extends Bloc<PersonalCardEvent, PersonalCardState> {
  PersonalCardBloc(this._repository, this._companyId) : super(const PersonalCardState()) {
    on<PersonalCardLoadRequested>(_onLoad);
  }
  final NetworkingRepository _repository;
  final String _companyId;
  Future<void> _onLoad(PersonalCardLoadRequested event, Emitter<PersonalCardState> emit) async {
    if (state.busy) return;
    emit(PersonalCardState(card: state.card, busy: true));
    try {
      final card = await _repository.personalCard(_companyId);
      if (!isClosed) emit(PersonalCardState(card: card));
    } catch (error) {
      if (!isClosed) emit(PersonalCardState(failure: communityFailure(error)));
    }
  }
}
