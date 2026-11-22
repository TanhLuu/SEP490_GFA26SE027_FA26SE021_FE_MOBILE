import '../../core/widgets/auth_backdrop.dart' show AppearanceToggle;
import '../../features/notification/presentation/notification_pages.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

import '../theme/app_typography.dart';
import 'business_shell_helpers.dart';
import 'header_frame.dart';
import 'business_route_paths.dart';

class BusinessShellTitleRow extends StatelessWidget {
  const BusinessShellTitleRow({
    super.key,
    required this.leading,
    required this.canPop,
    required this.title,
    required this.actions,
    required this.location,
  });

  final Widget? leading;
  final bool canPop;
  final Widget? title;
  final List<Widget> actions;
  final String location;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: businessShellTitleRowHeight,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 16),
        child: Row(
          children: [
            if (leading != null || canPop) ...[
              leading == null
                  ? const HeaderFrame(child: BackButton())
                  : leading is BackButton || leading is IconButton
                  ? HeaderFrame(child: leading!)
                  : leading!,
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: title == null
                    ? const SizedBox.shrink()
                    : DefaultTextStyle(
                        style: AppTypography.screenTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Long titles shrink to fit rather than being cut off.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Semantics(header: true, child: title),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 8),
            IconTheme(
              data: IconThemeData(color: AppColors.textPrimary),
              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
            ),
            // Light/dark switch beside the bell; very narrow screens keep the room for the
            // page's own actions (the choice stays in Tài khoản).
            if (MediaQuery.sizeOf(context).width >= 360) ...[
              const SizedBox(width: 6),
              HeaderFrame(child: AppearanceToggle(color: AppColors.textPrimary)),
            ],
            // No bell on the inbox itself: it would stack a second inbox page.
            if (location != BusinessRoutePaths.notifications) ...[
              const SizedBox(width: 6),
              const HeaderFrame(child: NotificationBellButton()),
            ],
          ],
        ),
      ),
    );
  }
}
