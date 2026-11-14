import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';

import '../pages/connection_pages_helpers.dart';

class ConnectionOverviewContent extends StatelessWidget {
  const ConnectionOverviewContent({
    super.key,
    required this.incoming,
    required this.connection,
    required this.own,
  });

  final bool incoming;
  final Connection connection;
  final String own;

  @override
  Widget build(BuildContext context) {
    final incoming = this.incoming;
    final connection = this.connection;
    final own = this.own;
    return DFactGroup([
      (
        icon: Icons.send_outlined,
        label: incoming ? 'Đối tác gửi lời mời' : 'Doanh nghiệp của bạn gửi lời mời',
        value: when(connection.requestedAt),
        onTap: null,
      ),
      if (connection.connectedAt != null)
        (
          icon: Icons.handshake_outlined,
          label: 'Lần đầu kết nối',
          value: when(connection.connectedAt),
          onTap: null,
        ),
      if (connection.partnerIndustries.isNotEmpty)
        (
          icon: Icons.category_outlined,
          label: 'Ngành nghề',
          value: connection.partnerIndustries.join(', '),
          onTap: null,
        ),
      (
        icon: Icons.apartment_outlined,
        label: 'Hồ sơ đối tác',
        value: 'Xem hồ sơ doanh nghiệp',
        onTap: () =>
            connectionOpenFromSheet(context, networkingCompanyPath(connection.counterpartOf(own))),
      ),
    ]);
  }
}
