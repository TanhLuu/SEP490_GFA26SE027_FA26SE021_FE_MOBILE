/// Messages typed but not sent yet, kept while the app is open.
abstract final class ConversationDrafts {
  static final _texts = <String, String>{};

  static String read(String conversation) => _texts[conversation] ?? '';

  static void keep(String conversation, String text) {
    if (text.trim().isEmpty) {
      _texts.remove(conversation);
    } else {
      _texts[conversation] = text;
    }
  }

  /// Drops the draft of a message that arrived after its screen was left.
  static void sent(String conversation, String text) {
    if (_texts[conversation] == text) _texts.remove(conversation);
  }
}
