import '../../../../core/bloc/submission_bloc.dart';
import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/auth/access_context.dart';
import '../../domain/company_repository.dart';

part 'company_access_event.dart';

/// Re-runs IAM Company discovery; the Company is never typed in, stored or read from a registration.
class CompanyAccessBloc extends SubmissionBloc<CompanyAccessEvent, ResolvedAccess?> {
  CompanyAccessBloc(this.repository) {
    on<CompanyAccessDiscoverRequested>(_onDiscover);
    on<CompanyAccessCheckRequested>(_onCheck);
  }
  final CompanyRepository repository;
  Future<void> _onDiscover(
    CompanyAccessDiscoverRequested event,
    Emitter<SubmissionState<ResolvedAccess?>> emit,
  ) => run(emit, repository.discoverOwner);
  Future<void> _onCheck(
    CompanyAccessCheckRequested event,
    Emitter<SubmissionState<ResolvedAccess?>> emit,
  ) => event.settle(() async {
    await _onDiscover(const CompanyAccessDiscoverRequested(), emit);
    final failure = state.failure;
    if (failure != null) throw failure;
    return state.result;
  });
}
