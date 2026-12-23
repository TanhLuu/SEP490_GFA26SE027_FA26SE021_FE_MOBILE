import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/membership/membership_api.dart' show membershipsPath;

/// The phone's Back on a section of the association space, like the arrow in its header, returns
/// to the association list instead of closing the app. A section opened over another page goes
/// back to that page as usual.
class CommunitySpaceBack extends StatelessWidget {
  const CommunitySpaceBack({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: ModalRoute.canPopOf(context) ?? true,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(membershipsPath);
    },
    child: child,
  );
}
