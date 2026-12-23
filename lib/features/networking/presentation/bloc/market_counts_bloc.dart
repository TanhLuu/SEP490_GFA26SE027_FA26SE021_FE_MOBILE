import 'dart:async';

import '../../../../core/bloc/load_bloc.dart';
import '../../domain/networking_repository.dart';

export '../../../../core/bloc/load_bloc.dart';

/// What waits for the owner in the market: partners who wrote, invitations and meetings to answer.
typedef MarketCounts = ({int partners, int invitations, int meetings});

/// Read when the page opens, on return and every minute while it is shown.
class MarketCountsBloc extends LoadBloc<MarketCounts> {
  MarketCountsBloc(
    NetworkingRepository repository,
    String company, {
    Duration interval = const Duration(minutes: 1),
  }) : super(() async {
         final (partners, invitations, meetings) = await (
           // The latest message comes first, so the first page holds the partners who just wrote.
           repository.connections(company, 1, status: 'CONNECTED'),
           repository.connections(company, 1, status: 'PENDING', direction: 'INCOMING'),
           repository.meetings(company, 1, view: 'pending'),
         ).wait;
         return (
           partners: partners.items.where((c) => c.unreadCount > 0).length,
           invitations: invitations.totalCount,
           meetings: meetings.totalCount,
         );
       }) {
    add(LoadRequested());
    _timer = Timer.periodic(interval, (_) => add(LoadRequested()));
  }
  late final Timer _timer;

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }
}
