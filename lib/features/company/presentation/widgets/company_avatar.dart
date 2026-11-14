import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/company_mark.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../data/company_logo_cache.dart';
import '../../domain/company_repository.dart';
import '../bloc/company_logo_cubit.dart';

/// Feature-owned loading wrapper around the shared logo/initials display.
class CompanyAvatar extends StatelessWidget {
  const CompanyAvatar({super.key, required this.companyId, required this.name, this.size = 48});
  final String companyId, name;
  final double size;
  static void forget(String companyId) => CompanyLogoCache.forget(companyId);
  @override
  Widget build(BuildContext context) {
    CompanyRepository? repository;
    try {
      repository = context.read<CompanyRepository>();
    } on ProviderNotFoundException {
      // Previews without an API provider still show initials.
    }
    return BlocProvider(
      key: ValueKey(companyId),
      create: (_) => CompanyLogoCubit(repository, companyId)..load(),
      child: BlocBuilder<CompanyLogoCubit, LoadState<Uint8List?>>(
        builder: (context, state) => CompanyMark(name: name, bytes: state.data, size: size),
      ),
    );
  }
}
