import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../data/membership_repository.dart';

class AssociationAvailabilityNotice extends StatefulWidget {
  const AssociationAvailabilityNotice({super.key, required this.tenantId});
  final String tenantId;
  @override
  State<AssociationAvailabilityNotice> createState() => _AssociationAvailabilityNoticeState();
}

class _AssociationAvailabilityNoticeState extends State<AssociationAvailabilityNotice> {
  late Future<Json> _availability = context.read<MembershipRepository>().associationAvailability(
    widget.tenantId,
  );
  @override
  void didUpdateWidget(covariant AssociationAvailabilityNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    _availability = context.read<MembershipRepository>().associationAvailability(widget.tenantId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: _availability,
    builder: (context, snapshot) => textOf(snapshot.data ?? {}, 'status') == 'SUSPENDED'
        ? const InlineAlert(
            tone: AlertTone.warning,
            message:
                'Hiệp hội đang tạm đình chỉ. Bạn vẫn xem được thông tin và hóa đơn; hoạt động tại các hiệp hội khác không bị ảnh hưởng.',
          )
        : const SizedBox.shrink(),
  );
}
