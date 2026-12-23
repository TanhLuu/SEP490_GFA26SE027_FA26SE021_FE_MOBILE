import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

import '../networking_paths.dart';

import 'discovery_tool_button.dart';
import 'discovery_new_recommendations_badge.dart';

class NetworkingToolGrid extends StatelessWidget {
  const NetworkingToolGrid({
    super.key,
    required this.tools,
    required this.tenantId,
    required this.open,
  });
  final ValueChanged<String> open;

  final List<({IconData icon, String path, String title})> tools;
  final String tenantId;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 12), child: _grid()),
  );

  Widget _grid() {
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = (bounds.maxWidth - 3 * 6) / 4;
        return Wrap(
          spacing: 6,
          runSpacing: 14,
          children: [
            for (final tool in tools)
              SizedBox(
                width: width,
                child: DiscoveryToolButton(
                  icon: tool.icon,
                  label: tool.title,
                  onTap: () => open(tool.path),
                  badge: tool.path == networkingRecommendationsPath
                      ? DiscoveryNewRecommendationsBadge(
                          key: ValueKey(tenantId),
                          tenantId: tenantId,
                        )
                      : null,
                ),
              ),
          ],
        );
      },
    );
  }
}
