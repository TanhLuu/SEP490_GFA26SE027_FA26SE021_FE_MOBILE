import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/networking_repository.dart';
import '../bloc/company_name_bloc.dart';

/// Names are resolved in the current authenticated scope, with no shared cross-account cache.
class CompanyName extends StatelessWidget {
  const CompanyName({
    super.key,
    required this.tenantId,
    required this.companyId,
    this.style,
    this.name,
  });
  final String tenantId;
  final String companyId;
  final TextStyle? style;
  final String? name;
  @override
  Widget build(BuildContext context) => name != null && name!.isNotEmpty
      ? Text(name!, style: style)
      : tenantId.isEmpty
      ? Text('Chưa có tên doanh nghiệp', style: style)
      : BlocProvider(
          key: ValueKey((context.read<NetworkingRepository>(), tenantId, companyId)),
          create: (_) =>
              CompanyNameBloc(context.read<NetworkingRepository>(), tenantId, companyId)
                ..add(const CompanyNameLoadRequested()),
          child: BlocBuilder<CompanyNameBloc, String?>(
            builder: (context, name) => Text(name ?? 'Chưa có tên doanh nghiệp', style: style),
          ),
        );
}
