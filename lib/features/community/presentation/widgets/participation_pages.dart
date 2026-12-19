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
    this.expiresAt,
    this.refreshOnExpiry = const {},
    this.refreshEmptyViews = const {},
  });
  final String view;
  final Future<PageSlice<T>> Function(String view, int page) fetch;
  final Widget Function(BuildContext context, VoidCallback invalidate) builder;
  final DateTime Function()? clock;
  final DateTime? Function(T item)? expiresAt;
  final Set<String> refreshOnExpiry;
  final Set<String> refreshEmptyViews;

  @override
  State<ParticipationPages<T>> createState() => _ParticipationPagesState<T>();
}

class _ParticipationPagesState<T> extends State<ParticipationPages<T>> with WidgetsBindingObserver {
  final _pages = <String, PagedBloc<T>>{};
  final _subscriptions = <String, StreamSubscription<PagedState<T>>>{};
  final _loaded = <String, DateTime>{};
  final _scroll = PageStorageBucket();
  Timer? _expiry;
  Timer? _emptyRefresh;
  int _emptyRefreshAttempts = 0;
  DateTime? _deadline;
  bool _visible = true;
  bool _lifecycleActive = true;
  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasVisible = _visible;
    _visible = TickerMode.valuesOf(context).enabled;
    if (_visible && _lifecycleActive) {
      if (widget.expiresAt != null) _checkExpiry();
      if (!wasVisible) _refreshEmptyIfVisible();
    } else {
      _expiry?.cancel();
      _emptyRefresh?.cancel();
    }
  }

  @override
  void didUpdateWidget(covariant ParticipationPages<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.view != widget.view) {
      _cancelEmptyRefresh(resetAttempts: true);
      _activate();
      if (_visible && _lifecycleActive) _refreshEmptyIfVisible();
    }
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
        if (!state.loading) {
          _scheduleExpiry();
          _scheduleEmptyRefresh(view);
        }
      });
    }
    final loaded = _loaded[view];
    if (loaded == null || _now.difference(loaded) >= const Duration(seconds: 45)) {
      _pages[view]!.add(PageRefreshRequested());
    }
    _scheduleEmptyRefresh(view);
  }

  void _scheduleEmptyRefresh(String view) {
    if (view != widget.view ||
        !widget.refreshEmptyViews.contains(view) ||
        !_visible ||
        !_lifecycleActive ||
        !mounted) {
      return;
    }
    final page = _pages[view];
    if (page?.state.isEmpty != true) {
      _cancelEmptyRefresh(resetAttempts: true);
      return;
    }
    if (_emptyRefresh?.isActive == true) {
      return;
    }
    final delay = _emptyRefreshAttempts == 0
        ? const Duration(seconds: 15)
        : const Duration(seconds: 30);
    _emptyRefreshAttempts++;
    _emptyRefresh = Timer(delay, () {
      _emptyRefresh = null;
      if (!mounted || !_visible || !_lifecycleActive || widget.view != view) return;
      if (_pages[view]?.state.isEmpty == true) {
        _pages[view]!.add(PageRefreshRequested());
      } else {
        _cancelEmptyRefresh(resetAttempts: true);
      }
    });
  }

  void _refreshEmptyIfVisible() {
    if (!_visible ||
        !_lifecycleActive ||
        !mounted ||
        !widget.refreshEmptyViews.contains(widget.view)) {
      return;
    }
    final page = _pages[widget.view];
    if (page?.state.isEmpty != true) return;
    _cancelEmptyRefresh(resetAttempts: true);
    page!.add(PageRefreshRequested());
  }

  void _cancelEmptyRefresh({required bool resetAttempts}) {
    _emptyRefresh?.cancel();
    _emptyRefresh = null;
    if (resetAttempts) _emptyRefreshAttempts = 0;
  }

  void _scheduleExpiry() {
    final expiresAt = widget.expiresAt;
    if (expiresAt == null) return;
    final now = _now;
    DateTime? nearest;
    for (final page in _pages.values) {
      for (final item in page.state.items) {
        final end = expiresAt(item);
        if (end != null && end.isAfter(now) && (nearest == null || end.isBefore(nearest))) {
          nearest = end;
        }
      }
    }
    _expiry?.cancel();
    _deadline = nearest;
    if (_visible && nearest != null) {
      _expiry = Timer(nearest.difference(now), _checkExpiry);
    }
  }

  void _checkExpiry() {
    final deadline = _deadline;
    if (deadline == null || !_visible || !mounted) return;
    if (!_now.isBefore(deadline)) {
      _loaded.removeWhere((view, _) => widget.refreshOnExpiry.contains(view));
      setState(() {
        if (widget.refreshOnExpiry.contains(widget.view)) _activate();
      });
    }
    _scheduleExpiry();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _lifecycleActive = true;
      _checkExpiry();
      _refreshEmptyIfVisible();
    } else {
      _lifecycleActive = false;
      _emptyRefresh?.cancel();
    }
  }

  void _forget(String view) {
    _subscriptions.remove(view)?.cancel();
    _pages.remove(view)?.close();
    _loaded.remove(view);
  }

  void _invalidate() {
    if (!mounted) return;
    _expiry?.cancel();
    _cancelEmptyRefresh(resetAttempts: true);
    _deadline = null;
    for (final key in _pages.keys.toList()) {
      _forget(key);
    }
    setState(_activate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _expiry?.cancel();
    _emptyRefresh?.cancel();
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
