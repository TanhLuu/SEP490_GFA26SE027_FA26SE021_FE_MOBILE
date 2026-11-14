import 'package:bizconnect_mobile/features/company/company_api.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/directory_search_cubit.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_typography.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/d_list.dart';
import '../../../../core/widgets/inline_alert.dart';

import 'package:bizconnect_mobile/features/community/community_api.dart';

import 'activity_directory_picker.dart';
import '../pages/activity_pages_helpers.dart';

class ActivityDirectoryPickerContent extends StatelessWidget {
  const ActivityDirectoryPickerContent({super.key, required this.cubit, required this.widget});

  final DirectorySearchCubit cubit;
  final ActivityDirectoryPicker widget;

  @override
  Widget build(BuildContext context) {
    final cubit = this.cubit;
    final widget = this.widget;
    return BlocBuilder<DirectorySearchCubit, DirectorySearchState>(
      bloc: cubit,
      builder: (context, snapshot) {
        if (!snapshot.started) return const SizedBox.shrink();
        if (snapshot.loading) {
          return const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator());
        }
        if (snapshot.failure != null) {
          return InlineAlert(
            tone: AlertTone.danger,
            message: activityDescribe(communityFailure(snapshot.failure!)),
          );
        }
        final items = snapshot.items;
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Không tìm thấy doanh nghiệp.', style: AppTypography.caption),
          );
        }
        return Column(
          children: [
            for (final (index, company) in items.indexed)
              DListRow(
                leading: CompanyAvatar(
                  companyId: company.companyId,
                  name: company.displayName,
                  size: 36,
                ),
                title: company.displayName,
                subtitle: company.industries.isEmpty ? null : company.industries.join(' · '),
                trailing: Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                last: index == items.length - 1,
                onTap: () => widget.onChanged(company),
              ),
          ],
        );
      },
    );
  }
}
