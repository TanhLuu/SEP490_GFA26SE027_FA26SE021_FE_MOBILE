import '../../../../core/bloc/load_bloc.dart';
import '../bloc/association_availability_bloc.dart';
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
  late AssociationAvailabilityBloc _bloc = AssociationAvailabilityBloc(
    context.read<MembershipRepository>(),
    widget.tenantId,
  )..add(LoadRequested());
  @override
  void didUpdateWidget(covariant AssociationAvailabilityNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tenantId != widget.tenantId) {
      _bloc.close();
      _bloc = AssociationAvailabilityBloc(context.read<MembershipRepository>(), widget.tenantId);
    }
    _bloc.add(LoadRequested());
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AssociationAvailabilityBloc, LoadState<AssociationAvailability>>(
    bloc: _bloc,
    builder: (context, snapshot) {
      final message = switch (snapshot.data?.status) {
        'SUSPENDED' =>
          'Hiệp hội đang tạm đình chỉ. Bạn vẫn xem được thông tin và hóa đơn; hoạt động tại các hiệp hội khác không bị ảnh hưởng.',
        'CLOSED' =>
          'Hiệp hội đã đóng trên BizConnect. Bạn vẫn xem được thông tin và hóa đơn; hoạt động tại các hiệp hội khác không bị ảnh hưởng.',
        _ => null,
      };
      if (message == null) return const SizedBox.shrink();
      return Padding(
        padding: widget.padding,
        child: InlineAlert(tone: AlertTone.warning, message: message),
      );
    },
  );
}
