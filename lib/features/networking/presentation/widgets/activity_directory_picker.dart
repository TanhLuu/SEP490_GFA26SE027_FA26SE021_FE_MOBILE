import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'dart:async';
import '../bloc/directory_search_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

import 'directory_search_results.dart';

/// Searches this association's B2B directory (the only company list exposed to owners).
class ActivityDirectoryPicker extends StatefulWidget {
  const ActivityDirectoryPicker({
    super.key,
    required this.label,
    required this.tenantId,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final String tenantId;
  final CompanyProfile? value;
  final ValueChanged<CompanyProfile?> onChanged;

  @override
  State<ActivityDirectoryPicker> createState() => _DirectoryPickerState();
}

class _DirectoryPickerState extends State<ActivityDirectoryPicker> {
  final _query = TextEditingController();
  late final _bloc = DirectorySearchBloc(context.read<NetworkingRepository>(), widget.tenantId);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _bloc.close();
    _query.dispose();
    super.dispose();
  }

  // Search as the user types, after a short pause.
  void _typed(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _search();
    });
  }

  void _search() => _bloc.add(DirectorySearchSearchRequested(_query.text));

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) {
      return Row(
        children: [
          CompanyAvatar(companyId: value.companyId, name: value.displayName, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.label, style: AppTypography.caption),
                Text(value.displayName, style: AppTypography.bodySemiBold),
              ],
            ),
          ),
          TextButton(onPressed: () => widget.onChanged(null), child: const Text('Đổi')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onChanged: _typed,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Tìm doanh nghiệp trong hiệp hội',
            suffixIcon: IconButton(
              tooltip: 'Tìm',
              icon: const Icon(Icons.search_rounded),
              onPressed: _search,
            ),
          ),
        ),
        DirectorySearchResults(bloc: _bloc, onChanged: widget.onChanged),
      ],
    );
  }
}
