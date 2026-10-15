import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/network/request_id.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';

class _ExplanationState {
  const _ExplanationState({this.text, this.failure, this.busy = false});
  final String? text;
  final AppFailure? failure;
  final bool busy;
}

class _ExplanationCubit extends Cubit<_ExplanationState> {
  _ExplanationCubit(this.repository, this.company, this.need, this.tenant, this.partner)
    : super(const _ExplanationState());
  final NetworkingRepository repository;
  final String company, need, tenant, partner;
  final String requestId = newClientRequestId();
  Future<void> load() async {
    if (state.busy) return;
    emit(const _ExplanationState(busy: true));
    try {
      final text = await repository.explainRecommendation(
        company,
        need,
        tenant,
        partner,
        requestId,
      );
      if (!isClosed) emit(_ExplanationState(text: text));
    } catch (error) {
      if (!isClosed) {
        emit(
          _ExplanationState(
            failure: error is AppFailure ? error : const AppFailure(FailureCategory.unexpected),
          ),
        );
      }
    }
  }
}

class RecommendationExplanationButton extends StatelessWidget {
  const RecommendationExplanationButton({
    super.key,
    required this.company,
    required this.need,
    required this.tenant,
    required this.partner,
  });
  final String company, need, tenant, partner;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Giải thích gợi ý bằng AI',
    icon: const Icon(Icons.auto_awesome_outlined),
    onPressed: () {
      final repository = context.read<NetworkingRepository>();
      showDialog<void>(
        context: context,
        builder: (_) => BlocProvider(
          create: (_) => _ExplanationCubit(repository, company, need, tenant, partner)..load(),
          child: BlocBuilder<_ExplanationCubit, _ExplanationState>(
            builder: (context, state) => AlertDialog(
              title: const Text('Vì sao đối tác này được gợi ý?'),
              content: SingleChildScrollView(
                child: Text(
                  state.busy
                      ? 'Đang phân tích…'
                      : state.failure != null
                      ? networkingMessage(state.failure!)
                      : state.text ?? '',
                ),
              ),
              actions: [
                if (state.failure != null)
                  TextButton(
                    onPressed: context.read<_ExplanationCubit>().load,
                    child: const Text('Thử lại'),
                  ),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng')),
              ],
            ),
          ),
        ),
      );
    },
  );
}
