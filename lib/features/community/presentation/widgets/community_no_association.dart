import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../app/theme/app_spacing.dart';

import '../../domain/community_messages.dart';

import '../bloc/community_blocs.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/business_shell.dart' show ShellScope;
import 'package:bizconnect_mobile/features/membership/membership_api.dart' show intakePath;
import 'failure_notice.dart';
import 'empty_notice.dart';

/// No association to show yet. The list was read when the app opened, so it is read again when
/// this page shows, when the user comes back to the app or another tab, and on pull-to-refresh:
/// a membership accepted or paid meanwhile then appears without restarting the app.
class CommunityNoAssociation extends StatefulWidget {
  const CommunityNoAssociation({super.key, required this.title, required this.scope});
  final String title;
  final CommunityScopeState scope;
  @override
  State<CommunityNoAssociation> createState() => _NoAssociationState();
}

class _NoAssociationState extends State<CommunityNoAssociation> with WidgetsBindingObserver {
  String? _location;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final location = ShellScope.maybeOf(context)?.location;
    if (_location != null && location != _location) _reload();
    _location = location;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final bloc = context.read<CommunityScopeBloc>();
    if (bloc.state.associations.isEmpty) await bloc.ask(CommunityScopeLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    return Scaffold(
      appBar: dLargeTitleBar(widget.title),
      body: RefreshIndicator(
        onRefresh: () => context.read<CommunityScopeBloc>().ask(CommunityScopeLoadRequested()),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (scope.loading) const LinearProgressIndicator(),
            if (scope.failure != null)
              FailureNotice(
                failure: scope.failure!,
                message: communityMessage(scope.failure!),
                onRetry: () =>
                    context.read<CommunityScopeBloc>().add(CommunityScopeLoadRequested()),
              ),
            if (!scope.loading && scope.failure == null) ...[
              const EmptyNotice(
                title: 'Doanh nghiệp chưa tham gia hiệp hội nào',
                message:
                    'Bản tin, sự kiện và thị trường hiển thị theo hiệp hội mà doanh nghiệp là hội viên. '
                    'Nếu bạn vừa được nhận vào hiệp hội, kéo xuống để tải lại.',
              ),
              const SizedBox(height: AppSpacing.s3),
              OutlinedButton(
                onPressed: () =>
                    context.read<CommunityScopeBloc>().add(CommunityScopeLoadRequested()),
                child: const Text('Tải lại'),
              ),
              TextButton(
                onPressed: () => context.go(intakePath),
                child: const Text('Tìm hiệp hội để tham gia'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
