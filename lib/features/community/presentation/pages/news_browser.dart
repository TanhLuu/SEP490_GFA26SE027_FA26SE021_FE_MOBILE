import '../../../../core/utils/date_format.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_ui.dart';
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
      initialDate: (first ? from : to) ?? vietnamWallTime(DateTime.now()),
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
          'publishedFrom': vietnamInstant(from!.year, from!.month, from!.day).toIso8601String(),
        if (to != null)
          'publishedTo': vietnamInstant(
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

  void reset() {
    search.clear();
    setState(() {
      category = null;
      from = null;
      to = null;
      applied = {};
    });
  }

  /// Category and date range live in a bottom sheet; the search field stays on the page.
  Future<void> openFilters(List<Map<String, String>> categories) async {
    final applyNow = await showFilterSheet(
      context,
      onReset: () {
        category = null;
        from = null;
        to = null;
      },
      builder: (sheet, setSheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilterGroup(
            label: 'Danh mục',
            child: Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                PillChoice(
                  label: 'Tất cả',
                  selected: category == null,
                  onTap: () => setSheet(() => category = null),
                ),
                for (final row in categories)
                  PillChoice(
                    label: row['name'] ?? 'Danh mục',
                    selected: category == row['categoryId'],
                    onTap: () => setSheet(() => category = row['categoryId']),
                  ),
              ],
            ),
          ),
          FilterGroup(
            label: 'Ngày đăng (giờ Việt Nam)',
            child: Row(
              children: [
                Expanded(
                  child: _DateChip(
                    label: from == null ? 'Từ ngày' : 'Từ ${when(from)}',
                    active: from != null,
                    onTap: () async {
                      await date(true);
                      setSheet(() {});
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateChip(
                    label: to == null ? 'Đến ngày' : 'Đến ${when(to)}',
                    active: to != null,
                    onTap: () async {
                      await date(false);
                      setSheet(() {});
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (mounted) applyNow ? apply() : setState(() {});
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
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 8),
            child:
                BlocBuilder<
                  LoadCubit<List<Map<String, String>>>,
                  LoadState<List<Map<String, String>>>
                >(
                  builder: (context, state) {
                    final categories = state.data ?? <Map<String, String>>[];
                    final categoryName = categories
                        .where((row) => row['categoryId'] == applied['categoryId'])
                        .map((row) => row['name'] ?? 'Danh mục')
                        .firstOrNull;
                    return FilterBar(
                      search: TextField(
                        controller: search,
                        maxLength: 200,
                        textInputAction: TextInputAction.search,
                        decoration: const InputDecoration(
                          hintText: 'Tìm tiêu đề',
                          counterText: '',
                          prefixIcon: Icon(Icons.search_rounded),
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                        onSubmitted: (_) => apply(),
                      ),
                      onOpenFilters: () => openFilters(categories),
                      onClearAll: reset,
                      tokens: [
                        if (applied['categoryId'] != null)
                          (
                            label: categoryName ?? 'Danh mục',
                            onRemove: () {
                              category = null;
                              apply();
                            },
                          ),
                        if (from != null && applied['publishedFrom'] != null)
                          (
                            label: 'Từ ${when(from)}',
                            onRemove: () {
                              from = null;
                              apply();
                            },
                          ),
                        if (to != null && applied['publishedTo'] != null)
                          (
                            label: 'Đến ${when(to)}',
                            onRemove: () {
                              to = null;
                              apply();
                            },
                          ),
                      ],
                    );
                  },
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
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(20)),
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
                        Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            when(article.publishedAt),
                            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                          ),
                        ),
                        Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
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
