import 'company_connection.dart';
import 'trade_details.dart';

import 'product_category_summary.dart';
import 'networking_models_helpers.dart';

final class BusinessNeed {
  const BusinessNeed({
    required this.businessNeedId,
    required this.companyId,
    required this.title,
    required this.description,
    required this.needType,
    required this.status,
    this.expiresAt,
    this.connection,
    this.trade = const TradeDetails(),
    this.unitName,
    this.packContentUnitName,
    this.version = 0,
    this.associationScopeTenantIds = const [],
    this.productCategory,
    this.companyName,
  });

  factory BusinessNeed.fromJson(Map<String, dynamic> row) => BusinessNeed(
    productCategory: row['productCategory'] is Map
        ? ProductCategorySummary.fromJson(networkingMap(row['productCategory']))
        : null,
    connection: row['connection'] is Map
        ? CompanyConnection.fromJson(networkingMap(row['connection']))
        : null,
    expiresAt: networkingDate(row, 'expiresAt'),
    trade: row['trade'] is Map
        ? TradeDetails.fromJson(networkingMap(row['trade']))
        : const TradeDetails(),
    unitName: networkingOptional(row, 'unitName'),
    packContentUnitName: networkingOptional(row, 'packContentUnitName'),
    businessNeedId: networkingString(row, 'businessNeedId'),
    companyId: networkingString(row, 'companyId'),
    companyName: networkingOptional(row, 'companyName'),
    title: networkingString(row, 'title'),
    description: networkingOptional(row, 'description') ?? '',
    needType: networkingString(row, 'needType'),
    status: networkingString(row, 'status'),
    version: (row['version'] as num?)?.toInt() ?? 0,
    associationScopeTenantIds: (row['associationScopeTenantIds'] as List? ?? const [])
        .cast<String>(),
  );

  final CompanyConnection? connection;
  final DateTime? expiresAt;
  bool canExtendAt(DateTime now, int days) =>
      (status == 'ACTIVE' || status == 'PAUSED') &&
      expiresAt != null &&
      expiresAt!.isAfter(now) &&
      expiresAt!.isBefore(now.add(Duration(days: days)));
  String get displayStatus =>
      (status == 'ACTIVE' || status == 'PAUSED') &&
          expiresAt != null &&
          !expiresAt!.isAfter(DateTime.now())
      ? 'CLOSED'
      : status;
  final TradeDetails trade;
  final String? unitName, packContentUnitName;
  final String businessNeedId;
  final String companyId;

  /// Who posted it; only in the association's posts.
  final String? companyName;
  final String title;
  final String description;
  final String needType;
  final String status;
  final int version;
  final List<String> associationScopeTenantIds;
  final ProductCategorySummary? productCategory;
}
