import '../../domain/networking_repository.dart';
import '../../domain/networking_models.dart';
import 'command_cubit.dart';

class PostEditorCubit extends CommandCubit<BusinessNeed> {
  PostEditorCubit(this.repository, this.company);
  final NetworkingRepository repository;
  final String company;
  Future<bool> save(String? post, Map<String, Object?> input) =>
      run(() => repository.savePost(company, post, input));
  Future<bool> transition(BusinessNeed post, String action) => run(
    () => action == 'renew-display'
        ? repository.changePostExpiry(company, post)
        : repository.transitionPost(company, post, action),
  );
}
