import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';

/// Only explicit HTTP(S) navigation is allowed. AI cannot open app routes or local files.
Uri? aiLinkUri(String? value) {
  if (value == null || value.runes.any((rune) => rune <= 32 || rune == 127)) return null;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

/// Approved AI answers only. Native widgets, no HTML/WebView or model-supplied image requests.
class AiMarkdown extends StatelessWidget {
  const AiMarkdown({super.key, required this.data});
  final String data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = AppTypography.titleSmall;
    return MarkdownBody(
      data: data,
      selectable: true,
      softLineBreak: true,
      fitContent: false,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: AppTypography.bodyLarge,
        h1: heading,
        h2: heading,
        h3: heading,
        h4: heading,
        h5: heading,
        h6: heading,
        a: TextStyle(color: theme.colorScheme.primary, decoration: TextDecoration.underline),
        blockSpacing: AppSpacing.s2,
        listIndent: AppSpacing.s6,
        tableColumnWidth: const IntrinsicColumnWidth(),
        tableCellsPadding: const EdgeInsets.all(AppSpacing.s2),
        tableHead: AppTypography.bodySemiBold,
        tableBody: AppTypography.bodyLarge,
        tableBorder: TableBorder.all(color: theme.dividerColor),
        code: AppTypography.caption.copyWith(
          fontFamily: 'monospace',
          color: theme.colorScheme.onSurface,
        ),
        codeblockPadding: const EdgeInsets.all(AppSpacing.s3),
        codeblockDecoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppSpacing.s2),
        ),
        blockquoteDecoration: BoxDecoration(
          border: Border(left: BorderSide(color: theme.dividerColor, width: 2)),
        ),
        blockquotePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s3,
          vertical: AppSpacing.s1,
        ),
      ),
      imageBuilder: (_, _, alt) => Text(alt ?? '', style: AppTypography.caption),
      checkboxBuilder: (checked) => Icon(
        checked ? Icons.check_box_outlined : Icons.check_box_outline_blank,
        semanticLabel: checked ? 'Đã hoàn tất' : 'Chưa hoàn tất',
        color: theme.colorScheme.primary,
      ),
      onTapLink: (_, href, _) => _open(context, href),
    );
  }

  static Future<void> _open(BuildContext context, String? href) async {
    final uri = aiLinkUri(href);
    if (uri == null) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Show a safe user-facing error, never a platform exception or the raw URI.
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text('Chưa mở được liên kết. Vui lòng thử lại.')));
    }
  }
}
