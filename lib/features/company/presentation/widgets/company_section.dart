import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

/// A titled part of the company page: a bold heading, its action, then the content on the page.
class CompanySection extends StatelessWidget {
  const CompanySection({super.key, required this.title, this.trailing, required this.children});
  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 22,
                    height: 28 / 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.3,
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 4),
        ...children,
      ],
    ),
  );
}
