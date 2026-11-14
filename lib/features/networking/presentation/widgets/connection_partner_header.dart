import 'package:bizconnect_mobile/features/company/company_api.dart';

import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';

class ConnectionOverviewActions extends StatelessWidget {
  const ConnectionOverviewActions({
    super.key,
    required this.connection,
    required this.own,
    required this.name,
  });

  final Connection connection;
  final String own;
  final String name;

  @override
  Widget build(BuildContext context) {
    final connection = this.connection;
    final own = this.own;
    final name = this.name;
    return Row(
      children: [
        CompanyAvatar(companyId: connection.counterpartOf(own), name: name, size: 56),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 22,
                  height: 28 / 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                connectionStatusLabels[connection.status] ?? connection.status,
                style: AppTypography.bodySemiBold.copyWith(color: dStatusColor(connection.status)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
