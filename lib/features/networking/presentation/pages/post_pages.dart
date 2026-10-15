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
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

const _statuses = {
  'DRAFT': 'Bản nháp',
  'ACTIVE': 'Đang hiển thị',
  'PAUSED': 'Tạm dừng',
  'CLOSED': 'Đã đóng',
  'EXPIRED': 'Hết hạn',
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
        appBar: AppBar(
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
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có bài đăng',
          emptyMessage: 'Đăng nhu cầu muốn mua hoặc muốn bán để tìm đối tác.',
          itemBuilder: (context, post) => Card(
            child: ListTile(
              title: Text(post.title),
              subtitle: Text(
                '${needTypeLabels[post.needType] ?? post.needType} · ${_statuses[post.status] ?? post.status}',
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
  const PostEditorPage({super.key, this.postId});
  final String? postId;
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng của tôi',
    child: (context, association) => BlocProvider(
      create: (_) => LoadCubit<BusinessNeed?>(
        () async => postId == null
            ? null
            : await context.read<NetworkingRepository>().ownPost(ownCompanyId(context), postId!),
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
                  post: state.data,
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
  const _PostForm({super.key, required this.post, required this.association});
  final BusinessNeed? post;
  final CommunityAssociation association;
  @override
  State<_PostForm> createState() => _PostFormState();
}

class _PostFormState extends State<_PostForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.post?.title);
  late final TextEditingController _description = TextEditingController(
    text: widget.post?.description,
  );
  late String _type = widget.post?.needType ?? 'BUY';
  late String _visibility = widget.post?.visibility ?? 'ASSOCIATION_SCOPED';
  late final Set<String> _scopes = widget.post == null
      ? {widget.association.tenantId}
      : widget.post!.associationScopeTenantIds.toSet();
  late DateTime? _from = widget.post?.validFrom;
  late DateTime? _until = widget.post?.validUntil;
  String? _error;
  bool get _editable =>
      widget.post == null || ['DRAFT', 'ACTIVE', 'PAUSED'].contains(widget.post!.status);
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (['ASSOCIATION_SCOPED', 'CROSS_ASSOCIATION_OPT_IN'].contains(_visibility) &&
        _scopes.isEmpty) {
      setState(() => _error = 'Chọn ít nhất một hiệp hội.');
      return;
    }
    if (_from != null && _until != null && !_until!.isAfter(_from!)) {
      setState(() => _error = 'Ngày kết thúc phải sau ngày bắt đầu.');
      return;
    }
    setState(() => _error = null);
    final input = <String, Object?>{
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'needType': _type,
      'visibility': _visibility,
      'associationScopeTenantIds': _scopes.toList(),
      'validFrom': _from?.toUtc().toIso8601String(),
      'validUntil': _until?.toUtc().toIso8601String(),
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
      () => repo.transitionPost(company, widget.post!, action),
    );
    if (ok && mounted) await context.read<LoadCubit<BusinessNeed?>>().load();
  }

  Future<void> _date(bool from) async {
    final now = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 10),
      initialDate: (from ? _from : _until)?.toLocal() ?? now,
    );
    if (picked != null && mounted) {
      setState(() {
        if (from) {
          _from = picked;
        } else {
          _until = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CommandCubit<BusinessNeed>, CommandState<BusinessNeed>>(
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
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (post != null) Text('Trạng thái: ${_statuses[post.status] ?? post.status}'),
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
                  decoration: const InputDecoration(labelText: 'Nội dung'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Nhập nội dung.' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Loại bài đăng'),
                  items: needTypeLabels.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: _editable && !busy && !conflict
                      ? (v) => setState(() => _type = v!)
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _visibility,
                  decoration: const InputDecoration(labelText: 'Phạm vi hiển thị'),
                  items: const [
                    DropdownMenuItem(value: 'PRIVATE', child: Text('Chỉ doanh nghiệp tôi')),
                    DropdownMenuItem(
                      value: 'ASSOCIATION_SCOPED',
                      child: Text('Trong hiệp hội đã chọn'),
                    ),
                    DropdownMenuItem(
                      value: 'CROSS_ASSOCIATION_OPT_IN',
                      child: Text('Mở rộng liên hiệp hội'),
                    ),
                    DropdownMenuItem(value: 'PUBLIC', child: Text('Doanh nghiệp trên nền tảng')),
                  ],
                  onChanged: _editable && !busy && !conflict
                      ? (v) => setState(() => _visibility = v!)
                      : null,
                ),
                const SizedBox(height: AppSpacing.s3),
                const Text('Hiệp hội áp dụng quyền lợi và hạn mức'),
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
                for (final from in [true, false])
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: _editable && !busy && !conflict ? () => _date(from) : null,
                          child: Text(
                            '${from ? 'Từ ngày' : 'Đến ngày'}: ${when(from ? _from : _until)}',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Bỏ ngày đã chọn',
                        onPressed: _editable && !busy && !conflict
                            ? () => setState(() {
                                if (from) {
                                  _from = null;
                                } else {
                                  _until = null;
                                }
                              })
                            : null,
                        icon: const Icon(Icons.clear),
                      ),
                    ],
                  ),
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
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PagedCubit<SavedPost>(
      (page) => context.read<NetworkingRepository>().savedPosts(ownCompanyId(context), page),
    )..refresh(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Bài đăng đã lưu')),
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
  );
}
