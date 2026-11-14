import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/business_registration_repository.dart';

import '../bloc/business_registration_cubit.dart';

import '../widgets/business_registration_registration_list.dart';

class BusinessRegistrationsPage extends StatelessWidget {
  const BusinessRegistrationsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RegistrationListCubit(context.read<BusinessRegistrationRepository>())..load(),
    child: const BusinessRegistrationRegistrationList(),
  );
}
