import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ReportSupportProblem extends StatelessWidget {
  const ReportSupportProblem({
    super.key,
    required this.category,
    required this.relatedId,
    required this.tenantId,
    required this.source,
  });
  final String category;
  final String relatedId;
  final String tenantId;
  final String source;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.help_outline),
    label: const Text('Báo vấn đề'),
    onPressed: () => context.push(
      Uri(
        path: '/support',
        queryParameters: {
          'issue': category,
          'relatedId': relatedId,
          'associationId': tenantId,
          'source': source,
        },
      ).toString(),
    ),
  );
}
