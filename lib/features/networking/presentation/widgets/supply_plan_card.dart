import 'package:flutter/material.dart';
import 'package:bizconnect_mobile/features/company/company_api.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/app_ui.dart';
import '../../../../core/widgets/d_list.dart';
import '../../domain/networking_models.dart';

const _times = {
  'MET': ('Kịp thời gian', StatusTone.success),
  'NOT_MET': ('Không kịp', StatusTone.warning),
  'UNKNOWN': ('Chưa rõ thời gian', StatusTone.neutral),
};
const _amounts = {
  'MET': ('Trong ngân sách', StatusTone.success),
  'NOT_MET': ('Vượt ngân sách', StatusTone.warning),
  'UNKNOWN': ('Chưa ước tính được', StatusTone.neutral),
};

String _number(num value) {
  final fixed = value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return parts.length > 1 ? '$whole,${parts[1]}' : whole;
}

String _money(num? value) => value == null ? '—' : '${_number(value.round())} đ';

/// Advisory sourcing (BUY) or distribution (SELL) plan over the most relevant suggestions, shown
/// above the list. The owner still contacts each partner from its own card and decides.
class SupplyPlanCard extends StatelessWidget {
  const SupplyPlanCard({super.key, required this.plan});
  final SupplyPlan? plan;

  @override
  Widget build(BuildContext context) {
    final plan = this.plan;
    if (plan == null || (plan.status == 'NOT_APPLICABLE' && plan.reason != 'LOT_PRICE')) {
      return const SizedBox.shrink();
    }
    final unit = plan.unitName ?? '';
    final title = plan.buying ? 'Phương án gom nguồn cung' : 'Phương án phân phối lô hàng';
    final target = _number(plan.targetQuantity ?? 0);
    if (plan.status == 'NOT_APPLICABLE' || plan.status == 'SINGLE_PARTNER') {
      return DQuietBox(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: Text(
            plan.status == 'NOT_APPLICABLE'
                ? (plan.notes.isEmpty ? '' : plan.notes.first)
                : plan.buying
                ? 'Có ${plan.sufficientPartnerCount} nhà cung cấp một mình đáp ứng đủ $target $unit.'
                : 'Có ${plan.sufficientPartnerCount} bên mua có thể lấy hết $target $unit của bạn.',
          ),
        ),
      );
    }
    final combined = plan.status == 'COMBINED';
    return _SupplyPlanCardContent(
      title: title,
      combined: combined,
      plan: plan,
      target: target,
      unit: unit,
    );
  }
}

class _SupplyPlanCardContent extends StatelessWidget {
  const _SupplyPlanCardContent({
    required this.title,
    required this.combined,
    required this.plan,
    required this.target,
    required this.unit,
  });

  final String title;
  final bool combined;
  final SupplyPlan plan;
  final String target;
  final String unit;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final title = this.title;
    final combined = this.combined;
    final plan = this.plan;
    final target = this.target;
    final unit = this.unit;
    return Semantics(
      container: true,
      label: title,
      child: DQuietBox(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.s2,
                runSpacing: AppSpacing.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(title, style: AppTypography.bodySemiBold),
                  StatusBadge(
                    label: combined
                        ? 'Đủ ${plan.coveragePercent}%'
                        : 'Đạt ${plan.coveragePercent}%',
                    tone: combined ? StatusTone.success : StatusTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                '${plan.buying ? 'Gom' : 'Phân phối'} ${_number(plan.allocatedQuantity)} / $target $unit '
                'từ ${plan.parts.length} ${plan.buying ? 'nhà cung cấp' : 'bên mua'}.',
              ),
              for (final part in plan.parts)
                _SupplyPlanCardSection(unit: unit, plan: plan, part: part),
              if (plan.estimatedAmount != null || plan.amountStatus != null) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(
                  '${plan.buying ? 'Chi phí ước tính' : 'Doanh thu ước tính'}: ${_money(plan.estimatedAmount)}'
                  '${plan.buying && plan.budget != null ? ' · Ngân sách ${_money(plan.budget)}' : ''}',
                ),
                if (plan.buying && _amounts[plan.amountStatus] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s1),
                    child: StatusBadge(
                      label: _amounts[plan.amountStatus]!.$1,
                      tone: _amounts[plan.amountStatus]!.$2,
                    ),
                  ),
              ],
              for (final note in plan.notes)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1),
                  child: Text('• $note', style: AppTypography.caption),
                ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'Hệ thống chỉ đề xuất; doanh nghiệp tự thỏa thuận và quyết định với từng đối tác.',
                style: AppTypography.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupplyPlanCardSection extends StatelessWidget {
  const _SupplyPlanCardSection({required this.unit, required this.plan, required this.part});
  final SupplyPlanPart part;

  final String unit;
  final SupplyPlan plan;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final unit = this.unit;
    final plan = this.plan;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CompanyAvatar(companyId: part.companyId, name: part.displayName, size: 28),
                  const SizedBox(width: AppSpacing.s2),
                  Expanded(child: Text(part.displayName, style: AppTypography.bodySemiBold)),
                ],
              ),
              if (part.postTitle.isNotEmpty) Text(part.postTitle, style: AppTypography.caption),
              Text(
                'Phân bổ ${_number(part.allocatedQuantity)} $unit (${part.sharePercent}%) · '
                '${plan.buying ? 'có' : 'cần'} ${part.partnerQuantityText}',
              ),
              if (part.minOrderQuantity != null)
                Text(
                  'Đơn tối thiểu ${_number(part.minOrderQuantity!)} $unit',
                  style: AppTypography.caption,
                ),
              if (part.unitPrice != null || part.partAmount != null)
                Text(
                  '${part.unitPrice == null ? '' : '${_money(part.unitPrice)}/$unit · '}'
                  '${plan.buying ? 'Thành tiền' : 'Doanh thu'} ${_money(part.partAmount)}',
                  style: AppTypography.caption,
                ),
              if (part.specification != null)
                Text('Quy cách: ${part.specification}', style: AppTypography.caption),
              if (part.location != null) Text(part.location!, style: AppTypography.caption),
              const SizedBox(height: AppSpacing.s1),
              StatusBadge(
                label: (_times[part.timeStatus] ?? _times['UNKNOWN']!).$1,
                tone: (_times[part.timeStatus] ?? _times['UNKNOWN']!).$2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
