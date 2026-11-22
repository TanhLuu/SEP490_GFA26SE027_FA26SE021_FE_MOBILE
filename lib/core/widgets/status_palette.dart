import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import 'status_tone.dart';

StatusTone statusToneOf(String value) => switch (value) {
  'ACTIVE' ||
  'APPROVED' ||
  'PAID' ||
  'SUCCEEDED' ||
  'ACCEPTED' ||
  'CONNECTED' ||
  'RESPONDED' => StatusTone.success,
  'PENDING_FEE' ||
  'PENDING' ||
  'SUBMITTED' ||
  'UNDER_REVIEW' ||
  'AWAITING_OWNER' ||
  'NEED_MORE_INFO' ||
  'ISSUED' ||
  'OPEN' ||
  'PROCESSING' ||
  'REQUESTED' ||
  'CREATED' => StatusTone.warning,
  'REJECTED' ||
  'SUSPENDED' ||
  'FAILED' ||
  'CANCELLED' ||
  'VOID' ||
  'DECLINED' ||
  'BLOCKED' ||
  'EXPIRED' => StatusTone.danger,
  _ => StatusTone.neutral,
};

Color statusWordColor(String status) => switch (status) {
  'ACTIVE' ||
  'APPROVED' ||
  'PAID' ||
  'SUCCEEDED' ||
  'ACCEPTED' ||
  'CONNECTED' ||
  'CONFIRMED' ||
  'RESPONDED' ||
  'OPEN' => AppColors.success,
  'PENDING' ||
  'PENDING_FEE' ||
  'PROPOSED' ||
  'SUBMITTED' ||
  'UNDER_REVIEW' ||
  'REQUESTED' ||
  'PAUSED' ||
  'DRAFT' => AppColors.warningText,
  'REJECTED' ||
  'CANCELLED' ||
  'DECLINED' ||
  'EXPIRED' ||
  'NO_SHOW' ||
  'BLOCKED' ||
  'FAILED' ||
  'DISCONNECTED' => AppColors.dangerAction,
  _ => AppColors.textSecondary,
};

Color statusDotColor(StatusTone tone) => switch (tone) {
  StatusTone.success => AppColors.success,
  StatusTone.warning => AppColors.warning,
  StatusTone.danger => AppColors.danger,
  StatusTone.info => AppColors.info,
  StatusTone.neutral => AppColors.textMuted,
};

Color statusTextColor(StatusTone tone) => switch (tone) {
  StatusTone.success => AppColors.success,
  StatusTone.warning => AppColors.warningText,
  StatusTone.danger => AppColors.dangerAction,
  StatusTone.info => AppColors.link,
  StatusTone.neutral => AppColors.textSecondary,
};

Color supportStatusColor(String status) => switch (status) {
  'OPEN' => AppColors.warningText,
  'IN_PROGRESS' => AppColors.link,
  'RESOLVED' => AppColors.success,
  _ => AppColors.textSecondary,
};
