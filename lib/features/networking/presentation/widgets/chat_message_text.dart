import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// A message's text: it can be selected and copied, and a web address in it opens in the browser.
class ChatMessageText extends StatefulWidget {
  const ChatMessageText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  State<ChatMessageText> createState() => _ChatMessageTextState();
}

class _ChatMessageTextState extends State<ChatMessageText> {
  static final _address = RegExp(r'(?:https?://|www\.)[^\s<>"]+', caseSensitive: false);
  static final _punctuation = RegExp(r'[.,;:!?)\]}]+$');
  final _links = <TapGestureRecognizer>[];
  late List<InlineSpan> _spans;

  @override
  void initState() {
    super.initState();
    _spans = _read();
  }

  @override
  void didUpdateWidget(covariant ChatMessageText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _release();
      _spans = _read();
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _release() {
    for (final link in _links) {
      link.dispose();
    }
    _links.clear();
  }

  List<InlineSpan> _read() {
    final text = widget.text;
    final spans = <InlineSpan>[];
    var end = 0;
    for (final match in _address.allMatches(text)) {
      // A sentence's closing mark is not part of the address.
      final shown = match[0]!.replaceFirst(_punctuation, '');
      final uri = Uri.tryParse(shown.toLowerCase().startsWith('www.') ? 'https://$shown' : shown);
      if (uri == null || uri.host.isEmpty) continue;
      final tap = TapGestureRecognizer()..onTap = () => _open(uri);
      _links.add(tap);
      spans
        ..add(TextSpan(text: text.substring(end, match.start)))
        ..add(
          TextSpan(
            text: shown,
            recognizer: tap,
            style: const TextStyle(decoration: TextDecoration.underline),
          ),
        );
      end = match.start + shown.length;
    }
    return spans..add(TextSpan(text: text.substring(end)));
  }

  Future<void> _open(Uri uri) async {
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Said below without the platform's own message.
    }
    if (!opened && mounted) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text('Chưa mở được liên kết. Vui lòng thử lại.')));
    }
  }

  @override
  Widget build(BuildContext context) =>
      SelectableText.rich(TextSpan(children: _spans), style: widget.style);
}
