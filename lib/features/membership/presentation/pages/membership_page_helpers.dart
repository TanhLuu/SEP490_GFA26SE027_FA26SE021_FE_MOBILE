import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/access_context.dart';

import 'package:bizconnect_mobile/features/auth/auth_api.dart';

String ownerCompanyId(BuildContext context) =>
    (context.read<AuthBloc>().state.access as ResolvedAccess).scopeId!;

const membershipApplicationStatuses = {
  'DRAFT': 'Bản nháp, chưa gửi',
  'SUBMITTED': 'Chờ hiệp hội duyệt',
  'APPROVED': 'Đã được chấp nhận',
  'REJECTED': 'Bị từ chối',
  'WITHDRAWN': 'Đã rút',
};
