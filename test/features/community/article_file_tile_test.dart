import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/article_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a stored article file renders its download action without a provider error', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ArticleFileTile(
            tenantId: 'tenant',
            articleId: 'article',
            file: ArticleMedia(
              mediaType: 'DOCUMENT',
              fileName: 'bao-cao.pdf',
              objectKey: '0b6f1c1e-2f3a-4c5d-8e9f-0a1b2c3d4e5f',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Tải bao-cao.pdf'), findsOneWidget);
  });

  testWidgets('the cover is the page hero, so the body never repeats it inline', (tester) async {
    const key = '0b6f1c1e-2f3a-4c5d-8e9f-0a1b2c3d4e5f';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ArticleContent(
              tenantId: 'tenant',
              article: Article(
                articleId: 'article',
                title: 'Tin',
                body: 'Mở đầu\n![ảnh](file:$key)',
                bodyFormat: 'MARKDOWN',
                coverObjectKey: key,
                media: [ArticleMedia(mediaType: 'IMAGE', fileName: 'anh.png', objectKey: key)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ArticleFileTile), findsNothing);
    expect(find.text('Mở đầu'), findsOneWidget);
  });

  test('feed summaries carry the cover used as the card thumbnail', () {
    final row = ArticleSummary.fromJson({
      'articleId': 'a',
      'title': 'Tin',
      'coverObjectKey': '0b6f1c1e-2f3a-4c5d-8e9f-0a1b2c3d4e5f',
    });
    expect(ArticleCoverImage.canShow(row.coverObjectKey), isTrue);
    expect(ArticleCoverImage.canShow(null), isFalse);
  });
}
