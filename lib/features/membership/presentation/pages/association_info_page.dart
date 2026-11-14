import '../bloc/association_profile_cubit.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import '../../domain/membership_repository.dart';
import '../widgets/association_tint.dart';

/// Opens what the company can read about an association: introduction and contacts.
Future<void> showAssociationInfo(BuildContext context, {required String tenantId, String? name}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AssociationInfoPage(tenantId: tenantId, name: name),
      ),
    );

/// An association as its members see it (design D): its color as the header with the name, then
/// the introduction and the contacts (mail and call open from here).
class AssociationInfoPage extends StatefulWidget {
  const AssociationInfoPage({super.key, required this.tenantId, this.name});
  final String tenantId;
  final String? name;

  @override
  State<AssociationInfoPage> createState() => _AssociationInfoPageState();
}

class _AssociationInfoPageState extends State<AssociationInfoPage> {
  late final _cubit = AssociationProfileCubit(context.read<MembershipRepository>(), widget.tenantId)
    ..load();

  void _reload() => _cubit.load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<AssociationProfileCubit, LoadState<AssociationProfile>>(
      bloc: _cubit,
      builder: (context, snapshot) {
        final profile = snapshot.data ?? const AssociationProfile();
        final name = profile.displayName.isNotEmpty
            ? profile.displayName
            : widget.name ?? 'Hiệp hội';
        final short = profile.shortName;
        final description = profile.description;
        final contacts = [
          if (profile.contactEmail.isNotEmpty)
            (
              icon: Icons.mail_outline_rounded,
              label: 'Email',
              value: profile.contactEmail,
              uri: Uri(scheme: 'mailto', path: profile.contactEmail),
            ),
          if (profile.contactPhone.isNotEmpty)
            (
              icon: Icons.call_outlined,
              label: 'Điện thoại',
              value: profile.contactPhone,
              uri: Uri(scheme: 'tel', path: profile.contactPhone),
            ),
          if (profile.addressText.isNotEmpty)
            (
              icon: Icons.place_outlined,
              label: 'Địa chỉ',
              value: profile.addressText,
              uri: null as Uri?,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AssociationInfoContent(widget: widget, name: name, short: short),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                children: [
                  if (snapshot.loading) const LinearProgressIndicator(),
                  if (snapshot.failure != null) ...[
                    Text(
                      'Chưa tải được thông tin hiệp hội. Vui lòng thử lại.',
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _reload, child: const Text('Thử lại')),
                  ],
                  if (snapshot.data != null) ...[
                    const _Heading('Giới thiệu'),
                    Text(
                      description.isEmpty ? 'Hiệp hội chưa cập nhật phần giới thiệu.' : description,
                      style: description.isEmpty
                          ? AppTypography.bodyMedium.copyWith(color: AppColors.textMuted)
                          : AppTypography.bodyLarge.copyWith(fontSize: 17, height: 28 / 17),
                    ),
                    const SizedBox(height: 28),
                    const _Heading('Liên hệ'),
                    if (contacts.isEmpty)
                      Text(
                        'Hiệp hội chưa công bố thông tin liên hệ.',
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
                      )
                    else
                      _AssociationInfoDetails(contacts: contacts),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _AssociationInfoDetails extends StatelessWidget {
  const _AssociationInfoDetails({required this.contacts});

  final List<({IconData icon, String label, Uri? uri, String value})> contacts;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final contacts = this.contacts;
    return Material(
      color: AppColors.card,
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, contact) in contacts.indexed) ...[
            if (index > 0) Divider(height: 1, indent: 54, color: AppColors.border),
            InkWell(
              onTap: contact.uri == null
                  ? null
                  : () => launchUrl(contact.uri!, mode: LaunchMode.externalApplication),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(contact.icon, size: 22, color: AppColors.textPrimary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(contact.label, style: AppTypography.caption),
                          const SizedBox(height: 2),
                          SelectableText(contact.value, style: AppTypography.bodyLarge),
                        ],
                      ),
                    ),
                    if (contact.uri != null)
                      Icon(Icons.chevron_right_rounded, color: AppColors.textPlaceholder),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssociationInfoContent extends StatelessWidget {
  const _AssociationInfoContent({required this.widget, required this.name, required this.short});

  final AssociationInfoPage widget;
  final String name;
  final String short;

  @override
  Widget build(BuildContext context) {
    // Keep palette updates when this extracted widget is const.
    Theme.of(context);
    final widget = this.widget;
    final name = this.name;
    final short = this.short;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AssociationColoredBox(
        tenantId: widget.tenantId,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Quay lại',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AssociationMark(
                        tenantId: widget.tenantId,
                        name: name,
                        shortName: short,
                        size: 60,
                        onColor: true,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        short.isEmpty ? 'Thông tin hiệp hội' : 'Hiệp hội · $short',
                        style: AppTypography.bodySemiBold.copyWith(
                          fontSize: 14,
                          color: const Color(0xC7FFFFFF),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        header: true,
                        child: Text(
                          name,
                          style: AppTypography.brandTitle.copyWith(
                            fontSize: 28,
                            height: 33 / 28,
                            letterSpacing: -.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.titleLarge.copyWith(
          fontSize: 22,
          height: 28 / 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -.3,
        ),
      ),
    ),
  );
}
