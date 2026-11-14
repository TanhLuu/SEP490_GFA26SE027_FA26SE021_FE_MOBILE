import '../bloc/directory_preview_cubit.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/d_list.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

import '../networking_paths.dart';
import '../networking_identity.dart';

import 'discovery_company_card.dart';

/// A few member businesses of the association to invite, with a way to the whole directory
/// (shown in Kết nối under the invitations sent).
class DirectoryPreview extends StatefulWidget {
  const DirectoryPreview({super.key, required this.tenantId, required this.onChanged});
  final String tenantId;
  final VoidCallback onChanged;
  @override
  State<DirectoryPreview> createState() => _DirectoryPreviewState();
}

class _DirectoryPreviewState extends State<DirectoryPreview> {
  late DirectoryPreviewCubit _cubit = DirectoryPreviewCubit(
    context.read<NetworkingRepository>(),
    widget.tenantId,
    ownCompanyId(context),
  )..load();

  void _reload() {
    _cubit.load();
    widget.onChanged();
  }

  @override
  void didUpdateWidget(DirectoryPreview old) {
    super.didUpdateWidget(old);
    if (old.tenantId != widget.tenantId) {
      _cubit.close();
      _cubit = DirectoryPreviewCubit(
        context.read<NetworkingRepository>(),
        widget.tenantId,
        ownCompanyId(context),
      )..load();
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DirectoryPreviewCubit, LoadState<List<CompanyProfile>>>(
        bloc: _cubit,
        builder: (context, snapshot) {
          if (snapshot.loading) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(),
            );
          }
          if (snapshot.failure != null) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(child: Text('Chưa tải được danh bạ.', style: AppTypography.bodyMedium)),
                  TextButton(onPressed: _reload, child: const Text('Thử lại')),
                ],
              ),
            );
          }
          final companies = snapshot.data ?? const <CompanyProfile>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (companies.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Chưa có doanh nghiệp hội viên khác.',
                    style: AppTypography.bodyMedium,
                  ),
                ),
              for (final company in companies)
                DiscoveryCompanyCard(
                  key: ValueKey((company.companyId, company.connection?.status)),
                  company: company,
                  tenantId: widget.tenantId,
                  onProfileClosed: _reload,
                ),
              DActionRow(
                icon: Icons.apartment_outlined,
                label: 'Hiển thị tất cả',
                onTap: () async {
                  await context.push(networkingCompaniesPath);
                  if (mounted) _reload();
                },
              ),
            ],
          );
        },
      );
}
