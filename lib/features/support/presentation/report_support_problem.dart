import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ReportSupportProblem extends StatelessWidget {
  const ReportSupportProblem({super.key, required this.tenantId});
  final String tenantId;
  @override
  Widget build(BuildContext context) => TextButton(
    child: const Text('Báo vấn đề'),
    onPressed: () => context.push(
      Uri(path: '/support', queryParameters: {'associationId': tenantId}).toString(),
    ),
  );
}
