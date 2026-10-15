import 'dart:async';
import '../widgets/recommendation_explanation.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/domain/community_models.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';

/// `/networking`: B2B hub for the Company in the selected association.
class NetworkingHomePage extends StatelessWidget {
  const NetworkingHomePage({super.key});

  static const _sections = [
    (path: '/networking/ai-assistant', title: 'Trợ lý AI', icon: Icons.chat_bubble_outline),
    (path: networkingCompaniesPath, title: 'Danh bạ doanh nghiệp', icon: Icons.storefront_outlined),
    (path: networkingNeedsPath, title: 'Bài đăng B2B', icon: Icons.campaign_outlined),
    (
      path: networkingRecommendationsPath,
      title: 'Gợi ý đối tác (AI)',
      icon: Icons.auto_awesome_outlined,
    ),
    (
      path: networkingRecommendedPostsPath,
      title: 'Bài đăng phù hợp (AI)',
      icon: Icons.recommend_outlined,
    ),
    (path: networkingMyPostsPath, title: 'Bài đăng của tôi', icon: Icons.edit_note),
    (path: networkingSavedPostsPath, title: 'Bài đăng đã lưu', icon: Icons.bookmark_outline),
    (path: networkingConnectionsPath, title: 'Kết nối & trao đổi', icon: Icons.handshake_outlined),
    (path: networkingMeetingsPath, title: 'Lịch hẹn', icon: Icons.event_available_outlined),
    (path: networkingCardsPath, title: 'Danh thiếp số (QR)', icon: Icons.qr_code_2_outlined),
  ];

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Giao thương',
    child: (context, association) => Scaffold(
      appBar: AppBar(title: const Text('Giao thương B2B')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          _AssociationSelector(current: association),
          const SizedBox(height: AppSpacing.s3),
          for (final section in _sections)
            Card(
              child: ListTile(
                leading: Icon(section.icon),
                title: Text(section.title),
                trailing: section.path == networkingRecommendationsPath
                    ? _NewRecommendationsBadge(
                        key: ValueKey(association.tenantId),
                        tenantId: association.tenantId,
                      )
                    : const Icon(Icons.chevron_right),
                onTap: () => context.push(section.path),
              ),
            ),
        ],
      ),
    ),
  );
}

class _AssociationSelector extends StatelessWidget {
  const _AssociationSelector({required this.current});
  final CommunityAssociation current;

  @override
  Widget build(BuildContext context) {
    final scope = context.watch<CommunityScopeCubit>().state;
    if (scope.associations.length < 2) {
      return Text('Hiệp hội: ${current.name}', style: AppTypography.bodySemiBold);
    }
    return DropdownButtonFormField<String>(
      initialValue: current.tenantId,
      decoration: const InputDecoration(labelText: 'Hiệp hội'),
      items: [
        for (final item in scope.associations)
          DropdownMenuItem(value: item.tenantId, child: Text(item.name)),
      ],
      onChanged: (value) {
        if (value != null) context.read<CommunityScopeCubit>().select(value);
      },
    );
  }
}

/// Search box shared by the directory and need lists (keyword sent to the Backend as-is).
class _SearchHeader extends StatefulWidget {
  const _SearchHeader({required this.onSearch, required this.label});
  final ValueChanged<String> onSearch;
  final String label;

  @override
  State<_SearchHeader> createState() => _SearchHeaderState();
}

class _SearchHeaderState extends State<_SearchHeader> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s3),
    child: TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          tooltip: 'Tìm',
          icon: const Icon(Icons.search),
          onPressed: () => widget.onSearch(_controller.text),
        ),
      ),
      onSubmitted: widget.onSearch,
    ),
  );
}

// ── Company directory ──────────────────────────────────────────────────────────────────

class CompanyDirectoryPage extends StatefulWidget {
  const CompanyDirectoryPage({super.key});

  @override
  State<CompanyDirectoryPage> createState() => _CompanyDirectoryPageState();
}

class _CompanyDirectoryPageState extends State<CompanyDirectoryPage> {
  String _keyword = '';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Danh bạ doanh nghiệp',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword'),
      create: (_) => PagedCubit<CompanyProfile>(
        (page) =>
            context.read<NetworkingRepository>().companies(association.tenantId, page, _keyword),
      )..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Danh bạ doanh nghiệp')),
        body: PagedListView<CompanyProfile>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: _SearchHeader(
            label: 'Tên, mô tả, năng lực',
            onSearch: (value) => setState(() => _keyword = value.trim()),
          ),
          emptyTitle: 'Không có doanh nghiệp phù hợp',
          emptyMessage:
              'Chỉ hiển thị doanh nghiệp hội viên đang hoạt động cho phép hiển thị hồ sơ.',
          itemBuilder: (context, company) => Card(
            child: ListTile(
              title: Text(company.displayName),
              subtitle: Text(
                [
                  if (company.industries.isNotEmpty) company.industries.join(' · '),
                  if (company.description != null) company.description!,
                ].join('\n'),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(networkingCompanyPath(company.companyId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class CompanyProfilePage extends StatelessWidget {
  const CompanyProfilePage({super.key, required this.companyId});
  final String companyId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Hồ sơ doanh nghiệp',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => LoadCubit<CompanyProfile>(
        () => context.read<NetworkingRepository>().company(association.tenantId, companyId),
      )..load(),
      child: BlocBuilder<LoadCubit<CompanyProfile>, LoadState<CompanyProfile>>(
        builder: (context, state) {
          final company = state.data;
          final own = ownCompanyId(context).toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: AppBar(title: Text(company?.displayName ?? 'Hồ sơ doanh nghiệp')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(
                      state.failure!,
                      const CommunityCopy(
                        notFound: 'Hồ sơ không hiển thị với doanh nghiệp trong hiệp hội này.',
                      ),
                    ),
                    onRetry: context.read<LoadCubit<CompanyProfile>>().load,
                  ),
                if (company != null) ...[
                  if (company.description != null) Text(company.description!),
                  const SizedBox(height: AppSpacing.s3),
                  if (company.industries.isNotEmpty)
                    Text('Ngành nghề: ${company.industries.join(', ')}'),
                  if (company.capabilities.isNotEmpty)
                    Text('Năng lực: ${company.capabilities.join(', ')}'),
                  const SizedBox(height: AppSpacing.s4),
                  if (!own)
                    ConnectRequestCard(
                      tenantId: association.tenantId,
                      targetCompanyId: company.companyId,
                      sourceType: 'DIRECT',
                    ),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// Connection request with explicit provenance; B2B validates membership and context.
class ConnectRequestCard extends StatefulWidget {
  const ConnectRequestCard({
    super.key,
    required this.tenantId,
    required this.targetCompanyId,
    required this.sourceType,
    this.sourceRefId,
  });
  final String tenantId;
  final String targetCompanyId;
  final String sourceType;
  final String? sourceRefId;

  @override
  State<ConnectRequestCard> createState() => _ConnectRequestCardState();
}

class _ConnectRequestCardState extends State<ConnectRequestCard> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CommandCubit<Connection>(),
    child: BlocBuilder<CommandCubit<Connection>, CommandState<Connection>>(
      builder: (context, state) {
        final sent = state.result;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Kết nối', style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.s2),
                if (sent != null) ...[
                  StatusChip(connectionStatusLabels[sent.status] ?? sent.status),
                  Text(
                    sent.status == 'PENDING'
                        ? 'Đã gửi lời mời kết nối.'
                        : 'Hai doanh nghiệp đã có kết nối.',
                  ),
                  TextButton(
                    onPressed: () => context.push(networkingConnectionPath(sent.connectionId)),
                    child: const Text('Xem kết nối'),
                  ),
                ] else ...[
                  TextField(
                    controller: _reason,
                    maxLength: 4000,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(labelText: 'Lời nhắn (không bắt buộc)'),
                  ),
                  if (state.failure != null)
                    InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
                  const SizedBox(height: AppSpacing.s2),
                  LoadingButton(
                    label: 'Gửi lời mời kết nối',
                    loading: state.busy,
                    onPressed: () {
                      final companyId = ownCompanyId(context);
                      final repository = context.read<NetworkingRepository>();
                      context.read<CommandCubit<Connection>>().run(
                        () => repository.requestConnection(
                          companyId,
                          tenantId: widget.tenantId,
                          targetCompanyId: widget.targetCompanyId,
                          sourceType: widget.sourceType,
                          sourceRefId: widget.sourceRefId,
                          reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Saves a business post to the Company's shortlist.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.businessNeedId});
  final String businessNeedId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CommandCubit<bool>(),
    child: BlocBuilder<CommandCubit<bool>, CommandState<bool>>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoadingButton(
            label: state.result == true ? 'Đã lưu' : 'Lưu lại',
            loading: state.busy,
            variant: LoadingButtonVariant.outline,
            onPressed: state.result == true
                ? null
                : () {
                    final companyId = ownCompanyId(context);
                    final repository = context.read<NetworkingRepository>();
                    context.read<CommandCubit<bool>>().run(() async {
                      await repository.save(companyId, businessNeedId);
                      return true;
                    });
                  },
          ),
          if (state.failure != null)
            InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
        ],
      ),
    ),
  );
}

// ── Needs ──────────────────────────────────────────────────────────────────────────────

class NeedListPage extends StatefulWidget {
  const NeedListPage({super.key});

  @override
  State<NeedListPage> createState() => _NeedListPageState();
}

class _NeedListPageState extends State<NeedListPage> {
  String _keyword = '';

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword'),
      create: (_) => PagedCubit<BusinessNeed>(
        (page) => context.read<NetworkingRepository>().needs(association.tenantId, page, _keyword),
      )..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Bài đăng B2B')),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: _SearchHeader(
            label: 'Tiêu đề, mô tả',
            onSearch: (value) => setState(() => _keyword = value.trim()),
          ),
          emptyTitle: 'Chưa có bài đăng phù hợp',
          emptyMessage:
              'Bài đăng đang hiển thị với doanh nghiệp trong hiệp hội sẽ xuất hiện tại đây.',
          itemBuilder: (context, need) => Card(
            child: ListTile(
              title: Text(need.title),
              subtitle: Text(
                '${needTypeLabels[need.needType] ?? need.needType}'
                '${need.validUntil != null ? ' · Đến ${when(need.validUntil)}' : ''}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(networkingNeedPath(need.businessNeedId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class NeedDetailPage extends StatelessWidget {
  const NeedDetailPage({super.key, required this.needId});
  final String needId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng B2B',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => LoadCubit<BusinessNeed>(
        () => context.read<NetworkingRepository>().need(association.tenantId, needId),
      )..load(),
      child: BlocBuilder<LoadCubit<BusinessNeed>, LoadState<BusinessNeed>>(
        builder: (context, state) {
          final need = state.data;
          final companyId = ownCompanyId(context);
          final own = need != null && need.companyId.toLowerCase() == companyId.toLowerCase();
          return Scaffold(
            appBar: AppBar(title: Text(need?.title ?? 'Bài đăng B2B')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!, networkingCopy),
                    onRetry: context.read<LoadCubit<BusinessNeed>>().load,
                  ),
                if (need != null) ...[
                  StatusChip(needTypeLabels[need.needType] ?? need.needType),
                  Text(need.description),
                  if (need.validUntil != null)
                    Text('Hiệu lực đến ${when(need.validUntil)}', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.s4),
                  if (own) ...[
                    const Text(
                      'Đây là bài đăng của doanh nghiệp bạn.',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    NeedRecommendationsCard(
                      tenantId: association.tenantId,
                      needId: need.businessNeedId,
                    ),
                  ] else ...[
                    SaveButton(businessNeedId: need.businessNeedId),
                    TextButton(
                      onPressed: () => context.push(networkingCompanyPath(need.companyId)),
                      child: const Text('Xem hồ sơ doanh nghiệp đăng'),
                    ),
                    ConnectRequestCard(
                      tenantId: association.tenantId,
                      targetCompanyId: need.companyId,
                      sourceType: 'BUSINESS_NEED',
                      sourceRefId: need.businessNeedId,
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// In-app notification badge: partners suggested for the Company's needs and not seen yet.
/// Re-read every minute while the hub is shown; a failed read keeps the previous value.
class _NewRecommendationsBadge extends StatefulWidget {
  const _NewRecommendationsBadge({super.key, required this.tenantId});
  final String tenantId;

  @override
  State<_NewRecommendationsBadge> createState() => _NewRecommendationsBadgeState();
}

class _NewRecommendationsBadgeState extends State<_NewRecommendationsBadge> {
  static const _interval = Duration(minutes: 1);
  Timer? _timer;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _read();
    _timer = Timer.periodic(_interval, (_) => _read());
  }

  Future<void> _read() async {
    try {
      final count = await context.read<NetworkingRepository>().newRecommendationCount(
        ownCompanyId(context),
        widget.tenantId,
      );
      if (mounted) setState(() => _count = count);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [if (_count > 0) StatusChip('$_count mới'), const Icon(Icons.chevron_right)],
  );
}

/// `/networking/recommendations`: AI partner suggestions for each of the Company's active needs
/// in the selected association, kept current by the Backend.
class RecommendationsOverviewPage extends StatelessWidget {
  const RecommendationsOverviewPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Gợi ý đối tác (AI)',
    child: (context, association) {
      final companyId = ownCompanyId(context);
      return BlocProvider(
        key: ValueKey('${association.tenantId}|$companyId'),
        create: (_) => PagedCubit<NeedRecommendationsSummary>(
          (page) => context.read<NetworkingRepository>().recommendationOverview(
            companyId,
            association.tenantId,
            page,
          ),
        )..refresh(),
        child: Scaffold(
          appBar: AppBar(title: const Text('Gợi ý đối tác (AI)')),
          body: PagedListView<NeedRecommendationsSummary>(
            copy: networkingCopy,
            describe: networkingMessage,
            header: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s3),
              child: Text(
                'Doanh nghiệp hội viên ${association.name} phù hợp với các bài đăng đang công bố của '
                'bạn. Danh sách tự cập nhật khi bài đăng hoặc hội viên thay đổi.',
                style: AppTypography.caption,
              ),
            ),
            emptyTitle: 'Chưa có bài đăng đang công bố',
            emptyMessage: 'Công bố bài đăng trên ứng dụng web để nhận gợi ý đối tác tại đây.',
            itemBuilder: (context, summary) => _NeedSuggestionsCard(summary: summary),
          ),
        ),
      );
    },
  );
}

class _NeedSuggestionsCard extends StatelessWidget {
  const _NeedSuggestionsCard({required this.summary});
  final NeedRecommendationsSummary summary;

  @override
  Widget build(BuildContext context) {
    final list = summary.recommendations;
    final best = list.items.isEmpty ? 0.0 : list.items.first.score;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(summary.title, style: AppTypography.titleSmall),
            Text(
              needTypeLabels[summary.needType] ?? summary.needType,
              style: AppTypography.caption,
            ),
            if (summary.newCount > 0) ...[
              const SizedBox(height: AppSpacing.s2),
              Align(
                alignment: Alignment.centerLeft,
                child: StatusChip('${summary.newCount} đối tác mới'),
              ),
            ],
            const SizedBox(height: AppSpacing.s2),
            if (list.pending)
              const Text('Hệ thống đang chuẩn bị gợi ý cho bài đăng này.')
            else if (list.items.isEmpty)
              const Text(
                'Chưa tìm thấy doanh nghiệp phù hợp. Thử bổ sung từ khóa về sản phẩm, dịch vụ '
                'hoặc ngành nghề trong mô tả.',
              )
            else
              for (final item in list.items)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${item.rank}. ${item.company.displayName}'),
                  subtitle: item.isNew ? const Text('Mới') : null,
                  trailing: Text(
                    'Phù hợp ${best > 0 ? (item.score / best * 100).round() : 0}%',
                    style: AppTypography.caption,
                  ),
                  onTap: () => context.push(networkingCompanyPath(item.company.companyId)),
                ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(networkingNeedPath(summary.businessNeedId)),
                child: const Text('Xem tất cả gợi ý'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stored AI partner suggestions for an own need in the selected association. The Backend keeps
/// only eligible member companies, ranks them by keyword relevance and refreshes the list when the
/// need or the members change; results are advisory.
class NeedRecommendationsCard extends StatelessWidget {
  const NeedRecommendationsCard({super.key, required this.tenantId, required this.needId});
  final String tenantId;
  final String needId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('$tenantId:$needId:${ownCompanyId(context)}'),
    create: (_) => NeedRecommendationsCubit(
      context.read<NetworkingRepository>(),
      ownCompanyId(context),
      needId,
      tenantId,
    )..load(),
    child: BlocConsumer<NeedRecommendationsCubit, NeedRecommendationsState>(
      listenWhen: (previous, current) =>
          current.hidden != null && !identical(previous.hidden, current.hidden),
      listener: (context, state) {
        final cubit = context.read<NeedRecommendationsCubit>();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Đã ẩn ${state.hidden!.company.displayName} khỏi gợi ý.'),
              action: SnackBarAction(label: 'Hoàn tác', onPressed: cubit.restore),
            ),
          );
      },
      builder: (context, state) {
        final cubit = context.read<NeedRecommendationsCubit>();
        final data = state.data;
        final items = data?.items ?? const <RecommendedCompany>[];
        final best = items.isEmpty ? 0.0 : items.first.score;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Gợi ý đối tác bằng AI', style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.s2),
                const Text(
                  'Doanh nghiệp hội viên có hồ sơ phù hợp với bài đăng này, tự cập nhật khi bài đăng '
                  'hoặc hội viên thay đổi.',
                  style: AppTypography.caption,
                ),
                if (state.failure != null)
                  InlineAlert(tone: AlertTone.danger, message: networkingMessage(state.failure!)),
                if (data == null && state.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
                    child: Text('Đang tải gợi ý…'),
                  ),
                if (data != null && data.pending)
                  const InlineAlert(
                    message:
                        'Hệ thống đang chuẩn bị gợi ý đối tác cho bài đăng này và sẽ tự cập nhật.',
                  ),
                if (data?.lastErrorCode case final code?)
                  InlineAlert(
                    tone: AlertTone.warning,
                    message: '${networkingCodeMessage(code)} Đang hiển thị gợi ý gần nhất.',
                  ),
                if (data != null && !data.pending && data.refreshing && data.lastErrorCode == null)
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.s2),
                    child: Text('Đang cập nhật gợi ý mới…', style: AppTypography.caption),
                  ),
                if (data != null && !data.pending && items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
                    child: Text(
                      'Chưa tìm thấy doanh nghiệp phù hợp. Thử bổ sung từ khóa về sản phẩm, dịch vụ '
                      'hoặc ngành nghề trong mô tả.',
                    ),
                  ),
                for (final item in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${item.rank}. ${item.company.displayName}'),
                    subtitle: Text(
                      [
                        if (item.isNew) 'Mới',
                        if (item.company.description != null) item.company.description!,
                        ...item.company.industries,
                        ...item.company.capabilities,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Phù hợp ${best > 0 ? (item.score / best * 100).round() : 0}%',
                          style: AppTypography.caption,
                        ),
                        RecommendationExplanationButton(
                          company: ownCompanyId(context),
                          need: needId,
                          tenant: tenantId,
                          partner: item.company.companyId,
                        ),
                        IconButton(
                          tooltip: 'Ẩn ${item.company.displayName}',
                          icon: const Icon(Icons.visibility_off_outlined),
                          onPressed: state.busy ? null : () => cubit.dismiss(item),
                        ),
                      ],
                    ),
                    onTap: () => context.push(networkingCompanyPath(item.company.companyId)),
                  ),
                const SizedBox(height: AppSpacing.s2),
                LoadingButton(
                  label: 'Làm mới gợi ý',
                  loading: state.busy,
                  variant: LoadingButtonVariant.outline,
                  onPressed: data == null ? null : cubit.recompute,
                ),
                if (data != null && !data.pending)
                  const Padding(
                    padding: EdgeInsets.only(top: AppSpacing.s2),
                    child: Text(
                      'Xếp hạng bằng embedding nếu gói hỗ trợ, hoặc mức trùng khớp từ khóa với hồ sơ doanh nghiệp. '
                      'Đây là gợi ý tham khảo.',
                      style: AppTypography.caption,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class RecommendedPostsPage extends StatelessWidget {
  const RecommendedPostsPage({super.key});
  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Bài đăng phù hợp',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => PagedCubit<RecommendedPost>(
        (page) => context.read<NetworkingRepository>().recommendedPosts(
          ownCompanyId(context),
          association.tenantId,
          page,
        ),
      )..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Bài đăng phù hợp')),
        body: PagedListView<RecommendedPost>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có bài đăng được gợi ý',
          emptyMessage: 'Bạn vẫn có thể tìm bài trong mục Bài đăng B2B.',
          itemBuilder: (context, post) => Card(
            child: ListTile(
              title: Text(post.title),
              subtitle: Text(
                '${post.companyName} · ${needTypeLabels[post.needType] ?? post.needType}\n${post.description}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(networkingNeedPath(post.businessNeedId)),
            ),
          ),
        ),
      ),
    ),
  );
}
