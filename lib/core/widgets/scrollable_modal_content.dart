import 'package:flutter/material.dart';
import '../../app/theme/app_spacing.dart';

/// A bounded picker/detail sheet whose header can scroll when a keyboard or large text leaves
/// little vertical space. Existing list widgets keep their own paging and scroll controllers.
class ScrollableModalContent extends StatelessWidget {
  const ScrollableModalContent({
    super.key,
    required this.header,
    required this.body,
    this.heightFactor = .75,
  });
  final List<Widget> header;
  final Widget body;
  final double heightFactor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * heightFactor,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            sliver: SliverToBoxAdapter(
              child: Column(
                spacing: AppSpacing.s3,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: header,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              AppSpacing.screen,
            ),
            sliver: SliverFillRemaining(child: body),
          ),
        ],
      ),
    ),
  );
}
