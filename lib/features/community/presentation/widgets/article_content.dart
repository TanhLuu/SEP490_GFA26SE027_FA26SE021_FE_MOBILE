import '../bloc/article_file_cubit.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../data/community_repository.dart';
import '../../domain/community_models.dart';
import '../bloc/community_cubits.dart';

part 'article_media.dart';

/// Renders a small, shared Markdown subset; HTML and external image URLs stay inert text.
class ArticleContent extends StatelessWidget {
  const ArticleContent({super.key, required this.article, required this.tenantId});
  final Article article;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final lines = article.bodyFormat == 'MARKDOWN' ? article.body.split('\n') : [article.body];
    var blank = true;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      // Leading blank lines and runs of them collapse, so a skipped cover leaves no gap.
      if (line.trim().isEmpty) {
        if (blank) continue;
        blank = true;
      } else {
        blank = false;
      }
      final image = RegExp(r'^!\[([^\]]*)\]\(file:([a-fA-F0-9-]{36})\)$').firstMatch(line.trim());
      if (image != null) {
        if (image.group(2) == article.coverObjectKey) {
          blank = true;
          continue;
        }
        final file = article.media
            .where((m) => m.mediaType == 'IMAGE' && m.objectKey == image.group(2))
            .firstOrNull;
        children.add(
          file == null
              ? Text(image.group(1) ?? '', style: AppTypography.caption)
              : ArticleFileTile(tenantId: tenantId, articleId: article.articleId, file: file),
        );
        continue;
      }
      if (i + 1 < lines.length &&
          line.contains('|') &&
          RegExp(r'^\s*\|?\s*:?-{3,}').hasMatch(lines[i + 1])) {
        List<String> cells(String row) => row.trim().replaceAll(RegExp(r'^\||\|$'), '').split('|');
        final rows = <List<String>>[cells(line)];
        i += 2;
        while (i < lines.length && lines[i].contains('|')) {
          rows.add(cells(lines[i]));
          i++;
        }
        i--;
        children.add(_ArticleContentDetails(rows: rows));
        continue;
      }
      final heading = RegExp(r'^#{1,3} ').hasMatch(line);
      final text = article.bodyFormat == 'MARKDOWN'
          ? line.replaceFirst(RegExp(r'^#{1,3} '), '').replaceFirst(RegExp(r'^[-*] '), '• ')
          : line;
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
          child: article.bodyFormat == 'MARKDOWN'
              ? Text.rich(
                  TextSpan(children: _inline(text)),
                  style: heading ? AppTypography.titleSmall : AppTypography.bodyLarge,
                )
              : SelectableText(text, style: AppTypography.bodyLarge),
        ),
      );
    }
    // The cover is the page's hero (see ArticleCoverImage), so it is never repeated here.
    return _ArticleContentSummary(article: article, tenantId: tenantId, children: children);
  }

  List<InlineSpan> _inline(String text) {
    final parts = <InlineSpan>[];
    var cursor = 0;
    final pattern = RegExp(
      r'\*\*([^*\n]+)\*\*|\*([^*\n]+)\*|(?<!!)\[([^\]\n]+)\]\((https://[^\s)]+)\)',
    );
    for (final match in pattern.allMatches(text)) {
      parts.add(TextSpan(text: text.substring(cursor, match.start)));
      if (match.group(4) != null) {
        final uri = Uri.tryParse(match.group(4)!);
        parts.add(
          uri != null && uri.userInfo.isEmpty && uri.host.isNotEmpty
              ? WidgetSpan(
                  child: TextButton(
                    onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
                    child: Text(match.group(3)!),
                  ),
                )
              : TextSpan(text: match.group(3)),
        );
      } else {
        parts.add(
          TextSpan(
            text: match.group(1) ?? match.group(2),
            style: TextStyle(
              fontWeight: match.group(1) != null ? FontWeight.bold : null,
              fontStyle: match.group(2) != null ? FontStyle.italic : null,
            ),
          ),
        );
      }
      cursor = match.end;
    }
    parts.add(TextSpan(text: text.substring(cursor)));
    return parts;
  }
}

class _ArticleContentSummary extends StatelessWidget {
  const _ArticleContentSummary({
    required this.children,
    required this.article,
    required this.tenantId,
  });

  final List<Widget> children;
  final Article article;
  final String tenantId;

  @override
  Widget build(BuildContext context) {
    final children = this.children;
    final article = this.article;
    final tenantId = this.tenantId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...children,
        for (final file in article.media.where(
          (m) =>
              m.objectKey != article.coverObjectKey &&
              (m.objectKey == null || !article.body.contains('file:${m.objectKey}')),
        ))
          file.isSafeLink
              ? TextButton(
                  onPressed: () =>
                      launchUrl(Uri.parse(file.externalUrl!), mode: LaunchMode.externalApplication),

                  child: Text(file.fileName ?? 'Xem video'),
                )
              : ArticleFileTile(tenantId: tenantId, articleId: article.articleId, file: file),
      ],
    );
  }
}

class _ArticleContentDetails extends StatelessWidget {
  const _ArticleContentDetails({required this.rows});

  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final rows = this.rows;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(color: Theme.of(context).dividerColor),
        children: [
          for (var r = 0; r < rows.length; r++)
            TableRow(
              children: [
                for (var c = 0; c < rows.first.length; c++)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s2),
                    child: Text(
                      c < rows[r].length ? rows[r][c].trim() : '',
                      style: r == 0 ? AppTypography.bodySemiBold : AppTypography.bodyLarge,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
