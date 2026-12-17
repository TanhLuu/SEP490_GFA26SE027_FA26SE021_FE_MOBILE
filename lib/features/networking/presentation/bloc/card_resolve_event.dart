part of 'card_resolve_bloc.dart';

sealed class CardResolveEvent {
  const CardResolveEvent();
}

final class CardResolveResolveRequested extends CardResolveEvent with Reply<void> {
  CardResolveResolveRequested(this.token);
  final String token;
}

final class CardResolveConnectRequested extends CardResolveEvent {
  const CardResolveConnectRequested(this.reason, {this.tenantId});
  final String? tenantId;
  final String reason;
}
