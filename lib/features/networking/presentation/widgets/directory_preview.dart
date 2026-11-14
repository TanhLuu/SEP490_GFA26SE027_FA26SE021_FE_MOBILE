import '../../../../core/bloc/load_bloc.dart';
import '../bloc/directory_preview_bloc.dart';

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
  late DirectoryPreviewBloc _bloc = DirectoryPreviewBloc(
    context.read<NetworkingRepository>(),
    widget.tenantId,
    ownCompanyId(context),
  )..add(LoadRequested());

  void _reload() {
    _bloc.add(LoadRequested());
    widget.onChanged();
  }

  @override
  void didUpdateWidget(DirectoryPreview old) {
    super.didUpdateWidget(old);
    if (old.tenantId != widget.tenantId) {
      _bloc.close();
      _bloc = DirectoryPreviewBloc(
        context.read<NetworkingRepository>(),
        widget.tenantId,
        ownCompanyId(context),
      )..add(LoadRequested());
    }
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DirectoryPreviewBloc, LoadState<List<CompanyProfile>>>(
        bloc: _bloc,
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
