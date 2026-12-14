import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/router/business_shell.dart' show ShellScope;
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/d_list.dart';
import '../../domain/community_association.dart';
import '../bloc/community_blocs.dart';
import 'business_association_bar.dart';
import 'empty_notice.dart';

class CommunityUnavailable extends StatelessWidget {
  const CommunityUnavailable({
    super.key,
    required this.title,
    required this.association,
    this.fixedScope = false,
  });
  final String title;
  final CommunityAssociation association;
  final bool fixedScope;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: dLargeTitleBar(title),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      children: [
        if (fixedScope)
          Text(association.name)
        else
          BusinessAssociationBar(location: ShellScope.maybeOf(context)?.location ?? '/home'),
        EmptyNotice(
          title: association.associationStatus.isEmpty
              ? 'Chưa xác nhận trạng thái hiệp hội'
              : 'Hiệp hội đang tạm ngưng',
          message: association.associationStatus.isEmpty
              ? 'Vui lòng tải lại để kiểm tra kết nối.'
              : fixedScope
              ? 'Nội dung sẽ mở lại khi hiệp hội hoạt động trở lại.'
              : 'Nội dung cộng đồng sẽ mở lại khi hiệp hội hoạt động trở lại. Bạn có thể chọn hiệp hội khác để tiếp tục.',
        ),
        OutlinedButton(
          onPressed: () => context.read<CommunityScopeBloc>().add(CommunityScopeLoadRequested()),
          child: const Text('Tải lại'),
        ),
      ],
    ),
  );
}
