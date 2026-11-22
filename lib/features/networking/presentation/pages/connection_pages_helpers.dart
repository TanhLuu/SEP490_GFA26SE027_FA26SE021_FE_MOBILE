import '../../../../core/utils/date_format.dart';

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

void connectionOpenFromSheet(BuildContext context, String path) {
  final router = GoRouter.of(context);
  if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
  router.push(path);
}

bool connectionSameDay(DateTime? a, DateTime? b) => sameVietnamDay(a, b);

String connectionChatDate(DateTime? value) => formatVietnamDay(value);

String connectionChatTime(DateTime? value) => formatClock(value);
