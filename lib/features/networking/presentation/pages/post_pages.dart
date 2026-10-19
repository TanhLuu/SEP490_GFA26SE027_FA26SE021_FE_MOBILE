import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/domain/community_models.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/trade_details.dart';
import '../../domain/networking_models.dart';
import '../widgets/trade_fields.dart';
import '../widgets/post_expiry_fields.dart';
import '../widgets/trade_details.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';
import '../../../../app/router/business_shell.dart';

const _statuses = {
  'DRAFT': 'Bản nháp',
  'ACTIVE': 'Đang hiển thị',
  'PAUSED': 'Tạm dừng',
  'CLOSED': 'Đã đóng',
};

class OwnPostsPage extends StatelessWidget {
  const OwnPostsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PagedCubit<BusinessNeed>(
      (page) => context.read<NetworkingRepository>().myPosts(ownCompanyId(context), page),
    )..refresh(),
    child: Builder(
      builder: (context) => Scaffold(
        appBar: businessAppBar(
          context,
          AppBar(
            title: const Text('Bài đăng của tôi'),
            actions: [
              TextButton(
                onPressed: () async {
                  await context.push('$networkingMyPostsPath/new');
                  if (context.mounted) await context.read<PagedCubit<BusinessNeed>>().refresh();
                },
                child: const Text('Đăng bài'),
              ),
            ],
          ),
        ),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có bài đăng',
          emptyMessage: 'Đăng nhu cầu muốn mua hoặc muốn bán để tìm đối tác.',
          itemBuilder: (context, post) => Card(
            child: ListTile(
              title: Text(post.title),
              subtitle: Text(
                '${needTypeLabels[post.needType] ?? post.needType} · ${_statuses[post.displayStatus] ?? post.displayStatus}${post.expiresAt == null ? '' : '\nKết thúc: ${when(post.expiresAt)}'}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await context.push(
                  '$networkingMyPostsPath/${Uri.encodeComponent(post.businessNeedId)}',
                );
                if (context.mounted) await context.read<PagedCubit<BusinessNeed>>().refresh();
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class PostEditorPage extends StatelessWidget {
  const PostEditorPage({super.key, this.postId, this.copyFrom});
  final String? postId, copyFrom;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng của tôi',
    child: (context, association) => BlocProvider(
      create: (_) => LoadCubit<BusinessNeed?>(
        () async => postId == null && copyFrom == null
            ? null
            : await context.read<NetworkingRepository>().ownPost(
                ownCompanyId(context),
                postId ?? copyFrom!,
              ),
      )..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(postId == null ? 'Đăng bài B2B' : 'Quản lý bài đăng')),
          body: BlocBuilder<LoadCubit<BusinessNeed?>, LoadState<BusinessNeed?>>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.failure != null) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  child: FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!),
                    onRetry: context.read<LoadCubit<BusinessNeed?>>().load,
                  ),
                );
              }
              return BlocProvider(
                create: (_) => CommandCubit<BusinessNeed>(),
                child: _PostForm(
                  key: ValueKey(state.data?.version),
                  post: postId == null ? null : state.data,
                  copy: postId == null ? state.data : null,
                  association: association,
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _PostForm extends StatefulWidget {
  const _PostForm({super.key, required this.post, this.copy, required this.association});
  final BusinessNeed? post, copy;
  final CommunityAssociation association;
  @override
  State<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends State<_PostForm> {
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
  late String _type = (widget.post ?? widget.copy)?.needType ?? 'BUY';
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
    final delay = left > const Duration(days: 20)
        ? const Duration(days: 20)
        : left + const Duration(milliseconds: 50);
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

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_scopes.isEmpty) {
      setState(() => _error = 'Chọn ít nhất một hiệp hội.');
      return;
    }
    final trade = _trade.currentState?.readInput();
    final expiry = _expiry.currentState?.readInput();
    if (trade == null || expiry == null) return;
    setState(() => _error = null);
    final input = <String, Object?>{
      'trade': trade,
      ...expiry,
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'needType': _type,
      'associationScopeTenantIds': _scopes.toList(),
      if (widget.post != null) 'expectedVersion': widget.post!.version,
    };
    final repo = context.read<NetworkingRepository>();
    final company = ownCompanyId(context);
    final ok = await context.read<CommandCubit<BusinessNeed>>().run(
      () => repo.savePost(company, widget.post?.businessNeedId, input),
    );
    if (ok && mounted) context.pop(true);
  }

  Future<void> _transition(String action, String label) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label bài đăng?'),
        content: const Text(
          'Thao tác áp dụng cho bài đã lưu. Nội dung đang sửa chưa được lưu sẽ không được gửi.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(label)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final repo = context.read<NetworkingRepository>();
    final company = ownCompanyId(context);
    final ok = await context.read<CommandCubit<BusinessNeed>>().run(
      () => action == 'renew-display'
          ? repo.changePostExpiry(company, widget.post!)
          : repo.transitionPost(company, widget.post!, action),
    );
    if (ok && mounted) await context.read<LoadCubit<BusinessNeed?>>().load();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CommandCubit<BusinessNeed>, CommandState<BusinessNeed>>(
    builder: (context, command) {
      final post = widget.post;
      final busy = command.busy;
      final conflict = command.failure != null && isVersionConflict(command.failure!);
      final associations = context
          .read<CommunityScopeCubit>()
          .state
          .associations
          .where((a) => a.membershipStatus == 'ACTIVE')
          .toList();
      if (post?.displayStatus == 'CLOSED') {
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Text(post!.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.s3),
            const Text('Đã đóng'),
            if (post.expiresAt != null) Text('Kết thúc hiển thị: ${when(post.expiresAt)}'),
            const SizedBox(height: AppSpacing.s4),
            Text(post.description),
            BusinessTradeDetails(need: post),
            const SizedBox(height: AppSpacing.s4),
            FilledButton(
              onPressed: () => context.push(
                '$networkingMyPostsPath/new?copyFrom=${Uri.encodeComponent(post.businessNeedId)}',
              ),
              child: const Text('Đăng lại'),
            ),
          ],
        );
      }
      return Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (post != null)
              Text('Trạng thái: ${_statuses[post.displayStatus] ?? post.displayStatus}'),
            if (post?.expiresAt != null) Text('Kết thúc hiển thị: ${when(post!.expiresAt)}'),
            const SizedBox(height: AppSpacing.s3),
            const Text('Bạn muốn làm gì?'),
            const SizedBox(height: AppSpacing.s2),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'BUY', label: Text('Muốn mua')),
                ButtonSegment(value: 'SELL', label: Text('Muốn bán')),
              ],
              selected: {_type},
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(0, AppSpacing.minTouchTarget)),
              ),
              onSelectionChanged: _editable && !busy && !conflict
                  ? (values) => setState(() => _type = values.single)
                  : null,
            ),
            const SizedBox(height: AppSpacing.s4),
            TextFormField(
              controller: _title,
              enabled: _editable && !busy && !conflict,
              maxLength: 250,
              decoration: const InputDecoration(labelText: 'Tiêu đề'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Nhập tiêu đề.' : null,
            ),
            TextFormField(
              controller: _description,
              enabled: _editable && !busy && !conflict,
              maxLines: 5,
              maxLength: 4000,
              decoration: const InputDecoration(
                labelText: 'Mô tả',
                hintText: 'Nhu cầu, quy cách, kỹ thuật hoặc chứng nhận cần có.',
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Nhập nội dung.' : null,
            ),
            const SizedBox(height: AppSpacing.s3),
            if (associations.length == 1 &&
                _scopes.length == 1 &&
                _scopes.contains(associations.single.tenantId))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                child: Text('Đăng trong ${associations.single.name}'),
              )
            else ...[
              const Text('Hiệp hội đăng bài'),
              for (final a in associations)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.name),
                  value: _scopes.contains(a.tenantId),
                  onChanged: _editable && !busy && !conflict
                      ? (v) => setState(() {
                          if (v == true) {
                            _scopes.add(a.tenantId);
                          } else {
                            _scopes.remove(a.tenantId);
                          }
                        })
                      : null,
                ),
            ],
            const SizedBox(height: AppSpacing.s3),
            BusinessTradeFields(
              key: _trade,
              initial: (widget.post ?? widget.copy)?.trade ?? const TradeDetails(),
              unitName: (widget.post ?? widget.copy)?.unitName,
              buying: _type == 'BUY',
              enabled: _editable && !busy && !conflict,
            ),
            const SizedBox(height: AppSpacing.s4),
            PostExpiryFields(
              key: _expiry,
              initial: widget.post?.expiresAt,
              published: post != null && post.status != 'DRAFT',
              enabled: _editable && !busy && !conflict,
            ),
            const SizedBox(height: AppSpacing.s4),
            if (_error != null) InlineAlert(tone: AlertTone.danger, message: _error!),
            if (command.failure != null) ...[
              InlineAlert(tone: AlertTone.danger, message: networkingMessage(command.failure!)),
              if (isVersionConflict(command.failure!))
                TextButton(
                  onPressed: context.read<LoadCubit<BusinessNeed?>>().load,
                  child: const Text('Tải phiên bản mới nhất'),
                ),
            ],
            if (_editable)
              LoadingButton(
                label: post == null ? 'Lưu bản nháp' : 'Lưu thay đổi',
                loading: busy,
                onPressed: conflict ? null : _save,
              ),
            if (post != null) ...[
              if (['DRAFT', 'PAUSED'].contains(post.status))
                OutlinedButton(
                  onPressed: busy || conflict ? null : () => _transition('activate', 'Công bố'),
                  child: const Text('Công bố bài đăng'),
                ),
              if (post.status == 'ACTIVE' || post.status == 'PAUSED')
                OutlinedButton(
                  onPressed: busy || conflict
                      ? null
                      : () => _transition('renew-display', 'Gia hạn theo mặc định'),
                  child: const Text('Gia hạn theo mặc định'),
                ),
              if (post.status == 'ACTIVE')
                OutlinedButton(
                  onPressed: busy || conflict ? null : () => _transition('pause', 'Tạm dừng'),
                  child: const Text('Tạm dừng'),
                ),
              if (['DRAFT', 'ACTIVE', 'PAUSED'].contains(post.status))
                OutlinedButton(
                  onPressed: busy || conflict ? null : () => _transition('close', 'Đóng'),
                  child: const Text('Đóng bài đăng'),
                ),
            ],
          ],
        ),
      );
    },
  );
}

class SavedPostsPage extends StatelessWidget {
  const SavedPostsPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng đã lưu',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => PagedCubit<SavedPost>(
        (page) => context.read<NetworkingRepository>().savedPosts(
          ownCompanyId(context),
          page,
          tenantId: association.tenantId,
        ),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Bài đăng đã lưu'))),
        body: PagedListView<SavedPost>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa lưu bài đăng nào',
          emptyMessage: 'Bạn có thể lưu bài đăng quan tâm khi xem chi tiết.',
          itemBuilder: (context, post) => Card(
            child: ListTile(
              title: Text(post.title),
              onTap: () => context.push(networkingNeedPath(post.businessNeedId)),
              trailing: BlocProvider(
                create: (_) => CommandCubit<bool>(),
                child: BlocBuilder<CommandCubit<bool>, CommandState<bool>>(
                  builder: (context, state) => IconButton(
                    tooltip: 'Bỏ lưu',
                    icon: const Icon(Icons.bookmark_remove_outlined),
                    onPressed: state.busy
                        ? null
                        : () async {
                            final repo = context.read<NetworkingRepository>();
                            final company = ownCompanyId(context);
                            final ok = await context.read<CommandCubit<bool>>().run(() async {
                              await repo.unsavePost(company, post.savedPostId);
                              return true;
                            });
                            if (ok && context.mounted) {
                              await context.read<PagedCubit<SavedPost>>().refresh();
                            } else if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    networkingMessage(
                                      context.read<CommandCubit<bool>>().state.failure!,
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
