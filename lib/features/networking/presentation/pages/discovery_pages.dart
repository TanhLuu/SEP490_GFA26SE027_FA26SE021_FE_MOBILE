import '../widgets/trade_conditions.dart';
import '../widgets/trade_details.dart';
import '../widgets/company_catalog.dart';
import 'dart:async';
import '../widgets/recommendation_explanation.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/feature_showcase.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../community/domain/community_messages.dart';
import '../../../community/presentation/bloc/community_cubits.dart';
import '../../../community/presentation/widgets/community_widgets.dart';
import '../../data/networking_repository.dart';
import '../../../company/presentation/widgets/industry_selector.dart';
import '../../../../core/network/json_readers.dart';
import '../../domain/networking_messages.dart';
import '../../domain/networking_models.dart';
import '../bloc/networking_cubits.dart';
import '../networking_paths.dart';
import '../../../../app/router/business_shell.dart';

/// `/networking`: B2B hub for the Company in the selected association.
class NetworkingHomePage extends StatelessWidget {
  const NetworkingHomePage({super.key});

  static const _sections = [
    (path: networkingNeedsPath, title: 'Bài đăng B2B', icon: Icons.campaign_outlined),
    (
      path: networkingRecommendationsPath,
      title: 'Gợi ý đối tác (AI)',
      icon: Icons.auto_awesome_outlined,
    ),
    (path: '/networking/ai-assistant', title: 'Trợ lý AI', icon: Icons.chat_bubble_outline),
    (path: networkingConnectionsPath, title: 'Kết nối & trao đổi', icon: Icons.handshake_outlined),
    (path: networkingMeetingsPath, title: 'Lịch hẹn', icon: Icons.event_available_outlined),
    (path: networkingIntroductionsPath, title: 'Giới thiệu', icon: Icons.connect_without_contact),
    (path: networkingHistoryPath, title: 'Lịch sử giao thương', icon: Icons.history_rounded),
  ];

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Giao thương',
    child: (context, association) => Scaffold(
      appBar: businessAppBar(context, AppBar(title: const Text('Giao thương B2B'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          const FeatureShowcase(
            eyebrow: 'Mạng lưới doanh nghiệp',
            title: 'Mỗi kết nối, một cơ hội.',
            description:
                'Khám phá nhu cầu mới, tìm đối tác phù hợp và phát triển quan hệ giao thương.',
            icon: Icons.hub_outlined,
          ),
          const SectionTitle('Không gian giao thương'),
          for (final (index, section) in _sections.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s4),
              child: FeatureLinkCard(
                icon: section.icon,
                title: section.title,
                description: _sectionDescription(section.path),
                gold: index == 1 || index == 2,
                delay: Duration(milliseconds: 60 * index),
                trailing: section.path == networkingRecommendationsPath
                    ? _NewRecommendationsBadge(
                        key: ValueKey(association.tenantId),
                        tenantId: association.tenantId,
                      )
                    : null,
                onTap: () => context.push(section.path),
              ),
            ),
        ],
      ),
    ),
  );

  static String _sectionDescription(String path) => switch (path) {
    networkingNeedsPath => 'Nhu cầu mua, bán và hợp tác trong hiệp hội',
    networkingRecommendationsPath => 'Khám phá doanh nghiệp phù hợp với nhu cầu',
    '/networking/ai-assistant' => 'Trao đổi và tìm thông tin cùng trợ lý',
    networkingConnectionsPath => 'Quản lý quan hệ và tiếp tục cuộc trò chuyện',
    networkingMeetingsPath => 'Sắp xếp những cuộc gặp có giá trị',
    networkingIntroductionsPath => 'Mở rộng cơ hội qua lời giới thiệu',
    _ => 'Theo dõi hành trình kết nối của doanh nghiệp',
  };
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
        floatingLabelBehavior: FloatingLabelBehavior.never,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: IconButton(
          tooltip: 'Tìm',
          icon: const Icon(Icons.arrow_forward_rounded),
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
  String? _industryId;
  String? _industryName;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Tìm doanh nghiệp',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword|$_industryId'),
      create: (_) => PagedCubit<CompanyProfile>(
        (page) => context.read<NetworkingRepository>().companies(
          association.tenantId,
          page,
          _keyword,
          industryId: _industryId,
        ),
      )..refresh(),
      child: Scaffold(
        appBar: businessAppBar(context, AppBar(title: const Text('Tìm doanh nghiệp'))),
        body: PagedListView<CompanyProfile>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                child: Text('Tìm trong: ${association.name}', style: AppTypography.titleSmall),
              ),
              _SearchHeader(
                label: 'Tên hoặc mô tả doanh nghiệp',
                onSearch: (value) => setState(() => _keyword = value.trim()),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.filter_list),
                      label: Text(_industryName ?? 'Lọc ngành nghề'),
                      onPressed: () async {
                        final industry = await showIndustrySelector(context);
                        if (!mounted || industry == null) return;
                        setState(() {
                          _industryId = textOf(industry, 'industryId');
                          _industryName = textOf(industry, 'name');
                        });
                      },
                    ),
                  ),
                  if (_industryId != null)
                    IconButton(
                      tooltip: 'Bỏ lọc ngành nghề',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _industryId = null;
                        _industryName = null;
                      }),
                    ),
                ],
              ),
            ],
          ),
          emptyTitle: 'Không có doanh nghiệp phù hợp',
          emptyMessage: 'Các doanh nghiệp khác đang hoạt động trong hiệp hội này.',
          itemBuilder: (context, company) => _DiscoveryCompanyCard(
            key: ValueKey((company.companyId, company.connection?.status)),
            company: company,
            tenantId: association.tenantId,
            onProfileClosed: () => context.read<PagedCubit<CompanyProfile>>().refresh(),
          ),
        ),
      ),
    ),
  );
}

class _DiscoveryCompanyCard extends StatefulWidget {
  const _DiscoveryCompanyCard({
    super.key,
    required this.company,
    required this.tenantId,
    required this.onProfileClosed,
  });
  final CompanyProfile company;
  final String tenantId;
  final VoidCallback onProfileClosed;
  @override
  State<_DiscoveryCompanyCard> createState() => _DiscoveryCompanyCardState();
}

class _DiscoveryCompanyCardState extends State<_DiscoveryCompanyCard> {
  bool busy = false;
  String? error;
  CompanyConnection? sent;
  Future<void> connect() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await context.read<NetworkingRepository>().requestConnection(
        ownCompanyId(context),
        tenantId: widget.tenantId,
        targetCompanyId: widget.company.companyId,
        sourceType: 'DIRECT',
      );
      if (mounted) {
        setState(
          () => sent = CompanyConnection(
            connectionId: result.connectionId,
            status: result.status,
            isIncoming: result.incomingFor(ownCompanyId(context)),
          ),
        );
      }
    } catch (failure) {
      if (mounted) setState(() => error = networkingMessage(communityFailure(failure)));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = widget.company;
    final connection = sent ?? company.connection;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(company.displayName, style: AppTypography.titleSmall),
            if (company.industries.isNotEmpty)
              Text(company.industries.join(' · '), style: AppTypography.caption),
            if (company.description?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s2),
                child: Text(company.description!, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            if (error != null) InlineAlert(tone: AlertTone.danger, message: error!),
            const SizedBox(height: AppSpacing.s3),
            if (connection != null)
              ExistingConnectionButton(connection: connection)
            else
              LoadingButton(label: 'Kết nối', loading: busy, onPressed: connect),
            TextButton(
              onPressed: () async {
                await context.push(networkingCompanyPath(company.companyId));
                if (mounted) {
                  setState(() => sent = null);
                  widget.onProfileClosed();
                }
              },
              child: const Text('Xem thông tin'),
            ),
          ],
        ),
      ),
    );
  }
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
                  CompanyCatalogSection(
                    key: ValueKey('catalog:${association.tenantId}:$companyId'),
                    companyId: companyId,
                    tenantId: association.tenantId,
                  ),
                  CompanyBusinessPosts(
                    key: ValueKey('posts:${association.tenantId}:$companyId'),
                    companyId: companyId,
                    tenantId: association.tenantId,
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  if (company.industries.isNotEmpty)
                    Text('Ngành nghề: ${company.industries.join(', ')}'),
                  const SizedBox(height: AppSpacing.s4),
                  if (!own && company.connection != null)
                    ExistingConnectionButton(connection: company.connection!),
                  if (!own && company.connection == null)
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

class ExistingConnectionButton extends StatelessWidget {
  const ExistingConnectionButton({super.key, required this.connection});
  final CompanyConnection connection;
  @override
  Widget build(BuildContext context) {
    if (connection.status == 'UNAVAILABLE') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Hiện không thể tiếp tục trao đổi với doanh nghiệp này.'),
          OutlinedButton(
            onPressed: () => context.push(networkingConnectionPath(connection.connectionId)),
            child: const Text('Xem thông tin'),
          ),
        ],
      );
    }
    final connected = connection.status == 'CONNECTED';
    final label = connected
        ? 'Nhắn tin'
        : connection.status == 'PENDING'
        ? connection.isIncoming
              ? 'Phản hồi lời mời'
              : 'Đã gửi lời mời'
        : 'Xem kết nối trước đây';
    return FilledButton.icon(
      onPressed: () => context.push(
        '${networkingConnectionPath(connection.connectionId)}${connected ? '?tab=messages' : ''}',
      ),
      icon: Icon(connected ? Icons.chat_bubble_outline : Icons.handshake_outlined),
      label: Text(label),
    );
  }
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
                Text('Kết nối', style: AppTypography.titleSmall),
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
        appBar: businessAppBar(context, AppBar(title: const Text('Bài đăng B2B'))),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('$networkingMyPostsPath/new'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Đăng nhu cầu'),
        ),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FeatureShowcase(
                eyebrow: 'Cơ hội giao thương',
                title: 'Kết nối đúng đối tác.',
                description:
                    'Tìm nhu cầu phù hợp trong hiệp hội hoặc chia sẻ cơ hội của doanh nghiệp bạn.',
                icon: Icons.business_center_outlined,
              ),
              _SearchHeader(
                label: 'Tìm tiêu đề, mô tả',
                onSearch: (value) => setState(() => _keyword = value.trim()),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: AppSpacing.s3),
                child: Row(
                  children: [
                    for (final (path, icon, label) in const [
                      (networkingMyPostsPath, Icons.person_outline_rounded, 'Bài của tôi'),
                      (networkingSavedPostsPath, Icons.bookmark_outline_rounded, 'Đã lưu'),
                      (
                        networkingRecommendedPostsPath,
                        Icons.auto_awesome_outlined,
                        'Phù hợp với bạn',
                      ),
                    ]) ...[
                      ActionChip(
                        avatar: Icon(icon, size: 17, color: AppColors.primaryDeep),
                        label: Text(label),
                        onPressed: () => context.push(path),
                      ),
                      const SizedBox(width: AppSpacing.s2),
                    ],
                  ],
                ),
              ),
              const SectionTitle('Khám phá nhu cầu'),
            ],
          ),
          emptyTitle: 'Chưa có bài đăng phù hợp',
          emptyMessage:
              'Bài đăng đang hiển thị với doanh nghiệp trong hiệp hội sẽ xuất hiện tại đây.',
          itemBuilder: (context, need) => NeedCard(
            need: need,
            onTap: () => context.push(networkingNeedPath(need.businessNeedId)),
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
                  BusinessTradeDetails(need: need),
                  const SizedBox(height: AppSpacing.s4),
                  if (own) ...[
                    Text('Đây là bài đăng của doanh nghiệp bạn.', style: AppTypography.caption),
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
          appBar: businessAppBar(
            context,
            AppBar(
              title: const Text('Gợi ý đối tác (AI)'),
              actions: [
                TextButton(
                  onPressed: () => context.push(networkingRecommendedPostsPath),
                  child: const Text('Bài đăng phù hợp'),
                ),
              ],
            ),
          ),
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
            emptyMessage:
                'Công bố bài muốn mua hoặc muốn bán để nhận gợi ý đối tác trong hiệp hội.',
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
                  trailing: Text('Thứ hạng ${item.rank}', style: AppTypography.caption),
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
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Gợi ý đối tác bằng AI', style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.s2),
                Text(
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
                    message:
                        '${networkingCodeMessage(code)}${items.isNotEmpty ? ' Đang hiển thị gợi ý gần nhất còn hợp lệ.' : ''}',
                  ),
                if (data != null && !data.pending && data.refreshing && data.lastErrorCode == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s2),
                    child: Text('Đang cập nhật gợi ý mới…', style: AppTypography.caption),
                  ),
                if (data != null &&
                    !data.pending &&
                    !data.refreshing &&
                    data.lastErrorCode == null &&
                    items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.s2),
                    child: Text(
                      'Chưa tìm thấy bài đăng mua/bán đối ứng phù hợp trong hiệp hội. '
                      'Bạn có thể bổ sung thông tin sản phẩm hoặc quay lại khi có bài đăng mới.',
                    ),
                  ),
                for (final item in items)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${item.rank}. ${item.company.displayName}'),
                            subtitle: Text(
                              [if (item.isNew) 'Mới', ...item.company.industries].join(' · '),
                            ),
                            trailing: IconButton(
                              tooltip: 'Ẩn ${item.company.displayName}',
                              icon: const Icon(Icons.visibility_off_outlined),
                              onPressed: state.busy ? null : () => cubit.dismiss(item),
                            ),
                            onTap: () =>
                                context.push(networkingCompanyPath(item.company.companyId)),
                          ),
                          Text(
                            '${item.scoreKind == 'EMBEDDING_COSINE' ? 'Độ liên quan nội dung' : 'Điểm liên quan từ khóa'}: ${item.score.toStringAsFixed(3).replaceAll('.', ',')}${item.scoreKind == 'EMBEDDING_COSINE' ? ' / 1' : ''}',
                          ),
                          if (item.relatedPost != null)
                            TextButton(
                              onPressed: () =>
                                  context.push(networkingNeedPath(item.relatedPost!.id)),
                              child: Text('Bài liên quan: ${item.relatedPost!.title}'),
                            ),
                          TradeConditionList(conditions: item.conditions),
                          RecommendationExplanation(
                            key: ValueKey('${item.company.companyId}:${data?.generatedAt}'),
                            company: ownCompanyId(context),
                            need: needId,
                            tenant: tenantId,
                            partner: item.company.companyId,
                            snapshot: '${data?.generatedAt}:${item.score}:${item.relatedPost?.id}',
                            enabled: data?.refreshing != true,
                            fallback:
                                'Nội dung doanh nghiệp có liên quan đến nhu cầu của bài đăng. Cần trao đổi thêm về giá, số lượng và khả năng đáp ứng.',
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.s2),
                LoadingButton(
                  label: 'Làm mới gợi ý',
                  loading: state.busy,
                  variant: LoadingButtonVariant.outline,
                  onPressed: data == null ? null : cubit.recompute,
                ),
                if (data != null && !data.pending)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s2),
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
        appBar: businessAppBar(context, AppBar(title: const Text('Bài đăng phù hợp'))),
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

/// A B2B post in a list: its type as a small stamp, the title, and an arrow to open it.
class NeedCard extends StatelessWidget {
  const NeedCard({super.key, required this.need, required this.onTap});
  final BusinessNeed need;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selling = need.needType == 'SELL';
    final label = (needTypeLabels[need.needType] ?? need.needType).toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.xl,
          boxShadow: [AppColors.cardShadow, AppColors.cardShadowSoft],
        ),
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.xl,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: selling ? AppColors.accentSurface : AppColors.primarySubtle,
                            borderRadius: AppRadius.xs,
                          ),
                          child: Text(
                            label,
                            style: AppTypography.caption.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: selling ? AppColors.accentStrong : AppColors.primaryDeep,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s2),
                        Text(
                          need.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySemiBold.copyWith(
                            fontSize: 18,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (need.description.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s2),
                          Text(
                            need.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(height: 1.5),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s3),
                        Row(
                          children: [
                            Icon(
                              selling ? Icons.local_offer_outlined : Icons.shopping_bag_outlined,
                              size: 15,
                              color: selling ? AppColors.accentStrong : AppColors.primaryDeep,
                            ),
                            const SizedBox(width: AppSpacing.s2),
                            Text(
                              'Xem cơ hội hợp tác',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.link,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: AppColors.subtle, borderRadius: AppRadius.md),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
