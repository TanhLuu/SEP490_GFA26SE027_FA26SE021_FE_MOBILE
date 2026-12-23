import 'package:flutter/material.dart';

import '../../../../core/widgets/app_ui.dart' show SegmentedChoice;
import 'recommendations_overview_page.dart';
import 'recommended_posts_page.dart';

/// "Gợi ý", both directions: the partners found for the own posts, and the posts of other companies
/// that the own posts were found for.
class SuggestionsPage extends StatefulWidget {
  const SuggestionsPage({super.key, this.posts = false});

  /// Which part opens first.
  final bool posts;

  @override
  State<SuggestionsPage> createState() => _SuggestionsPageState();
}

class _SuggestionsPageState extends State<SuggestionsPage> {
  late bool _posts = widget.posts;

  @override
  Widget build(BuildContext context) {
    final tabs = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SegmentedChoice<bool>(
        options: const [(false, 'Hợp với bài của tôi'), (true, 'Đang cần đến tôi')],
        selected: _posts,
        onChanged: (value) => setState(() => _posts = value),
      ),
    );
    return _posts ? RecommendedPostsPage(tabs: tabs) : RecommendationsOverviewPage(tabs: tabs);
  }
}
