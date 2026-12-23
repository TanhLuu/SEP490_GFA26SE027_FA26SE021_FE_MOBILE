import '../../domain/company_record.dart';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/json_readers.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/record_widgets.dart';
import '../../../../core/widgets/unsaved_changes.dart';

/// The profile fields an owner may publish, as on BizConnect Web (`public-profile-settings`).
const _fields = [
  (
    field: 'description',
    flag: 'publicShowDescription',
    input: 'showDescription',
    label: 'Giới thiệu',
  ),
  (
    field: 'foundedDate',
    flag: 'publicShowFoundedDate',
    input: 'showFoundedDate',
    label: 'Ngày thành lập',
  ),
  (field: 'email', flag: 'publicShowEmail', input: 'showEmail', label: 'Email doanh nghiệp'),
  (
    field: 'phone',
    flag: 'publicShowPhone',
    input: 'showPhone',
    label: 'Số điện thoại doanh nghiệp',
  ),
  (
    field: 'address',
    flag: 'publicShowAddress',
    input: 'showAddress',
    label: 'Địa chỉ doanh nghiệp',
  ),
];

/// Lets the owner choose what guests see on the public company profile. Name and industries are
/// always shown; a field without data cannot be published.
class PublicProfileSettings extends StatefulWidget {
  const PublicProfileSettings({
    super.key,
    required this.company,
    required this.writable,
    required this.onSave,
    required this.onPreview,
    this.collapsible = false,
  });

  final CompanyRecord company;
  final bool writable;
  final Future<bool> Function(Json values) onSave;
  final VoidCallback onPreview;
  final bool collapsible;

  @override
  State<PublicProfileSettings> createState() => _PublicProfileSettingsState();
}

class _PublicProfileSettingsState extends State<PublicProfileSettings>
    with AutomaticKeepAliveClientMixin {
  late Map<String, bool> _initial = _read(widget.company);
  late Map<String, bool> _values = Map.of(_initial);
  bool _saving = false;
  bool _saved = false;

  Map<String, bool> _read(CompanyRecord company) => {
    for (final f in _fields)
      f.input: company.text(f.field).isNotEmpty && company.field(f.flag) == true,
    'showRepresentative': company.publicShowRepresentative == true,
  };

  @override
  void didUpdateWidget(covariant PublicProfileSettings old) {
    super.didUpdateWidget(old);
    // A reloaded profile (new version) becomes the saved baseline; choices not saved yet are kept.
    if (old.company.version != widget.company.version) {
      final saved = _read(widget.company);
      _values = {
        for (final MapEntry(:key, :value) in saved.entries)
          key: _values[key] != _initial[key] && _publishable(key) ? _values[key]! : value,
      };
      _initial = saved;
    }
  }

  bool _publishable(String input) =>
      _fields.where((f) => f.input == input).every((f) => widget.company.text(f.field).isNotEmpty);

  /// Scrolling away must not drop choices that are not saved yet.
  @override
  bool get wantKeepAlive => _changed || _saving;

  bool get _changed => _values.entries.any((e) => _initial[e.key] != e.value);

  Future<void> _submit() async {
    if (!widget.writable || !_changed || _saving) return;
    setState(() {
      _saving = true;
      _saved = false;
    });
    final ok = await widget.onSave(Map<String, Object?>.of(_values));
    if (mounted) {
      setState(() {
        _saving = false;
        _saved = ok;
      });
      updateKeepAlive();
    }
  }

  Widget _toggle({
    required String input,
    required String label,
    required String hint,
    required bool enabled,
  }) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    value: _values[input] ?? false,
    onChanged: enabled
        ? (value) => setState(() {
            _values[input] = value;
            _saved = false;
            updateKeepAlive();
          })
        : null,
    title: Text(label, style: AppTypography.bodySemiBold),
    subtitle: Text(hint, style: AppTypography.caption),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return UnsavedChanges(dirty: _changed && !_saving, child: _panel());
  }

  Widget _panel() {
    if (!widget.collapsible) {
      return RecordCard(title: 'Thông tin công khai', children: _content());
    }
    return AppPanel(
      padding: EdgeInsets.zero,
      children: [
        ExpansionTile(
          maintainState: true,
          tilePadding: const EdgeInsets.all(AppSpacing.s4),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            0,
            AppSpacing.s4,
            AppSpacing.s4,
          ),
          title: Text('Thông tin công khai', style: AppTypography.bodySemiBold),
          subtitle: Text('Chọn thông tin hiển thị và xem trước', style: AppTypography.caption),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: spaced(_content(), AppSpacing.s3),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _content() => [
    const InlineAlert(
      message:
          'Tên doanh nghiệp và ngành nghề luôn hiển thị để nhận diện. Chọn thêm những thông tin bạn đồng ý công khai cho khách chưa đăng nhập.',
    ),
    for (final f in _fields)
      _toggle(
        input: f.input,
        label: 'Công khai ${f.label.toLowerCase()}',
        hint: widget.company.text(f.field).isEmpty
            ? 'Chưa có dữ liệu. Cập nhật thông tin doanh nghiệp trước khi bật.'
            : 'Đã có dữ liệu trong hồ sơ.',
        enabled: widget.writable && !_saving && widget.company.text(f.field).isNotEmpty,
      ),
    const Divider(height: 1),
    _toggle(
      input: 'showRepresentative',
      label: 'Công khai tên người đại diện trên nền tảng',
      hint:
          'Chỉ hiện tên tài khoản đang đại diện doanh nghiệp do IAM xác nhận. Không công khai email hay số điện thoại tài khoản; đây không phải xác nhận đại diện pháp luật.',
      enabled: widget.writable && !_saving,
    ),
    Text(
      'Mã số thuế, tên pháp lý, email/số điện thoại tài khoản, giấy tờ và lịch sử xét duyệt luôn được giữ riêng tư.',
      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
    ),
    if (_changed)
      Text(
        'Bạn có thay đổi chưa lưu. Bản xem trước dùng thiết lập đã lưu.',
        style: AppTypography.caption.copyWith(color: AppColors.textMuted),
      ),
    if (_saved) const InlineAlert(tone: AlertTone.success, message: 'Đã lưu thiết lập công khai.'),
    const SizedBox(height: AppSpacing.s1),
    FilledButton(
      onPressed: widget.writable && _changed && !_saving ? _submit : null,
      child: Text(_saving ? 'Đang lưu…' : 'Lưu thiết lập'),
    ),
    OutlinedButton(
      onPressed: widget.writable && !_changed ? widget.onPreview : null,
      child: const Text('Xem trước thông tin đã lưu'),
    ),
  ];
}
