import '../../../../core/bloc/paged_bloc.dart';
import '../../../../core/utils/date_format.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';

import '../../../../core/widgets/app_ui.dart';
import '../../domain/community_repository.dart';
import '../../domain/community_models.dart';
import '../../domain/community_messages.dart';
import '../community_routes.dart';

import 'community_widgets.dart';
import '../../../../app/router/business_shell.dart';
import 'news_browser_date_chip.dart';
import 'news_browser_article_card.dart';

/// A picked calendar day as `dd/MM/yyyy`.
String _day(DateTime day) =>
    '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';

class NewsBrowser extends StatefulWidget {
  const NewsBrowser({super.key, required this.tenantId});
  final String tenantId;
  @override
  State<NewsBrowser> createState() => _NewsBrowserState();
}

class _NewsBrowserState extends State<NewsBrowser> {
  final search = TextEditingController();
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
      from = null;
      to = null;
      applied = {};
    });
  }

  /// Date range lives in a bottom sheet; the search field stays on the page.
  Future<void> openFilters() async {
    final applyNow = await showFilterSheet(
      context,
      onReset: () {
        from = null;
        to = null;
      },
      builder: (sheet, setSheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilterGroup(
            label: 'Ngày đăng (giờ Việt Nam)',
            child: Row(
              children: [
                Expanded(
                  child: NewsBrowserDateChip(
                    label: from == null ? 'Từ ngày' : 'Từ ${_day(from!)}',
                    active: from != null,
                    onTap: () async {
                      await date(true);
                      setSheet(() {});
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NewsBrowserDateChip(
                    label: to == null ? 'Đến ngày' : 'Đến ${_day(to!)}',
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
  Widget build(BuildContext context) => Scaffold(
    appBar: businessAppBar(context, AppBar(title: const Text('Tin tức'))),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 8),
          child: FilterBar(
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
            onOpenFilters: openFilters,
            onClearAll: reset,
            tokens: [
              if (from != null && applied['publishedFrom'] != null)
                (
                  label: 'Từ ${_day(from!)}',
                  onRemove: () {
                    from = null;
                    apply();
                  },
                ),
              if (to != null && applied['publishedTo'] != null)
                (
                  label: 'Đến ${_day(to!)}',
                  onRemove: () {
                    to = null;
                    apply();
                  },
                ),
            ],
          ),
        ),
        Expanded(
          child: BlocProvider(
            key: ValueKey('${widget.tenantId}:${jsonEncode(applied)}'),
            create: (_) => PagedBloc<ArticleSummary>(
              (page) => applied.isEmpty
                  ? context.read<CommunityRepository>().feed(widget.tenantId, page)
                  : context.read<CommunityRepository>().filteredFeed(
                      widget.tenantId,
                      page,
                      applied,
                    ),
            )..add(PageRefreshRequested()),
            child: PagedListView<ArticleSummary>(
              copy: readerCopy,
              emptyTitle: 'Chưa có tin tức',
              emptyMessage: 'Không có bài viết phù hợp với phạm vi đọc và bộ lọc hiện tại.',
              itemBuilder: (context, article) => NewsBrowserArticleCard(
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
  );
}
