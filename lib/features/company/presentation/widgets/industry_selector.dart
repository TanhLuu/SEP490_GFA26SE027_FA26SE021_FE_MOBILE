import '../../domain/company_industry.dart';
import '../../../../core/widgets/scrollable_modal_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/company_repository.dart';
import '../bloc/industry_bloc.dart';

Future<CompanyIndustry?> showIndustrySelector(BuildContext context) =>
    showModalBottomSheet<CompanyIndustry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider(
        create: (_) =>
            IndustryBloc(context.read<CompanyRepository>())..add(const IndustryLoadRequested('')),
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
  Widget build(BuildContext context) => BlocBuilder<IndustryBloc, IndustryState>(
    builder: (context, state) {
      final bloc = context.read<IndustryBloc>();
      return ScrollableModalContent(
        header: [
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
            onSubmitted: (_) => bloc.add(IndustryLoadRequested(_search.text.trim())),
          ),
          TextButton(
            onPressed: state.busy
                ? null
                : () => bloc.add(IndustryLoadRequested(_search.text.trim())),
            child: const Text('Tìm ngành nghề'),
          ),
          if (state.busy) const LinearProgressIndicator(),
          if (state.failed) const Text('Không tải được danh mục. Bấm tìm để thử lại.'),
          if (!state.busy && !state.failed && state.rows.isEmpty)
            const Text('Không có ngành nghề phù hợp.'),
        ],
        body: ListView(
          children: [
            for (final item in state.rows)
              ListTile(
                title: Text(item.name),
                subtitle: Text(item.code),
                enabled: !state.busy && !state.failed,
                onTap: () => Navigator.pop(context, item),
              ),
            if (state.hasMore)
              TextButton(
                onPressed: state.busy
                    ? null
                    : () => bloc.add(IndustryLoadRequested(state.search, more: true)),
                child: const Text('Tải thêm'),
              ),
          ],
        ),
      );
    },
  );
}
