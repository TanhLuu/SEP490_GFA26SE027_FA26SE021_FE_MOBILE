import 'package:flutter/material.dart';

import '../../features/community/presentation/widgets/business_association_bar.dart';

import '../../features/community/domain/community_models.dart' show CommunityAssociation;

class BusinessShellAssociationHeaderSection extends StatelessWidget {
  const BusinessShellAssociationHeaderSection({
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
    final several = this.several;
    final location = this.location;
    final association = this.association;
    final nameStyle = this.nameStyle;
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
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 4),
                  child: Icon(Icons.expand_more_rounded, size: 24, color: Color(0xC7FFFFFF)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
