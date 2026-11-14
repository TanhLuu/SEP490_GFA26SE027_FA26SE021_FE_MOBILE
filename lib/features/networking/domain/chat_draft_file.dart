import 'dart:typed_data';

final class ChatDraftFile {
  const ChatDraftFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  bool get image => RegExp(r'\.(png|jpe?g|webp)$', caseSensitive: false).hasMatch(name);
}
