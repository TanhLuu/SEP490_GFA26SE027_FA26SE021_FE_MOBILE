import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/verification_case_view.dart';
import '../../domain/verification_repository.dart';
import '../bloc/verification_bloc.dart';
import '../company_routes.dart';
import '../pages/verification_page_helpers.dart';

/// Once per sign-in (login or app start), a dialog when the company must still send documents: a
/// reverification opened by the platform admin, or by the system because a required document is missing.
/// The company page keeps showing the same request as a banner.
class RequiredDocumentsPrompt extends StatefulWidget {
  const RequiredDocumentsPrompt({
    super.key,
    required this.repository,
    required this.companyId,
    required this.session,
    required this.child,
  });

  final VerificationRepository repository;
  final String companyId;

  /// The sign-in this prompt belongs to; a new login or app start yields a new object.
  final Object session;
  final Widget child;

  @override
  State<RequiredDocumentsPrompt> createState() => _RequiredDocumentsPromptState();
}

class _RequiredDocumentsPromptState extends State<RequiredDocumentsPrompt>
    with WidgetsBindingObserver {
  // Per sign-in, the requests already shown: survives the shell being rebuilt while navigating, and a document type
  // the platform adds to the same request makes it a new one, so the dialog appears again.
  static final _shown = Expando<Set<String>>();
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the background: a request raised or extended meanwhile is shown without signing in again.
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void didUpdateWidget(RequiredDocumentsPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.session, widget.session)) _check();
  }

  Future<void> _check() async {
    if (widget.companyId.isEmpty || _checking) return;
    _checking = true;
    try {
      await _prompt(widget.session);
    } finally {
      _checking = false;
    }
  }

  Future<void> _prompt(Object session) async {
    final List<VerificationCaseView> views;
    try {
      views = await widget.repository.caseViews(widget.companyId);
    } catch (_) {
      // Not knowing is not a reason to interrupt; the company page still shows the request.
      return;
    }
    final request = views
        .where(
          (view) =>
              caseKind(view) == 'REVERIFICATION' &&
              caseStatus(view) == 'AWAITING_OWNER' &&
              // The owner's own optional documents are not a request to answer.
              !view.selfSubmitted &&
              // Optional documents past the deadline: the platform closes the request, nothing is left to do.
              (caseOf(view).enforced || !view.overdue),
        )
        .firstOrNull;
    if (request == null || !mounted || !identical(session, widget.session)) return;
    final codes = [for (final item in request.requestedDocuments) item.code]..sort();
    final shown = _shown[session] ??= <String>{};
    if (!shown.add('${caseOf(request).caseId}|${codes.join(',')}')) return;
    final names = [
      for (final item in request.requestedDocuments)
        if (item.name.isNotEmpty) item.name,
    ];
    final due = verificationDate(caseOf(request).dueAt);
    final open = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.assignment_late_outlined,
          color: request.overdue ? AppColors.danger : AppColors.warning,
        ),
        title: const Text('Cần bổ sung giấy tờ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              // Only a request for mandatory documents suspends the company (MSG87); an optional one only asks.
              switch ((request.overdue, caseOf(request).enforced)) {
                (true, true) =>
                  'Hạn nộp giấy tờ xác minh doanh nghiệp đã qua ($due). Doanh nghiệp bị tạm đình chỉ cho đến '
                      'khi hồ sơ được nộp và duyệt.',
                (false, true) =>
                  'Doanh nghiệp cần nộp giấy tờ xác minh trước $due. Quá hạn hoặc bị từ chối, '
                      'doanh nghiệp sẽ bị tạm đình chỉ.',
                (_, false) =>
                  'Doanh nghiệp được đề nghị bổ sung giấy tờ trước $due. Không nộp sẽ không bị tạm đình chỉ.',
              },
            ),
            if (names.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Cần nộp: ${names.join(', ')}.'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Để sau'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Nộp giấy tờ'),
          ),
        ],
      ),
    );
    if (open == true && mounted) await context.push(companyVerificationPath);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
