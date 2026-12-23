import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/access_context.dart';
import 'package:bizconnect_mobile/features/auth/auth_api.dart';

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
    // An approved company with no other registration has nothing to choose from, so the list is
    // replaced by it (Back returns to where the list was opened from). With cancelled ones in the
    // history the list stays, so they remain reachable. A new owner whose access is not open yet stays
    // here too: the list opens the app for them.
    child: BlocListener<RegistrationListBloc, RegistrationListState>(
      listenWhen: (previous, next) => previous.loading && !next.loading,
      listener: (context, state) {
        final current = state.current;
        if (state.failure == null &&
            state.total == 1 &&
            current?.status == 'APPROVED' &&
            context.read<AuthBloc>().state.access is ResolvedAccess) {
          context.replace('$businessRegistrationsPath/${current!.registrationId}');
        }
      },
      child: const BusinessRegistrationList(),
    ),
  );
}
