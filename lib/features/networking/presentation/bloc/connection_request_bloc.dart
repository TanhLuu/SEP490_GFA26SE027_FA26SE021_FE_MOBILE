import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../../../core/bloc/command_bloc.dart';

part 'connection_request_event.dart';

class ConnectionRequestBloc extends CommandBloc<ConnectionRequestEvent, Connection> {
  ConnectionRequestBloc(this.repository, this.company) {
    on<ConnectionRespondRequested>(
      (event, emit) => event.settle(
        () => run(emit, () => repository.transition(company, event.connection, event.command)),
      ),
    );
    on<ConnectionRequestSendRequested>(_onSend);
    on<ConnectionRequestResetRequested>(_onReset);
  }
  final NetworkingRepository repository;
  final String company;
  Future<void> _onSend(
    ConnectionRequestSendRequested event,
    Emitter<CommandState<Connection>> emit,
  ) {
    final ConnectionRequestSendRequested(:tenant, :target, :sourceType, :sourceRefId, :reason) =
        event;
    return event.settle(
      () => run(
        emit,
        () => repository.requestConnection(
          company,
          tenantId: tenant,
          targetCompanyId: target,
          sourceType: sourceType,
          sourceRefId: sourceRefId,
          reason: reason,
        ),
      ),
    );
  }

  void _onReset(ConnectionRequestResetRequested event, Emitter<CommandState<Connection>> emit) =>
      emit(const CommandState());
}
