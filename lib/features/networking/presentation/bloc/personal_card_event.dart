part of 'personal_card_bloc.dart';

sealed class PersonalCardEvent {
  const PersonalCardEvent();
}

final class PersonalCardLoadRequested extends PersonalCardEvent {
  const PersonalCardLoadRequested();
}
