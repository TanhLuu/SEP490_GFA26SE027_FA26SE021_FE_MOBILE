import '../../../../core/utils/date_format.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/app_spacing.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

/// Matches `BusinessNeed.DefaultLifetimeDays` on the Backend.
const defaultPostLifetimeDays = 30;

class PostExpiryFields extends StatefulWidget {
  const PostExpiryFields({
    super.key,
    this.initial,
    required this.published,
    required this.enabled,
    this.onChanged,
  });
  final DateTime? initial;
  final bool published, enabled;
  final VoidCallback? onChanged;
  @override
  State<PostExpiryFields> createState() => PostExpiryFieldsState();
}

class PostExpiryFieldsState extends State<PostExpiryFields> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late bool _custom = widget.initial != null;
  late DateTime? _date = widget.initial;
  String? _error;

  /// Why [readInput] refused, for the form to repeat next to its buttons.
  String? get error => _error;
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
    widget.onChanged?.call();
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
            DropdownButtonFormField<bool>(
              itemHeight: null,
              isDense: MediaQuery.textScalerOf(context).scale(14) <= 18,
              initialValue: _custom,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Bài đăng kết thúc khi nào?'),
              items: const [
                DropdownMenuItem(
                  value: false,
                  child: Text('Theo mặc định ($defaultPostLifetimeDays ngày)'),
                ),
                DropdownMenuItem(value: true, child: Text('Chọn ngày kết thúc')),
              ],
              onChanged: widget.enabled
                  ? (value) => setState(() => _custom = value ?? false)
                  : null,
            ),
            const SizedBox(height: AppSpacing.s3),
            if (_custom)
              OutlinedButton(
                onPressed: widget.enabled ? _pick : null,
                child: Text(_date == null ? 'Chọn ngày và giờ kết thúc' : when(_date)),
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
