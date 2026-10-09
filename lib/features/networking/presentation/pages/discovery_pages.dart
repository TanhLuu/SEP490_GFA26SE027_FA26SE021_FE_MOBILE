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
    (path: networkingCompaniesPath, title: 'Danh bạ doanh nghiệp', icon: Icons.storefront_outlined),
    (path: networkingNeedsPath, title: 'Nhu cầu kinh doanh', icon: Icons.campaign_outlined),
    (path: networkingOpportunitiesPath, title: 'Cơ hội giao thương', icon: Icons.work_outline),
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
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(section.path),
              ),
            ),
          const SizedBox(height: AppSpacing.s3),
          const InlineAlert(
            message:
                'Gợi ý đối tác bằng AI chưa khả dụng: hệ thống chưa công bố hợp đồng gợi ý (AI_B2B_MATCHING_CONTRACT_REQUIRED).',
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

/// Saves a need or opportunity to the Company's shortlist.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.objectType, required this.objectId});
  final String objectType;
  final String objectId;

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
                      await repository.save(companyId, objectType, objectId);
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
    title: 'Nhu cầu kinh doanh',
    child: (context, association) => BlocProvider(
      key: ValueKey('${association.tenantId}|$_keyword'),
      create: (_) => PagedCubit<BusinessNeed>(
        (page) => context.read<NetworkingRepository>().needs(association.tenantId, page, _keyword),
      )..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Nhu cầu kinh doanh')),
        body: PagedListView<BusinessNeed>(
          copy: networkingCopy,
          describe: networkingMessage,
          header: _SearchHeader(
            label: 'Tiêu đề, mô tả',
            onSearch: (value) => setState(() => _keyword = value.trim()),
          ),
          emptyTitle: 'Chưa có nhu cầu phù hợp',
          emptyMessage:
              'Nhu cầu đang hiển thị với doanh nghiệp trong hiệp hội sẽ xuất hiện tại đây.',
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
    title: 'Nhu cầu',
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
            appBar: AppBar(title: Text(need?.title ?? 'Nhu cầu')),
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
                  if (own)
                    const Text('Đây là nhu cầu của doanh nghiệp bạn.', style: AppTypography.caption)
                  else ...[
                    SaveButton(objectType: 'BUSINESS_NEED', objectId: need.businessNeedId),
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

// ── Opportunities ──────────────────────────────────────────────────────────────────────

class OpportunityListPage extends StatelessWidget {
  const OpportunityListPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Cơ hội giao thương',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => PagedCubit<TradeOpportunity>(
        (page) => context.read<NetworkingRepository>().opportunities(association.tenantId, page),
      )..refresh(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Cơ hội giao thương')),
        body: PagedListView<TradeOpportunity>(
          copy: networkingCopy,
          describe: networkingMessage,
          emptyTitle: 'Chưa có cơ hội đang mở',
          emptyMessage:
              'Cơ hội hiệp hội công bố cho hội viên hoặc mời riêng doanh nghiệp sẽ xuất hiện tại đây.',
          itemBuilder: (context, item) => Card(
            child: ListTile(
              title: Text(item.title),
              subtitle: Text(sourceTypeLabels[item.sourceType] ?? item.sourceType),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(networkingOpportunityPath(item.tradeOpportunityId)),
            ),
          ),
        ),
      ),
    ),
  );
}

class OpportunityDetailPage extends StatelessWidget {
  const OpportunityDetailPage({super.key, required this.opportunityId});
  final String opportunityId;

  @override
  Widget build(BuildContext context) => CommunityScopeGate(
    title: 'Cơ hội giao thương',
    child: (context, association) => BlocProvider(
      key: ValueKey(association.tenantId),
      create: (_) => LoadCubit<TradeOpportunity>(
        () => context.read<NetworkingRepository>().opportunity(association.tenantId, opportunityId),
      )..load(),
      child: BlocBuilder<LoadCubit<TradeOpportunity>, LoadState<TradeOpportunity>>(
        builder: (context, state) {
          final item = state.data;
          return Scaffold(
            appBar: AppBar(title: Text(item?.title ?? 'Cơ hội giao thương')),
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                if (state.loading) const LinearProgressIndicator(),
                if (state.failure != null)
                  FailureNotice(
                    failure: state.failure!,
                    message: networkingMessage(state.failure!, networkingCopy),
                    onRetry: context.read<LoadCubit<TradeOpportunity>>().load,
                  ),
                if (item != null) ...[
                  StatusChip(sourceTypeLabels[item.sourceType] ?? item.sourceType),
                  if (item.externalPartyName != null) Text('Đối tác: ${item.externalPartyName}'),
                  Text(item.description),
                  if (item.validUntil != null)
                    Text('Hạn ${when(item.validUntil)}', style: AppTypography.caption),
                  if (item.requirements.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s3),
                    const Text('Tiêu chí', style: AppTypography.bodySemiBold),
                    for (final requirement in item.requirements)
                      Text(
                        '• ${requirementTypeLabels[requirement.type] ?? requirement.type}'
                        '${requirement.mandatory ? ' (bắt buộc)' : ''}: ${requirement.text}',
                      ),
                  ],
                  const SizedBox(height: AppSpacing.s4),
                  SaveButton(objectType: 'TRADE_OPPORTUNITY', objectId: item.tradeOpportunityId),
                ],
              ],
            ),
          );
        },
      ),
    ),
  );
}
