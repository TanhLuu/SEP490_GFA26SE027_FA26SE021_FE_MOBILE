import '../../domain/company_industry.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/company_repository.dart';

final class IndustryState {
  const IndustryState({
    this.rows = const [],
    this.page = 0,
    this.search = '',
    this.busy = false,
    this.failed = false,
  });
  final List<CompanyIndustry> rows;
  final int page;
  final String search;
  final bool busy, failed;
  bool get hasMore => rows.isNotEmpty && rows.length >= page * 20;
}

class IndustryCubit extends Cubit<IndustryState> {
  IndustryCubit(this.repository) : super(const IndustryState());
  final CompanyRepository repository;
  Future<void> load(String search, {bool more = false}) async {
    if (state.busy) return;
    final old = state;
    final page = more ? old.page + 1 : 1;
    emit(IndustryState(rows: old.rows, page: old.page, search: search, busy: true));
    try {
      final rows = await repository.industryCatalog(page, search);
      if (!isClosed) {
        emit(IndustryState(rows: more ? [...old.rows, ...rows] : rows, page: page, search: search));
      }
    } catch (_) {
      if (!isClosed) {
        emit(IndustryState(rows: old.rows, page: old.page, search: old.search, failed: true));
      }
    }
  }
}
