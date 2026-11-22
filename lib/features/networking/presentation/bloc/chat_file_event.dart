part of 'chat_file_bloc.dart';

sealed class ChatFileEvent {
  const ChatFileEvent();
}

final class ChatFileBytesRequested extends ChatFileEvent with Reply<Uint8List> {
  ChatFileBytesRequested();
}

final class ChatFileLoadRequested extends ChatFileEvent {
  const ChatFileLoadRequested();
}

final class ChatFileForgetRequested extends ChatFileEvent {
  const ChatFileForgetRequested();
}
