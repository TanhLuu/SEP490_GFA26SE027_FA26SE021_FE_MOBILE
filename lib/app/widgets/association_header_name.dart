import '../theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../../features/community/presentation/widgets/business_association_bar.dart';

import '../../features/community/domain/community_models.dart' show CommunityAssociation;

class AssociationHeaderName extends StatelessWidget {
  const AssociationHeaderName({
    super.key,
    required this.several,
    required this.location,
    required this.association,
    required this.nameStyle,
  });

  final bool several;
  final String location;
  final CommunityAssociation association;
  final TextStyle nameStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Semantics(
        header: true,
        button: several,
        child: GestureDetector(
          onTap: several ? () => pickAssociation(context, location) : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  association.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: nameStyle,
                ),
              ),
              if (several)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 24,
                    color: AppColors.isDark ? AppColors.onBrandMuted : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
