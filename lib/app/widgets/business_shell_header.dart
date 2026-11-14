import 'package:flutter/material.dart';

import '../../features/community/presentation/widgets/business_association_bar.dart';

import '../theme/app_colors.dart';

import 'business_shell_helpers.dart';
import 'business_shell_header_content.dart';
import 'business_shell_group_tab.dart';

class BusinessShellHeader extends StatelessWidget {
  const BusinessShellHeader({
    super.key,
    required this.title,
    required this.leading,
    required this.actions,
    required this.location,
    required this.pills,
    required this.showAssociation,
  });

  final Widget? title;
  final Widget? leading;
  final List<Widget> actions;
  final String location;
  final List<BusinessNavItem> pills;
  final bool showAssociation;

  bool _active(BusinessNavItem item) => item.path == location;

  @override
  Widget build(BuildContext context) {
    // The page's own route decides; a sheet or dialog opened above it must not add a Back button.
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return ColoredBox(
      color: AppColors.scaffold,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(top: 8, bottom: pills.isEmpty ? 8 : 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BusinessShellHeaderContent(
                leading: leading,
                canPop: canPop,
                title: title,
                actions: actions,
                location: location,
              ),
              if (showAssociation)
                SizedBox(
                  height: businessShellAssociationHeight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BusinessAssociationBar(location: location, compact: true),
                    ),
                  ),
                ),
              if (pills.isNotEmpty)
                SizedBox(
                  height: businessShellTabsHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.border)),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: pills.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 22),
                      itemBuilder: (context, i) =>
                          BusinessShellGroupTab(item: pills[i], active: _active(pills[i])),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
