part of 'article_content.dart';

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
    return BlocProvider<LoadBloc<Uint8List>>(
      key: ValueKey((tenantId, articleId, id)),
      create: (_) {
        final bloc = ArticleFileBloc(
          () => context.read<CommunityRepository>().articleFile(tenantId, articleId, id),
        );
        if (file.mediaType == 'IMAGE') bloc.add(LoadRequested());
        return bloc;
      },
      child: BlocBuilder<LoadBloc<Uint8List>, LoadState<Uint8List>>(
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
            TextButton(
              onPressed: state.loading
                  ? null
                  : () async {
                      final bloc = context.read<LoadBloc<Uint8List>>();
                      if (bloc.state.loading && file.mediaType == 'IMAGE') return;
                      if (bloc.state.data == null) await bloc.ask(LoadRequested());
                      if (!context.mounted || bloc.state.data == null) return;
                      try {
                        await FilePicker.saveFile(
                          fileName: (file.fileName ?? 'tai-lieu').split(RegExp(r'[/\\]')).last,
                          bytes: bloc.state.data!,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Không lưu được tệp. Vui lòng thử lại.')),
                          );
                        }
                      }
                    },
              child: Text('Tải ${file.fileName ?? 'tài liệu'}'),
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
        child: BlocProvider<LoadBloc<Uint8List>>(
          key: ValueKey((tenantId, articleId, objectKey)),
          create: (_) => ArticleFileBloc(() {
            final repository = context.read<CommunityRepository>();
            return repository is ArticleCoverRepository
                ? (repository as ArticleCoverRepository).cover(
                    context.read<CommunityScopeBloc>().companyId,
                    tenantId,
                    articleId,
                    objectKey,
                  )
                : repository.articleFile(tenantId, articleId, objectKey);
          })..add(LoadRequested()),
          child: BlocBuilder<LoadBloc<Uint8List>, LoadState<Uint8List>>(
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
