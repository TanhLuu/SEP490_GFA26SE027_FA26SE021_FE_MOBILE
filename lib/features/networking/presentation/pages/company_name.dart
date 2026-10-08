import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';

/// Company name from the B2B directory profile the Backend shows this owner. A profile that is not
/// visible here (private, other association) keeps a neutral short reference; nothing is guessed.
class CompanyName extends StatefulWidget {
  const CompanyName({super.key, required this.tenantId, required this.companyId, this.style});
  final String tenantId;
  final String companyId;
  final TextStyle? style;

  @override
  State<CompanyName> createState() => _CompanyNameState();
}

class _CompanyNameState extends State<CompanyName> {
  static final _cache = <String, String?>{};
  String? _name;

  String get _key => '${widget.tenantId}|${widget.companyId}'.toLowerCase();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CompanyName oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId || oldWidget.tenantId != widget.tenantId) _load();
  }

  Future<void> _load() async {
    final key = _key;
    if (_cache.containsKey(key)) {
      _name = _cache[key];
      return;
    }
    try {
      final profile = await context.read<NetworkingRepository>().company(
        widget.tenantId,
        widget.companyId,
      );
      _cache[key] = profile.displayName;
      if (mounted && key == _key) setState(() => _name = profile.displayName);
    } catch (_) {
      // Not visible to this Company: keep the neutral reference (not cached, may become visible).
    }
  }

  @override
  Widget build(BuildContext context) =>
      Text(_name ?? 'Doanh nghiệp ${shortId(widget.companyId)}', style: widget.style);
}
