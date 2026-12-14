import '../../../../core/bloc/command_bloc.dart';
import '../../../../core/bloc/load_bloc.dart';
import '../bloc/post_editor_bloc.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/widgets/app_ui.dart' show SegmentedChoice;
import '../../../../core/widgets/d_list.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/domain/community_models.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:bizconnect_mobile/features/membership/membership_api.dart' show AssociationTint;

import '../../domain/networking_messages.dart';
import '../../domain/trade_details.dart';
import '../../domain/networking_models.dart';
import 'trade_fields.dart';
import 'post_expiry_fields.dart';
import 'product_category_picker.dart';
import 'business_trade_details.dart';
import '../networking_paths.dart';

import '../pages/post_pages_helpers.dart';

part 'post_form_actions.dart';
part 'post_form_list.dart';
part 'post_status_line.dart';
part 'post_content_fields.dart';
part 'post_scope_fields.dart';
part 'post_status_actions.dart';
part 'post_feedback.dart';
part 'post_category_fields.dart';

class PostForm extends StatefulWidget {
  const PostForm({super.key, required this.post, this.copy, required this.association});
  final BusinessNeed? post, copy;
  final CommunityAssociation association;
  @override
  State<PostForm> createState() => _PostFormState();
}

class _PostFormState extends State<PostForm> {
  final _form = GlobalKey<FormState>();
  final _trade = GlobalKey<BusinessTradeFieldsState>();
  final _expiry = GlobalKey<PostExpiryFieldsState>();
  Timer? _expiryTimer;
  late final TextEditingController _title = TextEditingController(
    text: (widget.post ?? widget.copy)?.title,
  );
  late final TextEditingController _description = TextEditingController(
    text: (widget.post ?? widget.copy)?.description,
  );

  /// A repost starts from the source terms without an ended delivery window.
  TradeDetails get _initialTrade =>
      widget.post?.trade ?? widget.copy?.trade.forRepost(DateTime.now()) ?? const TradeDetails();
  late String _type = (widget.post ?? widget.copy)?.needType ?? 'BUY';
  late String? _categoryId = (widget.post ?? widget.copy)?.productCategory?.id;
  late final Set<String> _scopes = widget.post == null
      ? {widget.association.tenantId}
      : widget.post!.associationScopeTenantIds.toSet();
  String? _error;
  bool get _editable =>
      widget.post == null || ['DRAFT', 'ACTIVE', 'PAUSED'].contains(widget.post!.displayStatus);
  @override
  void initState() {
    super.initState();
    _scheduleExpiry();
  }

  void _scheduleExpiry() {
    final deadline = widget.post?.expiresAt;
    if (deadline == null || !['ACTIVE', 'PAUSED'].contains(widget.post?.displayStatus)) return;
    final left = deadline.difference(DateTime.now());
    final extensionBoundary = left - const Duration(days: defaultPostLifetimeDays);
    final untilChange = extensionBoundary.isNegative ? left : extensionBoundary;
    final delay = untilChange > const Duration(days: 20)
        ? const Duration(days: 20)
        : untilChange + const Duration(milliseconds: 50);
    _expiryTimer = Timer(delay, () {
      if (mounted) {
        setState(() {});
        _scheduleExpiry();
      }
    });
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  List<CommunityAssociation> get _associations => context
      .read<CommunityScopeBloc>()
      .state
      .associations
      .where((a) => a.communityAvailable && a.membershipStatus == 'ACTIVE')
      .toList();
  Set<String> get _unavailable => _scopes.difference(_associations.map((a) => a.tenantId).toSet());
  void _toggleScope(String tenant, bool? selected) => setState(() {
    if (selected == true) {
      _scopes.add(tenant);
    } else {
      _scopes.remove(tenant);
    }
  });
  void _update(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) => BlocBuilder<PostEditorBloc, CommandState<BusinessNeed>>(
    builder: (context, command) {
      final post = widget.post;
      final conflict = command.failure != null && isVersionConflict(command.failure!);
      if (post?.displayStatus == 'CLOSED') {
        return _PostFormList(post: post);
      }
      return Form(
        key: _form,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (post != null) _PostStatusLine(post: post),
            if (_unavailable.isNotEmpty) ...[
              Text(
                '${_unavailable.length} hiệp hội không còn khả dụng. Nếu chỉ bị tạm ngưng, bạn có thể chờ khôi phục hoặc gỡ khỏi bài để tiếp tục sửa.',
              ),
              TextButton(
                onPressed: command.busy
                    ? null
                    : () => _update(() => _scopes.removeAll(_unavailable)),
                child: const Text('Gỡ hiệp hội không khả dụng'),
              ),
            ],
            _PostScopeFields(
              associations: _associations,
              scopes: _scopes,
              enabled: _editable && !command.busy && !conflict,
              onToggle: _toggleScope,
            ),
            const DHeading('Bạn muốn làm gì?'),
            SegmentedChoice<String>(
              options: const [('BUY', 'Muốn mua'), ('SELL', 'Muốn bán')],
              selected: _type,
              onChanged: (value) {
                if (_editable && !command.busy && !conflict) setState(() => _type = value);
              },
            ),
            _PostContentFields(
              title: _title,
              description: _description,
              enabled: _editable && !command.busy && !conflict,
            ),
            const DHeading('Giao dịch'),
            BusinessTradeFields(
              key: _trade,
              initial: _initialTrade,
              unitName: (widget.post ?? widget.copy)?.unitName,
              packContentUnitName: (widget.post ?? widget.copy)?.packContentUnitName,
              buying: _type == 'BUY',
              enabled: _editable && !command.busy && !conflict,
            ),
            _PostCategoryFields(
              categoryId: _categoryId,
              enabled: _editable && !command.busy && !conflict,
              post: post,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            const DHeading('Thời gian hiển thị'),
            PostExpiryFields(
              key: _expiry,
              initial: widget.post?.expiresAt,
              published: post != null && post.status != 'DRAFT',
              enabled: _editable && !command.busy && !conflict,
            ),
            const SizedBox(height: AppSpacing.s4),
            _PostFeedback(
              error: _error,
              command: command,
              reload: () => context.read<LoadBloc<BusinessNeed?>>().add(LoadRequested()),
            ),
            if (_editable)
              LoadingButton(
                label: post == null ? 'Lưu bản nháp' : 'Lưu thay đổi',
                loading: command.busy,
                onPressed: conflict ? null : _save,
              ),
            if (post != null)
              _PostStatusActions(
                post: post,
                busy: command.busy,
                conflict: conflict,
                hasScope:
                    post.associationScopeTenantIds.isNotEmpty &&
                    post.associationScopeTenantIds.every(
                      (id) => _associations.any((a) => a.tenantId == id),
                    ),
                onTransition: _transition,
                onDelete: _delete,
              ),
          ],
        ),
      );
    },
  );
}
