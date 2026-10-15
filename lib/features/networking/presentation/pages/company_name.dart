import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/networking_repository.dart';
import '../bloc/company_name_cubit.dart';

/// Names are resolved in the current authenticated scope, with no shared cross-account cache.
class CompanyName extends StatelessWidget {
  const CompanyName({super.key, required this.tenantId, required this.companyId, this.style});
  final String tenantId;
  final String companyId;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey((context.read<NetworkingRepository>(), tenantId, companyId)),
    create: (_) =>
        CompanyNameCubit(context.read<NetworkingRepository>(), tenantId, companyId)..load(),
    child: BlocBuilder<CompanyNameCubit, String?>(
      builder: (context, name) => Text(name ?? 'Chưa có tên doanh nghiệp', style: style),
    ),
  );
}
