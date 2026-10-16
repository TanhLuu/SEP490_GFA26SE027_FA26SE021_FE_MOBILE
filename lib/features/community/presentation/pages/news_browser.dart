import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../data/community_repository.dart';
import '../../domain/community_models.dart';
import '../../domain/community_messages.dart';
import '../bloc/community_cubits.dart';
import '../community_routes.dart';
import '../widgets/community_widgets.dart';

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
      appBar: AppBar(title: const Text('Tin tức')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              children: [
                TextField(
                  controller: search,
                  maxLength: 200,
                  decoration: const InputDecoration(labelText: 'Tìm tiêu đề', counterText: ''),
                  onSubmitted: (_) => apply(),
                ),
                BlocBuilder<
                  LoadCubit<List<Map<String, String>>>,
                  LoadState<List<Map<String, String>>>
                >(
                  builder: (context, state) => DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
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
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => date(true),
                        child: Text(from == null ? 'Từ ngày (UTC)' : 'Từ ${when(from)}'),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => date(false),
                        child: Text(to == null ? 'Đến ngày (UTC)' : 'Đến ${when(to)}'),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    FilledButton(onPressed: apply, child: const Text('Tìm')),
                    const SizedBox(width: AppSpacing.s3),
                    TextButton(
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
                  ],
                ),
              ],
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
                itemBuilder: (context, article) => Card(
                  child: ListTile(
                    title: Text(article.title),
                    subtitle: Text(
                      [
                        when(article.publishedAt),
                        ?article.categoryName,
                        ?article.summary,
                      ].join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => context.push(
                      '${communityArticlePath(article.articleId)}?tenantId=${Uri.encodeComponent(widget.tenantId)}',
                    ),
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
