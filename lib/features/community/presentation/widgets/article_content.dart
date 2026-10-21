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
        children.add(
          SingleChildScrollView(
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
          ),
        );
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
              ? TextButton.icon(
                  onPressed: () =>
                      launchUrl(Uri.parse(file.externalUrl!), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(file.fileName ?? 'Xem video'),
                )
              : ArticleFileTile(tenantId: tenantId, articleId: article.articleId, file: file),
      ],
    );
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

class ArticleFileTile extends StatelessWidget {
  const ArticleFileTile({
    super.key,
    required this.tenantId,
    required this.articleId,
    required this.file,
  });
  final String tenantId;
  final String articleId;
  final ArticleMedia file;
  @override
  Widget build(BuildContext context) {
    final id = file.objectKey;
    if (id == null || !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id)) {
      return Text(
        '${file.fileName ?? 'Tệp cũ'} — chưa có tệp để tải.',
        style: AppTypography.caption,
      );
    }
    // Registered under the base type the builder below looks up, not the inferred subclass.
    return BlocProvider<LoadCubit<Uint8List>>(
      create: (_) {
        final cubit = ArticleFileCubit(
          () => context.read<CommunityRepository>().articleFile(tenantId, articleId, id),
        );
        if (file.mediaType == 'IMAGE') cubit.load();
        return cubit;
      },
      child: BlocBuilder<LoadCubit<Uint8List>, LoadState<Uint8List>>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (file.mediaType == 'IMAGE' && state.data != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s3),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(16)),
                  child: Image.memory(
                    state.data!,
                    fit: BoxFit.contain,
                    cacheWidth: 1200,
                    errorBuilder: (_, _, _) => const Text('Ảnh không hợp lệ.'),
                  ),
                ),
              ),
            if (state.loading && file.mediaType == 'IMAGE') const LinearProgressIndicator(),
            if (state.failure != null) const Text('Không tải được tệp. Vui lòng thử lại.'),
            TextButton.icon(
              onPressed: state.loading
                  ? null
                  : () async {
                      final cubit = context.read<LoadCubit<Uint8List>>();
                      if (cubit.state.loading && file.mediaType == 'IMAGE') return;
                      if (cubit.state.data == null) await cubit.load();
                      if (!context.mounted || cubit.state.data == null) return;
                      try {
                        await FilePicker.saveFile(
                          fileName: (file.fileName ?? 'tai-lieu').split(RegExp(r'[/\\]')).last,
                          bytes: cubit.state.data!,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Không lưu được tệp. Vui lòng thử lại.')),
                          );
                        }
                      }
                    },
              icon: const Icon(Icons.download),
              label: Text('Tải ${file.fileName ?? 'tài liệu'}'),
            ),
          ],
        ),
      ),
    );
  }
}

/// An article's cover image, cropped to [aspectRatio]: the hero of the article page and the
/// thumbnail of its feed card. Shows a quiet placeholder while loading or when unavailable.
class ArticleCoverImage extends StatelessWidget {
  const ArticleCoverImage({
    super.key,
    required this.tenantId,
    required this.articleId,
    required this.objectKey,
    this.aspectRatio = 16 / 9,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.cacheWidth = 1200,
  });
  final String tenantId;
  final String articleId;
  final String objectKey;
  final double aspectRatio;
  final BorderRadius borderRadius;
  final int cacheWidth;

  static bool canShow(String? key) => key != null && RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(key);

  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(color: AppColors.primarySubtle),
      child: Center(child: Icon(Icons.image_outlined, size: 32, color: AppColors.textMuted)),
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: BlocProvider<LoadCubit<Uint8List>>(
          create: (_) => ArticleFileCubit(
            () => context.read<CommunityRepository>().articleFile(tenantId, articleId, objectKey),
          )..load(),
          child: BlocBuilder<LoadCubit<Uint8List>, LoadState<Uint8List>>(
            builder: (context, state) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: state.data == null
                  ? placeholder
                  : Image.memory(
                      state.data!,
                      key: const ValueKey('cover'),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      cacheWidth: cacheWidth,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class ArticleFileCubit extends LoadCubit<Uint8List> {
  ArticleFileCubit(super.load) {
    emit(const LoadState(loading: false));
  }
}
