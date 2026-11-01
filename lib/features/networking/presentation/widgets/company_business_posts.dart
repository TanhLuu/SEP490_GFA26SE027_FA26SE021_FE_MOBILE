import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../community/domain/community_models.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_models.dart';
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
          Text('Bài mua / bán', style: Theme.of(context).textTheme.titleLarge),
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
              return Column(
                children: [
                  if (page.items.isEmpty) const Text('Chưa có bài mua / bán.'),
                  for (final post in page.items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(post.title),
                      subtitle: Text(post.needType == 'BUY' ? 'Muốn mua' : 'Muốn bán'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(networkingNeedPath(post.businessNeedId)),
                    ),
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
