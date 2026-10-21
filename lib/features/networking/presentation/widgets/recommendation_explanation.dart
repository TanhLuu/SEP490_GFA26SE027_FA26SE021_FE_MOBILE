import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/request_id.dart';
import '../../../../core/widgets/ai_markdown.dart';
import '../../data/networking_repository.dart';

// Weakly scoped to the repository, bounded in size/time, and keyed by company + snapshot.
final _caches = Expando<_ExplanationCache>();

class _ExplanationCache {
  final rows = <String, ({DateTime at, String text})>{};
  final pending = <String, Future<String>>{};
  Future<String> load(String key, Future<String> Function() request) {
    final previous = rows[key];
    if (previous != null && DateTime.now().difference(previous.at) < const Duration(minutes: 5)) {
      return Future.value(previous.text);
    }
    return pending.putIfAbsent(
      key,
      () => _pool
          .run(request)
          .then((value) {
            rows.remove(key);
            rows[key] = (at: DateTime.now(), text: value);
            while (rows.length > 100) {
              rows.remove(rows.keys.first);
            }
            return value;
          })
          .whenComplete(() {
            pending.remove(key);
          }),
    );
  }
}

final _pool = _RequestPool();

class _RequestPool {
  int active = 0;
  final waiting = Queue<Completer<void>>();
  Future<T> run<T>(Future<T> Function() request) async {
    if (active >= 2) {
      final ready = Completer<void>();
      waiting.add(ready);
      await ready.future;
    } else {
      active++;
    }
    try {
      return await request();
    } finally {
      if (waiting.isEmpty) {
        active--;
      } else {
        waiting.removeFirst().complete();
      }
    }
  }
}

class RecommendationExplanation extends StatefulWidget {
  const RecommendationExplanation({
    super.key,
    required this.company,
    required this.need,
    required this.tenant,
    required this.partner,
    required this.snapshot,
    required this.fallback,
    this.enabled = true,
  });
  final String company, need, tenant, partner, snapshot, fallback;
  final bool enabled;
  @override
  State<RecommendationExplanation> createState() => _RecommendationExplanationState();
}

class _RecommendationExplanationState extends State<RecommendationExplanation> {
  ScrollPosition? _position;
  bool _started = false, _busy = false, _failed = false;
  String? _text;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_visible);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_visible);
    WidgetsBinding.instance.addPostFrameCallback((_) => _visible());
  }

  @override
  void didUpdateWidget(RecommendationExplanation old) {
    super.didUpdateWidget(old);
    if (old.snapshot != widget.snapshot || old.enabled != widget.enabled) {
      _started = false;
      _text = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _visible());
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_visible);
    super.dispose();
  }

  void _visible() {
    if (!mounted || _started || !widget.enabled) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height && top + box.size.height > 0) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    _started = true;
    final snapshot = widget.snapshot;
    final company = widget.company,
        need = widget.need,
        tenant = widget.tenant,
        partner = widget.partner;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final repository = context.read<NetworkingRepository>();
    final cache = _caches[repository] ??= _ExplanationCache();
    final key = '${widget.company}:${widget.tenant}:${widget.need}:${widget.partner}:$snapshot';
    try {
      final text = await cache.load(
        key,
        () =>
            repository.explainRecommendation(company, need, tenant, partner, newClientRequestId()),
      );
      if (mounted && snapshot == widget.snapshot) setState(() => _text = text);
    } catch (_) {
      if (mounted && snapshot == widget.snapshot) setState(() => _failed = true);
    } finally {
      if (mounted && snapshot == widget.snapshot) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        _text == null ? 'Nhận xét đối chiếu nội dung' : 'Nhận xét AI',
        style: Theme.of(context).textTheme.labelLarge,
      ),
      AiMarkdown(data: _text ?? widget.fallback),
      if (_busy) const Text('Đang bổ sung nhận xét AI…'),
      if (_failed)
        TextButton(onPressed: _busy ? null : _load, child: const Text('Thử lại nhận xét AI')),
    ],
  );
}
