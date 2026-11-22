import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/business_registration_repository.dart';

import '../bloc/business_registration_bloc.dart';

import '../widgets/business_registration_detail.dart';

class BusinessRegistrationPage extends StatelessWidget {
  const BusinessRegistrationPage({super.key, this.id});
  final String? id;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey(id),
    create: (_) =>
        BusinessRegistrationBloc(context.read<BusinessRegistrationRepository>(), id)
          ..add(BusinessRegistrationLoadRequested()),
    child: BusinessRegistrationDetail(isNew: id == null),
  );
}
