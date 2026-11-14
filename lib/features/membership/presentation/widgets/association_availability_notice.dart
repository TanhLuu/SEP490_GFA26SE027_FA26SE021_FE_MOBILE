import '../bloc/association_availability_cubit.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/inline_alert.dart';
import '../../domain/membership_repository.dart';

class AssociationAvailabilityNotice extends StatefulWidget {
  const AssociationAvailabilityNotice({
    super.key,
    required this.tenantId,
    this.padding = EdgeInsets.zero,
  });
  final String tenantId;

  /// Space around the notice, only when it shows.
  final EdgeInsetsGeometry padding;
  @override
  State<AssociationAvailabilityNotice> createState() => _AssociationAvailabilityNoticeState();
}

class _AssociationAvailabilityNoticeState extends State<AssociationAvailabilityNotice> {
  late AssociationAvailabilityCubit _cubit = AssociationAvailabilityCubit(
    context.read<MembershipRepository>(),
    widget.tenantId,
  )..load();
  @override
  void didUpdateWidget(covariant AssociationAvailabilityNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tenantId != widget.tenantId) {
      _cubit.close();
      _cubit = AssociationAvailabilityCubit(context.read<MembershipRepository>(), widget.tenantId);
    }
    _cubit.load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AssociationAvailabilityCubit, LoadState<AssociationAvailability>>(
    bloc: _cubit,
    builder: (context, snapshot) => snapshot.data?.status == 'SUSPENDED'
        ? Padding(
            padding: widget.padding,
            child: const InlineAlert(
              tone: AlertTone.warning,
              message:
                  'Hiệp hội đang tạm đình chỉ. Bạn vẫn xem được thông tin và hóa đơn; hoạt động tại các hiệp hội khác không bị ảnh hưởng.',
            ),
          )
        : const SizedBox.shrink(),
  );
}
