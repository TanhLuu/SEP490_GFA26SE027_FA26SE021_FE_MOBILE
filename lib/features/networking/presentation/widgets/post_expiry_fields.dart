import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';

class PostExpiryFields extends StatefulWidget {
  const PostExpiryFields({super.key, this.initial, required this.published, required this.enabled});
  final DateTime? initial;
  final bool published, enabled;
  @override
  State<PostExpiryFields> createState() => PostExpiryFieldsState();
}

class PostExpiryFieldsState extends State<PostExpiryFields> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late bool _custom = widget.initial != null;
  late DateTime? _date = widget.initial;
  late Future<int> _policy = context.read<NetworkingRepository>().postDisplayLifetime();
  String? _error;
  Map<String, Object?>? readInput() {
    if (_custom && (_date == null || !_date!.isAfter(DateTime.now()))) {
      setState(() => _error = 'Chọn ngày và giờ kết thúc trong tương lai.');
      return null;
    }
    setState(() => _error = null);
    return {'expiresAt': _custom ? _date!.toUtc().toIso8601String() : null};
  }

  Future<void> _pick() async {
    final now = vietnamWallTime(DateTime.now());
    final today = DateUtils.dateOnly(now);
    final last = DateTime(now.year + 10);
    final wall = _date == null ? null : vietnamWallTime(_date!);
    final initial = wall == null || wall.isBefore(today) || wall.isAfter(last) ? today : wall;
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: last,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date == null ? now : vietnamWallTime(_date!)),
    );
    if (time == null || !mounted) return;
    setState(() {
      _date = vietnamInstant(day.year, day.month, day.day, time.hour, time.minute);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Thời hạn hiển thị', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.s3),
            FutureBuilder<int>(
              future: _policy,
              builder: (context, state) => DropdownButtonFormField<bool>(
                initialValue: _custom,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bài đăng kết thúc khi nào?'),
                items: [
                  DropdownMenuItem(
                    value: false,
                    child: Text(
                      state.hasData
                          ? 'Theo mặc định (${state.data} ngày)'
                          : 'Theo mặc định của hệ thống',
                    ),
                  ),
                  const DropdownMenuItem(value: true, child: Text('Chọn ngày kết thúc')),
                ],
                onChanged: widget.enabled
                    ? (value) => setState(() => _custom = value ?? false)
                    : null,
              ),
            ),
            FutureBuilder<int>(
              future: _policy,
              builder: (context, state) => state.hasError
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Chưa tải được thời hạn mặc định.'),
                        TextButton(
                          onPressed: () => setState(() {
                            _policy = context.read<NetworkingRepository>().postDisplayLifetime();
                          }),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.s3),
            if (_custom)
              OutlinedButton.icon(
                onPressed: widget.enabled ? _pick : null,
                icon: const Icon(Icons.event_outlined),
                label: Text(_date == null ? 'Chọn ngày và giờ kết thúc' : when(_date)),
              )
            else
              Text(
                widget.published
                    ? 'Thời hạn được tính lại từ hôm nay khi lưu lựa chọn này.'
                    : 'Thời hạn được tính từ lúc công bố, không tính lúc lưu nháp.',
              ),
            const SizedBox(height: AppSpacing.s2),
            const Text('Đến hạn, bài tự đóng. Thời gian giao hàng được thiết lập riêng.'),
            if (_error != null)
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
    );
  }
}
