import '../bloc/introduction_action_bloc.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../core/widgets/inline_alert.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

import 'activity_directory_picker.dart';

/// Introduce this Company (or another member) to a business of the same association.
class ActivitySendIntroduction extends StatefulWidget {
  const ActivitySendIntroduction({super.key, required this.companyId, required this.tenantId});
  final String companyId;
  final String tenantId;

  @override
  State<ActivitySendIntroduction> createState() => _SendIntroductionState();
}

class _SendIntroductionState extends State<ActivitySendIntroduction> {
  bool _fromSelf = true;
  CompanyProfile? _from;
  CompanyProfile? _to;
  final _message = TextEditingController();
  late final IntroductionActionBloc _actions = IntroductionActionBloc(
    context.read<NetworkingRepository>(),
    widget.companyId,
  );

  @override
  void dispose() {
    _actions.close();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await _actions.ask(
      IntroductionActionSendRequested(
        widget.tenantId,
        _fromSelf ? widget.companyId : _from?.companyId,
        _to?.companyId,
        _message.text,
      ),
    );
    if (ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã gửi lời giới thiệu.')));
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<IntroductionActionBloc, IntroductionActionState>(
    bloc: _actions,
    builder: (context, state) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Text('Giới thiệu hai doanh nghiệp', style: AppTypography.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Doanh nghiệp hội viên có thể giới thiệu hai doanh nghiệp trong cùng hiệp hội khi hiệp hội bật tính năng giới thiệu hội viên.',
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text('Ai được giới thiệu?', style: AppTypography.caption),
          const SizedBox(height: 6),
          SegmentedChoice<bool>(
            options: const [(true, 'Doanh nghiệp của tôi'), (false, 'Doanh nghiệp khác')],
            selected: _fromSelf,
            onChanged: (value) {
              if (!state.busy) setState(() => _fromSelf = value);
            },
          ),
          if (!_fromSelf) ...[
            const SizedBox(height: AppSpacing.s3),
            ActivityDirectoryPicker(
              label: 'Doanh nghiệp được giới thiệu',
              tenantId: widget.tenantId,
              value: _from,
              onChanged: (company) => setState(() => _from = company),
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          ActivityDirectoryPicker(
            label: 'Giới thiệu tới',
            tenantId: widget.tenantId,
            value: _to,
            onChanged: (company) => setState(() => _to = company),
          ),
          const SizedBox(height: AppSpacing.s3),
          TextField(
            controller: _message,
            maxLength: 4000,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Lời nhắn (không bắt buộc)'),
          ),
          if (state.error != null) InlineAlert(tone: AlertTone.danger, message: state.error!),
          const SizedBox(height: AppSpacing.s3),
          FilledButton(
            onPressed: state.busy ? null : _submit,
            child: Text(state.busy ? 'Đang gửi…' : 'Gửi lời giới thiệu'),
          ),
        ],
      ),
    ),
  );
}
