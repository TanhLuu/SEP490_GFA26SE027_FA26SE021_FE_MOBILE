import 'package:flutter/material.dart';

import '../widgets/community_widgets.dart';

import 'news_browser.dart';

class NewsListPage extends StatelessWidget {
  const NewsListPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Tin tức',
    child: (context, association) =>
        NewsBrowser(key: ValueKey(association.tenantId), tenantId: association.tenantId),
  );
}
