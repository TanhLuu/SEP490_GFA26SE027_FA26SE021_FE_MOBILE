import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

/// Where a connection with a company stands, as a small pill that opens it.
class DiscoveryConnectionStatePill extends StatelessWidget {
  const DiscoveryConnectionStatePill({super.key, required this.connection});
  final CompanyConnection connection;

  @override
  Widget build(BuildContext context) {
    final connected = connection.status == 'CONNECTED';
    final label = connected
        ? 'Nhắn tin'
        : connection.status == 'PENDING'
        ? (connection.isIncoming ? 'Phản hồi' : 'Đã mời')
        : 'Xem';
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: AppTypography.bodySemiBold.copyWith(fontSize: 14),
      ),
      onPressed: () => context.push(
        '${networkingConnectionPath(connection.connectionId)}${connected ? '?tab=messages' : ''}',
      ),
      child: Text(label),
    );
  }
}
