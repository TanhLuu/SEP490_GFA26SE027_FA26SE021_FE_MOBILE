import 'dart:typed_data';
import 'association_identity.dart';
export 'association_identity.dart';
import 'association_profile.dart';
export 'association_profile.dart';
import 'association_availability.dart';
export 'association_availability.dart';
import 'membership_history_entry.dart';
export 'membership_history_entry.dart';
import 'allowance_field.dart';
export 'allowance_field.dart';
import 'allowance_usage.dart';
export 'allowance_usage.dart';
import 'association_summary.dart';
export 'association_summary.dart';
import 'membership_result_page.dart';
export 'membership_result_page.dart';
import 'membership_record.dart';
export 'membership_record.dart';
import 'membership_application_view.dart';
export 'membership_application_view.dart';
import 'membership_options.dart';
export 'membership_options.dart';
import 'package_subscription_view.dart';
export 'package_subscription_view.dart';
import 'package_renewal_quote.dart';
export 'package_renewal_quote.dart';
import 'package_purchase_request.dart';
export 'package_purchase_request.dart';
import 'package_purchase_result.dart';
export 'package_purchase_result.dart';

abstract interface class MembershipRepository {
  Future<AssociationIdentity> associationIdentity(String tenant);
  Future<Uint8List> associationLogo(String subdomain);
  Future<AssociationProfile> readAssociationProfile(String tenant);
  Future<AssociationAvailability> readAssociationAvailability(String tenant);
  Future<List<MembershipHistoryEntry>> membershipHistory(String company, String member);
  Future<List<AllowanceField>> allowanceDefinitions();
  Future<List<AllowanceUsage>> membershipUsage(String company, String tenant);
  Future<MembershipResultPage<AssociationSummary>> associationDirectory(
    String? company,
    String term,
    int page,
  );
  Future<MembershipResultPage<MembershipRecord>> entries(
    String company,
    int page, {
    bool applications = false,
    bool invitations = false,
  });
  Future<MembershipRecord> readMembership(String company, String member);
  Future<MembershipApplicationView> readApplication(String id);
  Future<MembershipApplicationView> startApplication(String company, String tenant);
  Future<String?> answerInvitation(String company, String id, bool accept);
  Future<MembershipOptions> packageOptions(String company, String tenant);
  Future<List<PackageSubscriptionView>> subscriptions(String company, String member);
  Future<PackageRenewalQuote> previewRenewal(String company, String member);
  Future<PackagePurchaseResult> buyPackage(
    String company,
    String member,
    PackagePurchaseRequest request,
  );
  Future<PackagePurchaseResult> retryInvoice(String company, String member, String subscription);
  Future<void> reconcilePackage(String company, String id, String subscriptionId);
  Future<void> cancelPackage(String company, String id, String subscriptionId);
  Future<Uint8List> downloadDocument(String id, String documentId);
  Future<void> submit(String id, int version);

  /// Takes back a join request the association has not decided (draft or submitted).
  Future<void> withdrawApplication(String id, int version);
  Future<void> leave(
    String companyId,
    String id,
    int version, {
    bool cancelPendingPurchase = false,
  });
}
