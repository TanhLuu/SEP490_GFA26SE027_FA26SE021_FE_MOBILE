import '../bloc/join_counts_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';

import '../../../../app/theme/app_typography.dart';

import '../../domain/membership_repository.dart';

import '../membership_routes.dart';

import '../pages/membership_page_helpers.dart';

/// Finding an association, the requests sent and the invitations received: each row says what
/// it holds and how many, so the three are told apart before opening.
class MembershipJoinLinks extends StatefulWidget {
  const MembershipJoinLinks({super.key});

  @override
  State<MembershipJoinLinks> createState() => _JoinLinksState();
}

class _JoinLinksState extends State<MembershipJoinLinks> {
  late final _bloc = JoinCountsBloc(context.read<MembershipRepository>(), ownerCompanyId(context))
    ..add(const JoinCountsLoadRequested());
  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  /// Shown in a sheet: close it, then open the page under it.
  void _open(String path) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(path);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<JoinCountsBloc, JoinCountsState>(
    bloc: _bloc,
    builder: (context, state) {
      final links = [
        (
          icon: Icons.search_rounded,
          title: 'Tìm hiệp hội để tham gia',
          subtitle: 'Xem các hiệp hội trên BizConnect và gửi yêu cầu gia nhập',
          count: null as int?,
          onTap: () => _open(intakePath),
        ),
        (
          icon: Icons.outbox_outlined,
          title: 'Yêu cầu đã gửi',
          subtitle: 'Hồ sơ doanh nghiệp đã nộp và kết quả duyệt của hiệp hội',
          count: state.requests as int?,
          onTap: () => _open(applicationsPath),
        ),
        (
          icon: Icons.mail_outline_rounded,
          title: 'Lời mời đã nhận',
          subtitle: 'Hiệp hội mời doanh nghiệp tham gia; chấp nhận hoặc từ chối',
          count: state.invitations as int?,
          onTap: () => _open(invitationsPath),
        ),
      ];
      return Material(
        color: AppColors.card,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, link) in links.indexed) ...[
              if (index > 0) Divider(height: 1, indent: 54, color: AppColors.border),
              InkWell(
                onTap: link.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(link.icon, size: 22, color: AppColors.textPrimary),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              link.title,
                              style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(link.subtitle, style: AppTypography.caption),
                          ],
                        ),
                      ),
                      if (link.count != null)
                        if (link.count! >= 0)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              link.count.toString(),
                              style: AppTypography.bodySemiBold.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
