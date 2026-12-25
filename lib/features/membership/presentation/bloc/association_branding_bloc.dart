import 'dart:async';

import '../../../../core/bloc/load_bloc.dart';
import 'association_branding_cache.dart';

/// A color or logo on screen: starts with the last known one and, while it stays visible (the
/// association header), asks again when that has run out.
abstract class AssociationBrandingBloc<T> extends LoadBloc<T> {
  AssociationBrandingBloc(super.load, T? known) : super(initial: LoadState(data: known)) {
    // One second past the lifetime, so an answer asked for by this Bloc is old by then.
    _timer = Timer.periodic(
      AssociationBrandingCache.lifetime + const Duration(seconds: 1),
      (_) => add(LoadRequested()),
    );
  }
  late final Timer _timer;

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }
}
