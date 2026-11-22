part of 'invoice_history_bloc.dart';

sealed class InvoiceHistoryEvent {
  const InvoiceHistoryEvent();
}

final class InvoiceHistoryLoadRequested extends InvoiceHistoryEvent with Reply<void> {
  InvoiceHistoryLoadRequested({this.more = false});
  final bool more;
}

final class InvoiceHistoryFilterRequested extends InvoiceHistoryEvent {
  const InvoiceHistoryFilterRequested({this.status, this.sourceType});
  final String? status;
  final String? sourceType;
}
