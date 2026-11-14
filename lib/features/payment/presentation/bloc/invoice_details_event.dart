part of 'invoice_details_bloc.dart';

sealed class InvoiceDetailsEvent {
  const InvoiceDetailsEvent();
}

final class InvoiceDetailsLoadRequested extends InvoiceDetailsEvent with Reply<void> {
  InvoiceDetailsLoadRequested();
}
