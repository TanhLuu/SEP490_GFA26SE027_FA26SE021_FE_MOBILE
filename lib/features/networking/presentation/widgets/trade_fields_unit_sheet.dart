import '../../../../core/bloc/load_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/measurement_units_bloc.dart';
import '../../../../core/widgets/scrollable_modal_content.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/inline_alert.dart';

import '../../domain/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/trade_details.dart';
import '../../domain/recent_units.dart';

class TradeFieldsUnitSheet extends StatefulWidget {
  const TradeFieldsUnitSheet(this.repository, {super.key});
  final NetworkingRepository repository;
  @override
  State<TradeFieldsUnitSheet> createState() => _UnitSheetState();
}

/// The active catalog fits one read (Backend max 100): loaded once and filtered locally, so typing
/// never reloads the list or makes the sheet jump.
class _UnitSheetState extends State<TradeFieldsUnitSheet> {
  final _search = TextEditingController();
  late final _bloc = MeasurementUnitsBloc(widget.repository)..add(LoadRequested());

  @override
  void dispose() {
    _bloc.close();
    _search.dispose();
    super.dispose();
  }

  void _choose(MeasurementUnit unit) {
    RecentUnits.remember(unit.id);
    Navigator.pop(context, unit);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MeasurementUnitsBloc, LoadState<List<MeasurementUnit>>>(
        bloc: _bloc,
        builder: (context, snapshot) {
          final catalog = snapshot.data ?? const <MeasurementUnit>[];
          final units = rankUnits(catalog, _search.text);
          final byId = {for (final unit in catalog) unit.id: unit};
          // Shortcuts only help when the list is longer than one screen of choices.
          final recent = catalog.length <= 8
              ? const <MeasurementUnit>[]
              : [for (final id in RecentUnits.ids) ?byId[id]];
          return ScrollableModalContent(
            header: [
              Row(
                children: [
                  const Expanded(child: Text('Chọn đơn vị tính')),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              TextField(
                controller: _search,
                autofocus: recent.isEmpty,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Tìm đơn vị tính',
                  hintText: 'Ví dụ: kg, thùng, m2, khối…',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (units.isNotEmpty) _choose(units.first);
                },
              ),
              if (_search.text.trim().isEmpty && recent.isNotEmpty)
                Wrap(
                  spacing: AppSpacing.s2,
                  runSpacing: AppSpacing.s1,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Dùng gần đây:'),
                    for (final unit in recent)
                      ActionChip(label: Text(unit.name), onPressed: () => _choose(unit)),
                  ],
                ),
            ],
            body: snapshot.failure != null
                ? ListView(
                    children: [
                      InlineAlert(
                        tone: AlertTone.warning,
                        message: networkingMessage(
                          snapshot.failure is AppFailure
                              ? snapshot.failure!
                              : const AppFailure(FailureCategory.unexpected),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _bloc.add(LoadRequested()),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  )
                : snapshot.loading
                ? const Center(child: CircularProgressIndicator())
                : units.isEmpty
                ? const Center(child: Text('Không tìm thấy đơn vị phù hợp. Thử từ khóa khác.'))
                : ListView.builder(
                    itemCount: units.length,
                    itemBuilder: (context, index) => ListTile(
                      title: Text(units[index].name),
                      onTap: () => _choose(units[index]),
                    ),
                  ),
          );
        },
      );
}
