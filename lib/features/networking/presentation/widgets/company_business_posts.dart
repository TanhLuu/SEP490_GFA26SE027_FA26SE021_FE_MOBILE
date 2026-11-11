import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../community/domain/community_models.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_models.dart';
import '../../domain/product_catalog.dart';
import '../networking_paths.dart';

class CompanyBusinessPosts extends StatefulWidget {
  const CompanyBusinessPosts({super.key, required this.companyId, required this.tenantId});
  final String companyId;
  final String tenantId;
  @override
  State<CompanyBusinessPosts> createState() => _CompanyBusinessPostsState();
}

class _CompanyBusinessPostsState extends State<CompanyBusinessPosts> {
  int _page = 1;
  late Future<CommunityPage<BusinessNeed>> _future = _load();
  Future<CommunityPage<BusinessNeed>> _load() {
    final repository = context.read<NetworkingRepository>();
    return repository.companyPosts(widget.tenantId, widget.companyId, _page);
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sản phẩm/Dịch vụ', style: Theme.of(context).textTheme.titleLarge),
          FutureBuilder<CommunityPage<BusinessNeed>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => setState(() {
                    _future = _load();
                  }),
                  child: const Text('Không tải được bài đăng. Thử lại'),
                );
              }
              final page = snapshot.requireData;
              final groups = groupActiveProducts(page.items);
              return Column(
                children: [
                  if (groups.isEmpty) const Text('Chưa có sản phẩm/dịch vụ đang hoạt động.'),
                  for (final group in groups) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(group.name, style: Theme.of(context).textTheme.titleMedium),
                    ),
                    for (final post in group.posts)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(post.title),
                        subtitle: Text(
                          post.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(networkingNeedPath(post.businessNeedId)),
                      ),
                  ],
                  if (page.totalCount > page.pageSize)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _page <= 1
                              ? null
                              : () => setState(() {
                                  _page--;
                                  _future = _load();
                                }),
                          child: const Text('Trước'),
                        ),
                        Text('Trang $_page'),
                        TextButton(
                          onPressed: _page * page.pageSize >= page.totalCount
                              ? null
                              : () => setState(() {
                                  _page++;
                                  _future = _load();
                                }),
                          child: const Text('Sau'),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
