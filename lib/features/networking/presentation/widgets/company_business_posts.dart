import 'package:flutter/material.dart';
import '../bloc/company_posts_bloc.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/networking_repository.dart';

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
  late final _bloc = CompanyPostsBloc(
    context.read<NetworkingRepository>(),
    widget.tenantId,
    widget.companyId,
  )..add(const CompanyPostsLoadRequested());
  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  // A section of the profile (design D), not a card.
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(),
    child: Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DHeading('Bài đăng của doanh nghiệp'),
          BlocBuilder<CompanyPostsBloc, CompanyPostsState>(
            bloc: _bloc,
            builder: (context, snapshot) {
              if (snapshot.loading) {
                return const LinearProgressIndicator();
              }
              if (snapshot.failure != null) {
                return TextButton(
                  onPressed: () => _bloc.add(const CompanyPostsLoadRequested()),
                  child: const Text('Không tải được bài đăng. Thử lại'),
                );
              }
              final page = snapshot.data!;
              final groups = groupActiveProducts(page.items);
              return Column(
                children: [
                  if (groups.isEmpty) const Text('Chưa có bài đăng đang hiển thị.'),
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
                        onTap: () => context.push(
                          networkingNeedPath(post.businessNeedId, tenantId: widget.tenantId),
                        ),
                      ),
                  ],
                  if (page.totalCount > page.pageSize)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: snapshot.page <= 1
                              ? null
                              : () => _bloc.add(CompanyPostsLoadRequested(page: snapshot.page - 1)),
                          child: const Text('Trước'),
                        ),
                        Text('Trang $snapshot.page'),
                        TextButton(
                          onPressed: snapshot.page * page.pageSize >= page.totalCount
                              ? null
                              : () => _bloc.add(CompanyPostsLoadRequested(page: snapshot.page + 1)),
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
