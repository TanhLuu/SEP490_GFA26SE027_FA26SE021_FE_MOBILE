import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../bloc/company_bloc.dart';

import 'company_page_helpers.dart';

class CompanyProfilePage extends StatelessWidget {
  const CompanyProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<CompanyBloc, CompanyState>(
    builder: (context, state) => Scaffold(
      appBar: dLargeTitleBar('Hồ sơ doanh nghiệp'),
      body: RefreshIndicator(
        onRefresh: () => context.read<CompanyBloc>().ask(CompanyLoadRequested()),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                failure: state.failure!,
                reload: () => context.read<CompanyBloc>().add(CompanyLoadRequested()),
              ),
            if (state.profile != null) ...companyProfileSections(context, state),
          ],
        ),
      ),
    ),
  );
}
