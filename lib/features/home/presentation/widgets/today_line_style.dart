import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/today_plan.dart';

/// Icon and tint of a timeline line: deadlines and fees warm, meetings and events in the brand
/// colour, requests quiet.
({IconData icon, Color color}) todayLineStyle(TodayKind kind) => switch (kind) {
  TodayKind.meeting => (icon: Icons.handshake_outlined, color: AppColors.primary),
  TodayKind.event => (icon: Icons.event_outlined, color: AppColors.primary),
  TodayKind.vote => (icon: Icons.how_to_vote_outlined, color: AppColors.warning),
  TodayKind.survey => (icon: Icons.checklist_rounded, color: AppColors.warning),
  TodayKind.fee => (icon: Icons.receipt_long_outlined, color: AppColors.warning),
  TodayKind.plan => (icon: Icons.workspace_premium_outlined, color: AppColors.warning),
  TodayKind.term => (icon: Icons.autorenew_rounded, color: AppColors.warning),
  TodayKind.post => (icon: Icons.campaign_outlined, color: AppColors.warning),
  TodayKind.connection => (icon: Icons.person_add_alt_1_outlined, color: AppColors.textSecondary),
  TodayKind.application => (icon: Icons.edit_note_rounded, color: AppColors.textSecondary),
  TodayKind.invitation => (icon: Icons.mail_outline_rounded, color: AppColors.textSecondary),
  TodayKind.documents => (icon: Icons.assignment_late_outlined, color: AppColors.danger),
  TodayKind.suspension => (icon: Icons.pause_circle_outline_rounded, color: AppColors.danger),
};

/// Opens a line; association pages are read in the line's association, so it is selected first.
Future<void> openTodayItem(BuildContext context, TodayItem item) =>
    openInAssociation(context, item.tenantId, item.path);

/// Opens [path] after selecting the association [tenantId] (when given) for community pages.
Future<void> openInAssociation(BuildContext context, String? tenantId, String path) async {
  if (tenantId != null) {
    CommunityScopeBloc? scope;
    try {
      scope = context.read<CommunityScopeBloc>();
    } on ProviderNotFoundException {
      // No community scope in this tree (tests): the page opens in its default association.
    }
    if (scope != null) {
      // Selecting needs the list, which the first screen using it loads.
      if (scope.state.associations.isEmpty) {
        try {
          await scope.ask(CommunityScopeLoadRequested());
        } catch (_) {
          // The page then opens in its default association.
        }
        if (!context.mounted) return;
      }
      scope.add(CommunityScopeSelectRequested(tenantId));
    }
  }
  if (context.mounted) await context.push(path);
}
