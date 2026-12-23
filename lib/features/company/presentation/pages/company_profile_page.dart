import 'package:flutter/material.dart';
import '../../../../core/widgets/d_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../bloc/company_bloc.dart';

import 'company_page_helpers.dart';

class CompanyProfilePage extends StatefulWidget {
  const CompanyProfilePage({super.key});
  @override
  State<CompanyProfilePage> createState() => _CompanyProfilePageState();
}

class _CompanyProfilePageState extends State<CompanyProfilePage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CompanyBloc, CompanyState>(
    // The error is at the top, while the buttons are further down the page.
    listenWhen: (previous, next) =>
        next.failure != null && !identical(previous.failure, next.failure),
    listener: (_, _) => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    }),
    builder: (context, state) => Scaffold(
      appBar: dLargeTitleBar('Hồ sơ doanh nghiệp'),
      body: RefreshIndicator(
        onRefresh: () => context.read<CompanyBloc>().ask(CompanyLoadRequested()),
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            if (state.loading || state.busy) const LinearProgressIndicator(),
            if (state.failure != null)
              RecordError(
                title: state.profile == null ? 'Không tải được dữ liệu' : 'Chưa thực hiện được',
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
