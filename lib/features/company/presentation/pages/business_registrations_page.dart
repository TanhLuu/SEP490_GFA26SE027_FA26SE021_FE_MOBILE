import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/business_registration_repository.dart';

import '../bloc/business_registration_bloc.dart';

import '../widgets/business_registration_list.dart';
import '../company_routes.dart';

class BusinessRegistrationsPage extends StatelessWidget {
  const BusinessRegistrationsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        RegistrationListBloc(context.read<BusinessRegistrationRepository>())
          ..add(RegistrationListLoadRequested()),
    // An approved company has exactly one registration: the list would be a page with one row, so
    // it is replaced by that registration (Back returns to where the list was opened from).
    child: BlocListener<RegistrationListBloc, RegistrationListState>(
      listenWhen: (previous, next) => previous.loading && !next.loading,
      listener: (context, state) {
        if (state.failure == null &&
            state.total == 1 &&
            state.items.length == 1 &&
            state.items.first.status == 'APPROVED') {
          context.replace('$businessRegistrationsPath/${state.items.first.registrationId}');
        }
      },
      child: const BusinessRegistrationList(),
    ),
  );
}
