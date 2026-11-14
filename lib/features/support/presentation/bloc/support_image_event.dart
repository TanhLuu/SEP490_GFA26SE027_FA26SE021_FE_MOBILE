part of 'support_image_bloc.dart';

sealed class SupportImageEvent {
  const SupportImageEvent();
}

final class SupportImageLoadRequested extends SupportImageEvent {
  const SupportImageLoadRequested();
}
