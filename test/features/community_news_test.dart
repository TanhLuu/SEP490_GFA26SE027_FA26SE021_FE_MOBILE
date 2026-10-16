import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/presentation/widgets/article_content.dart';
import 'package:bizconnect_mobile/features/notification/domain/notification_models.dart';
import 'package:bizconnect_mobile/features/notification/presentation/notification_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('old article payloads stay plain text and new payloads preserve file references', () {
    final old = Article.fromJson({'articleId': 'a', 'title': 'Bài cũ', 'body': '**Nội dung**'});
    expect(old.bodyFormat, 'TEXT');
    final current = Article.fromJson({
      'articleId': 'a',
      'title': 'Bài mới',
      'body': 'Body',
      'bodyFormat': 'MARKDOWN',
      'coverObjectKey': 'f',
      'media': [
        {'mediaType': 'IMAGE', 'fileName': 'a.png', 'objectKey': 'f'},
      ],
    });
    expect(current.bodyFormat, 'MARKDOWN');
    expect(current.coverObjectKey, 'f');
    expect(current.media.single.objectKey, 'f');
  });
  test('read notifications preserve tenant and route to the correct association article', () {
    final row = InAppNotification.fromJson({
      'notificationId': 'n',
      'title': 'Tin',
      'body': 'Body',
      'topicCode': 'ARTICLE_PUBLISHED',
      'objectType': 'ARTICLE',
      'objectId': 'a',
      'tenantId': 't',
      'createdAt': '2026-10-15T00:00:00Z',
    });
    expect(notificationTarget(row), '/community/news/a?tenantId=t');
    expect(notificationTarget(row.read(DateTime.now())), '/community/news/a?tenantId=t');
  });
  testWidgets('formats Markdown without executing HTML or loading external images', (tester) async {
    const article = Article(
      articleId: 'a',
      title: 'Test',
      bodyFormat: 'MARKDOWN',
      body:
          '## Tiêu đề\n**Đậm** và *nghiêng*\n<script>bad()</script>\n![External](https://evil.invalid/image.png)',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ArticleContent(article: article, tenantId: 't'),
        ),
      ),
    );
    expect(find.text('Tiêu đề'), findsOneWidget);
    expect(find.text('Đậm và nghiêng'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('<script>bad()</script>'), findsOneWidget);
  });
}
