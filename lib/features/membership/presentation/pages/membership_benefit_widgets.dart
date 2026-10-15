import 'package:flutter/material.dart';
import '../../../../core/network/json_readers.dart';

List<Widget> packageBenefitWidgets(Object? value, List<Json> definitions) =>
    jsonRows(value).map<Widget>((item) {
      final matches = definitions.where((definition) => definition['code'] == item['benefitCode']);
      final definition = matches.isEmpty ? <String, dynamic>{} : matches.first;
      final rawName = textOf(definition, 'name');
      final name = rawName.isEmpty ? 'Quyền lợi chưa có mô tả' : rawName;
      final unit = textOf(definition, 'unit');
      final limit = item['included'] != true
          ? 'Không có trong gói'
          : item['limitValue'] == null
          ? 'Không giới hạn'
          : '${item['limitValue']} $unit';
      return Text('$name · $limit');
    }).toList();

String usageDescription(Json item) {
  if (item['included'] != true) {
    return 'Không có trong gói';
  }
  final limit = item['limit'] == null ? 'Không giới hạn' : item['limit'].toString();
  final unit = textOf(item, 'unit');
  return 'Đã dùng ${item['used'] ?? 0} / $limit $unit';
}

class MembershipBenefitUsageList extends StatelessWidget {
  const MembershipBenefitUsageList({super.key, required this.usage});
  final List<Json> usage;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Quyền lợi và mức sử dụng', style: Theme.of(context).textTheme.titleMedium),
      for (final item in usage)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(textOf(item, 'name')),
          subtitle: Text(usageDescription(item)),
          trailing:
              item['periodEnd'] is String && DateTime.tryParse(item['periodEnd'] as String) != null
              ? Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(DateTime.parse(item['periodEnd'] as String).toLocal()),
                )
              : null,
        ),
    ],
  );
}
