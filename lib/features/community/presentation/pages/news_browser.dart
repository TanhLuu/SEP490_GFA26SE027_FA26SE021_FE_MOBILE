import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../data/community_repository.dart';
import '../../domain/community_models.dart';
import '../../domain/community_messages.dart';
import '../bloc/community_cubits.dart';
import '../community_routes.dart';
import '../widgets/article_content.dart';
import '../widgets/community_widgets.dart';
import '../../../../app/router/business_shell.dart';

class NewsBrowser extends StatefulWidget {
  const NewsBrowser({super.key, required this.tenantId});
  final String tenantId;
  @override
  State<NewsBrowser> createState() => _NewsBrowserState();
}

class _NewsBrowserState extends State<NewsBrowser> {
  final search = TextEditingController();
  String? category;
  DateTime? from;
  DateTime? to;
  Map<String, String> applied = {};
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> date(bool first) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: (first ? from : to) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) {
      setState(() {
        if (first) {
          from = selected;
        } else {
          to = selected;
        }
      });
    }
  }

  void apply() {
    if (from != null && to != null && from!.isAfter(to!)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ngày bắt đầu phải trước ngày kết thúc.')));
      return;
    }
    setState(
      () => applied = {
        if (search.text.trim().isNotEmpty) 'search': search.text.trim(),
        'categoryId': ?category,
        if (from != null)
          'publishedFrom': DateTime.utc(from!.year, from!.month, from!.day).toIso8601String(),
        if (to != null)
          'publishedTo': DateTime.utc(
            to!.year,
            to!.month,
            to!.day,
            23,
            59,
            59,
            999,
          ).toIso8601String(),
      },
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoadCubit<List<Map<String, String>>>(
      () => context.read<CommunityRepository>().newsCategories(widget.tenantId),
    )..load(),
    child: Scaffold(
      appBar: businessAppBar(context, AppBar(title: const Text('Tin tức'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 12),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.all(Radius.circular(22)),
                boxShadow: [AppColors.cardShadowSoft],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  children: [
                    TextField(
                      controller: search,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Tìm tiêu đề',
                        counterText: '',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onSubmitted: (_) => apply(),
                    ),
                    const SizedBox(height: 10),
                    BlocBuilder<
                      LoadCubit<List<Map<String, String>>>,
                      LoadState<List<Map<String, String>>>
                    >(
                      builder: (context, state) => DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Danh mục',
                          prefixIcon: Icon(Icons.sell_outlined),
                        ),
                        items: [
                          const DropdownMenuItem(value: '', child: Text('Tất cả')),
                          for (final row in state.data ?? <Map<String, String>>[])
                            DropdownMenuItem(
                              value: row['categoryId'],
                              child: Text(row['name'] ?? 'Danh mục'),
                            ),
                        ],
                        onChanged: (value) => setState(() => category = value == '' ? null : value),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _DateChip(
                            label: from == null ? 'Từ ngày (UTC)' : 'Từ ${when(from)}',
                            active: from != null,
                            onTap: () => date(true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DateChip(
                            label: to == null ? 'Đến ngày (UTC)' : 'Đến ${when(to)}',
                            active: to != null,
                            onTap: () => date(false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        // The theme gives filled buttons full width; inside a Row they must share it.
                        Expanded(
                          flex: 3,
                          child: FilledButton.icon(
                            onPressed: apply,
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: const Text('Tìm'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          flex: 2,
                          child: TextButton(
                            onPressed: () {
                              search.clear();
                              setState(() {
                                category = null;
                                from = null;
                                to = null;
                                applied = {};
                              });
                            },
                            child: const Text('Đặt lại'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocProvider(
              key: ValueKey('${widget.tenantId}:${jsonEncode(applied)}'),
              create: (_) => PagedCubit<ArticleSummary>(
                (page) => applied.isEmpty
                    ? context.read<CommunityRepository>().feed(widget.tenantId, page)
                    : context.read<CommunityRepository>().filteredFeed(
                        widget.tenantId,
                        page,
                        applied,
                      ),
              )..refresh(),
              child: PagedListView<ArticleSummary>(
                copy: readerCopy,
                emptyTitle: 'Chưa có tin tức',
                emptyMessage: 'Không có bài viết phù hợp với phạm vi đọc và bộ lọc hiện tại.',
                itemBuilder: (context, article) => _ArticleCard(
                  article: article,
                  tenantId: widget.tenantId,
                  onTap: () => context.push(
                    '${communityArticlePath(article.articleId)}?tenantId=${Uri.encodeComponent(widget.tenantId)}',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: active ? AppColors.primarySubtle : AppColors.subtle,
    borderRadius: AppRadius.lg,
    child: InkWell(
      borderRadius: AppRadius.lg,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: active ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: active ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One article in the feed: category eyebrow, title, summary and publish time.
class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article, required this.tenantId, required this.onTap});
  final ArticleSummary article;
  final String tenantId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = article.categoryName;
    final summary = article.summary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ArticleCoverImage.canShow(article.coverObjectKey))
                ArticleCoverImage(
                  tenantId: tenantId,
                  articleId: article.articleId,
                  objectKey: article.coverObjectKey!,
                  aspectRatio: 2,
                  borderRadius: BorderRadius.zero,
                  cacheWidth: 800,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (category != null && category.isNotEmpty) ...[
                      Text(
                        category.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.eyebrow.copyWith(color: AppColors.accentStrong),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall,
                    ),
                    if (summary != null && summary.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            when(article.publishedAt),
                            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                          ),
                        ),
                        const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
