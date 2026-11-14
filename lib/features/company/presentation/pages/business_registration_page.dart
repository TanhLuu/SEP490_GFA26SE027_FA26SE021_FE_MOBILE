import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/business_registration_repository.dart';

import '../bloc/business_registration_cubit.dart';

import '../widgets/business_registration_registration_detail.dart';

class BusinessRegistrationPage extends StatelessWidget {
  const BusinessRegistrationPage({super.key, this.id});
  final String? id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(id),
    create: (_) =>
        BusinessRegistrationCubit(context.read<BusinessRegistrationRepository>(), id)..load(),
    child: BusinessRegistrationRegistrationDetail(isNew: id == null),
  );
}
