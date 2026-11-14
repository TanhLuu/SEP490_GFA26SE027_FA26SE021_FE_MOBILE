export '../../../../core/widgets/status_palette.dart' show supportStatusColor;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/access_context.dart';
import '../../../../core/utils/date_format.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';

/// The owner's company as IAM resolved it; never taken from a route parameter.
String? supportOwnerCompany(BuildContext context) {
  final access = context.read<AuthBloc>().state.access;
  return access is ResolvedAccess && access.scopeType == 'COMPANY' ? access.scopeId : null;
}

/// `HH:mm` today, otherwise `dd/MM HH:mm` (Vietnam time).
String supportWhen(String iso) => formatConversationTime(DateTime.tryParse(iso));
