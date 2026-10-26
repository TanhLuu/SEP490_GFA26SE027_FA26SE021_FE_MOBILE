import 'package:flutter/material.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/error/failure_messages.dart';
import '../../../core/network/json_readers.dart';
import '../../../core/widgets/inline_alert.dart';
import '../data/support_repository.dart';

/// Paginated, server-authorized records. Users never need to type an object id.
class SupportTargetPicker extends StatefulWidget {
  const SupportTargetPicker({
    super.key,
    required this.repository,
    required this.company,
    required this.category,
    this.recipient,
    this.initialId,
  });
  final SupportRepository repository;
  final String company;
  final String category;
  final String? recipient;
  final String? initialId;
  @override
  State<SupportTargetPicker> createState() => _SupportTargetPickerState();
}

class _SupportTargetPickerState extends State<SupportTargetPicker> {
  Json? _data;
  String? _error;
  int _page = 1;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repository.targets(
        widget.company,
        widget.category,
        widget.recipient,
        page: _page,
      );
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AppFailure
              ? failureMessage(error)
              : 'Chưa tải được dữ liệu liên quan.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.screen),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Chọn dữ liệu liên quan', style: Theme.of(context).textTheme.titleLarge),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null) ...[
              InlineAlert(message: _error!),
              TextButton(onPressed: _load, child: const Text('Thử lại')),
            ],
            if (widget.initialId?.isNotEmpty == true)
              ListTile(
                title: const Text('Bản ghi từ màn hình gặp vấn đề'),
                onTap: () => Navigator.pop(context, widget.initialId),
              ),
            ListTile(
              title: const Text('Không xác định được / chưa có bản ghi'),
              onTap: () => Navigator.pop(context, ''),
            ),
            Expanded(
              child: ListView(
                children: [
                  if (!_loading && _error == null && jsonRows(_data?['items'] ?? const []).isEmpty)
                    const Text('Chưa có bản ghi phù hợp ở trang này.'),
                  if (!_loading && _error == null)
                    for (final item in jsonRows(_data?['items'] ?? const []))
                      ListTile(
                        title: Text(textOf(item, 'label')),
                        onTap: () => Navigator.pop(context, textOf(item, 'id')),
                      ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _loading || _page == 1
                      ? null
                      : () {
                          _page--;
                          _load();
                        },
                  child: const Text('Trang trước'),
                ),
                Text('Trang $_page'),
                TextButton(
                  onPressed: _loading || _data?['hasMore'] != true
                      ? null
                      : () {
                          _page++;
                          _load();
                        },
                  child: const Text('Trang sau'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
