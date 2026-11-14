import '../bloc/intake_bloc.dart';
import '../bloc/association_directory_bloc.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/membership_repository.dart';

import 'membership_page_helpers.dart';
import '../widgets/membership_intake_form.dart';

class MembershipIntakePage extends StatelessWidget {
  const MembershipIntakePage({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => IntakeBloc(context.read<MembershipRepository>(), ownerCompanyId(context)),
      ),
      BlocProvider(
        create: (_) => AssociationDirectoryBloc(
          context.read<MembershipRepository>(),
          companyId: ownerCompanyId(context),
        )..add(const AssociationDirectoryLoadRequested()),
      ),
    ],
    child: const MembershipIntakeForm(),
  );
}
