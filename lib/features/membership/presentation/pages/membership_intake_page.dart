import '../bloc/intake_cubit.dart';
import '../bloc/association_directory_cubit.dart';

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
        create: (_) => IntakeCubit(context.read<MembershipRepository>(), ownerCompanyId(context)),
      ),
      BlocProvider(
        create: (_) => AssociationDirectoryCubit(
          context.read<MembershipRepository>(),
          companyId: ownerCompanyId(context),
        )..load(),
      ),
    ],
    child: const MembershipIntakeForm(),
  );
}
