part of 'industry_bloc.dart';

sealed class IndustryEvent {
  const IndustryEvent();
}

final class IndustryLoadRequested extends IndustryEvent {
  const IndustryLoadRequested(this.search, {this.more = false});
  final String search;
  final bool more;
}
