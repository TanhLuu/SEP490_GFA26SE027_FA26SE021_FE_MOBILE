import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import 'command_cubit.dart';

class ConnectionRequestCubit extends CommandCubit<Connection> {
  ConnectionRequestCubit(this.repository, this.company);
  final NetworkingRepository repository;
  final String company;
  Future<bool> send({
    required String tenant,
    required String target,
    required String sourceType,
    String? sourceRefId,
    String? reason,
  }) => run(
    () => repository.requestConnection(
      company,
      tenantId: tenant,
      targetCompanyId: target,
      sourceType: sourceType,
      sourceRefId: sourceRefId,
      reason: reason,
    ),
  );
  void reset() => emit(const CommandState());
}
