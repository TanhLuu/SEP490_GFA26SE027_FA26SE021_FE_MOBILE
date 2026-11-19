import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/paged_bloc.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/models/page_slice.dart';

/// Retains only visited filters within one account/company/tenant's route subtree.
class ParticipationPages<T> extends StatefulWidget {
  const ParticipationPages({
    super.key,
    required this.view,
    required this.fetch,
    required this.builder,
    this.clock,
  });
  final String view;
  final Future<PageSlice<T>> Function(String view, int page) fetch;
  final Widget Function(BuildContext context, VoidCallback invalidate) builder;
  final DateTime Function()? clock;

  @override
  State<ParticipationPages<T>> createState() => _ParticipationPagesState<T>();
}

class _ParticipationPagesState<T> extends State<ParticipationPages<T>> {
  final _pages = <String, PagedBloc<T>>{};
  final _subscriptions = <String, StreamSubscription<PagedState<T>>>{};
  final _loaded = <String, DateTime>{};
  final _scroll = PageStorageBucket();
  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _activate();
  }

  @override
  void didUpdateWidget(covariant ParticipationPages<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view != widget.view) _activate();
  }

  void _activate() {
    final view = widget.view;
    if (!_pages.containsKey(view)) {
      // The UI defines at most three filters. Never retain an unbounded set supplied from outside.
      if (_pages.length >= 4) _forget(_pages.keys.first);
      final fetch = widget.fetch;
      final bloc = PagedBloc<T>((page) => fetch(view, page));
      _pages[view] = bloc;
      _subscriptions[view] = bloc.stream.listen((state) {
        final category = state.failure?.category;
        if (category == FailureCategory.unauthorized || category == FailureCategory.forbidden) {
          if (view != widget.view) {
            _invalidate();
            return;
          }
          for (final key in _pages.keys.where((key) => key != view).toList()) {
            _forget(key);
          }
          _loaded.clear();
        } else if (!state.loading && state.failure == null && state.page > 0) {
          _loaded[view] = _now;
        }
      });
    }
    final loaded = _loaded[view];
    if (loaded == null || _now.difference(loaded) >= const Duration(seconds: 45)) {
      _pages[view]!.add(PageRefreshRequested());
    }
  }

  void _forget(String view) {
    _subscriptions.remove(view)?.cancel();
    _pages.remove(view)?.close();
    _loaded.remove(view);
  }

  void _invalidate() {
    if (!mounted) return;
    for (final key in _pages.keys.toList()) {
      _forget(key);
    }
    setState(_activate);
  }

  @override
  void dispose() {
    for (final key in _pages.keys.toList()) {
      _forget(key);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageStorage(
    bucket: _scroll,
    child: BlocProvider<PagedBloc<T>>.value(
      value: _pages[widget.view]!,
      child: KeyedSubtree(
        key: PageStorageKey(widget.view),
        child: Builder(builder: (context) => widget.builder(context, _invalidate)),
      ),
    ),
  );
}
