import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../data/company_repository.dart';
import '../bloc/industry_cubit.dart';

Future<Json?> showIndustrySelector(BuildContext context) => showModalBottomSheet<Json>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => BlocProvider(
    create: (_) => IndustryCubit(context.read<CompanyRepository>())..load(''),
    child: const _IndustrySelector(),
  ),
);

class _IndustrySelector extends StatefulWidget {
  const _IndustrySelector();
  @override
  State<_IndustrySelector> createState() => _IndustrySelectorState();
}

class _IndustrySelectorState extends State<_IndustrySelector> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .75,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: BlocBuilder<IndustryCubit, IndustryState>(
        builder: (context, state) {
          final cubit = context.read<IndustryCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Chọn ngành nghề')),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              TextField(
                controller: _search,
                decoration: const InputDecoration(labelText: 'Tên hoặc mã ngành'),
                onSubmitted: (_) => cubit.load(_search.text.trim()),
              ),
              TextButton(
                onPressed: state.busy ? null : () => cubit.load(_search.text.trim()),
                child: const Text('Tìm ngành nghề'),
              ),
              if (state.busy) const LinearProgressIndicator(),
              if (state.failed) const Text('Không tải được danh mục. Bấm tìm để thử lại.'),
              if (!state.busy && !state.failed && state.rows.isEmpty)
                const Text('Không có ngành nghề phù hợp.'),
              Expanded(
                child: ListView(
                  children: [
                    for (final item in state.rows)
                      ListTile(
                        title: Text(textOf(item, 'name')),
                        subtitle: Text(textOf(item, 'code')),
                        enabled: !state.busy && !state.failed,
                        onTap: () => Navigator.pop(context, item),
                      ),
                    if (state.hasMore)
                      TextButton(
                        onPressed: state.busy ? null : () => cubit.load(state.search, more: true),
                        child: const Text('Tải thêm'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
