import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/business_registration_repository.dart';

import '../bloc/business_registration_bloc.dart';

import '../widgets/business_registration_list.dart';

class BusinessRegistrationsPage extends StatelessWidget {
  const BusinessRegistrationsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        RegistrationListBloc(context.read<BusinessRegistrationRepository>())
          ..add(RegistrationListLoadRequested()),
    child: const BusinessRegistrationList(),
  );
}
