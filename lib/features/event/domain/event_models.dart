// Participant view of Community events (community-event-service). Registration and payment truth
// stay in the Backend: the app only reports the state Community recorded.
import '../../../core/error/app_failure.dart';

Map<String, dynamic> _map(Object? value) {
  if (value is! Map) throw const AppFailure(FailureCategory.unexpected);
  return Map<String, dynamic>.from(value);
}

String _string(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! String) throw const AppFailure(FailureCategory.unexpected);
  return value;
}

String? _optional(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? _date(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is String ? DateTime.tryParse(value) : null;
}

DateTime _requiredDate(Map<String, dynamic> row, String key) =>
    _date(row, key) ?? (throw const AppFailure(FailureCategory.unexpected));

int _int(Map<String, dynamic> row, String key) {
  final value = row[key];
  if (value is! num) throw const AppFailure(FailureCategory.unexpected);
  return value.toInt();
}

/// Where an event stands for a participant, from its times and seats (the organizer's workflow state is not shown).
enum EventPhase {
  registrationSoon('Sắp mở đăng ký'),
  open('Đang nhận đăng ký'),
  full('Hết chỗ – nhận danh sách chờ'),
  registrationClosed('Đã đóng đăng ký'),
  live('Đang diễn ra'),
  ended('Đã kết thúc'),
  cancelling('Đang hủy'),
  cancelled('Đã hủy');

  const EventPhase(this.label);
  final String label;

  /// [taken] counts confirmed and payment-pending seats; unknown seats never mean "full".
  static EventPhase of({
    required String status,
    required DateTime startsAt,
    required DateTime? endsAt,
    required DateTime now,
    DateTime? opensAt,
    DateTime? closesAt,
    int? capacity,
    int? taken,
  }) {
    if (status == 'CANCELLED') return EventPhase.cancelled;
    if (status == 'CANCELLING') return EventPhase.cancelling;
    if (status == 'COMPLETED' || (endsAt != null && !now.isBefore(endsAt))) return EventPhase.ended;
    if (!now.isBefore(startsAt)) return EventPhase.live;
    if (status == 'PUBLISHED' || (opensAt != null && now.isBefore(opensAt))) {
      return EventPhase.registrationSoon;
    }
    if (status != 'OPEN' || (closesAt != null && !now.isBefore(closesAt))) {
      return EventPhase.registrationClosed;
    }
    if (capacity != null && taken != null && taken >= capacity) return EventPhase.full;
    return EventPhase.open;
  }
}

/// The company's own standing in an event; null when it has not registered.
enum Participation {
  pendingPayment('Chờ thanh toán'),
  waitlisted('Danh sách chờ'),
  confirmed('Đã xác nhận'),
  checkedIn('Đã điểm danh'),
  cancelled('Đã hủy đăng ký');

  const Participation(this.label);
  final String label;

  static Participation? of(RegistrationStatus? status, {DateTime? checkedInAt}) => switch (status) {
    null => null,
    _ when checkedInAt != null => Participation.checkedIn,
    RegistrationStatus.pendingPayment => Participation.pendingPayment,
    RegistrationStatus.waitlisted => Participation.waitlisted,
    RegistrationStatus.confirmed => Participation.confirmed,
    RegistrationStatus.cancelled => Participation.cancelled,
  };
}

enum EventFormat {
  offline('Trực tiếp'),
  online('Trực tuyến');

  const EventFormat(this.label);
  final String label;

  static EventFormat fromJson(Map<String, dynamic> row) {
    if (row['eventFormat'] == 'ONLINE') return online;
    if (row['eventFormat'] == 'OFFLINE') return offline;
    // Older servers send only the venue or the link visibility flag.
    return row['onlineUrlHidden'] == true ||
            _optional(row, 'onlineUrl') != null ||
            _optional(row, 'venueName')?.trim().toLowerCase() == 'trực tuyến'
        ? online
        : offline;
  }
}

final class EventSummary {
  const EventSummary({
    required this.eventId,
    required this.title,
    required this.status,
    required this.visibility,
    required this.startsAt,
    required this.paymentRequired,
    this.feeAmount,
    this.endsAt,
    this.eventFormat = EventFormat.offline,
    this.venueName,
    this.addressText,
    this.registrationStatus,
    this.capacity,
    this.registeredCount,
    this.pendingPaymentCount,
    this.registrationOpensAt,
    this.registrationClosesAt,
    this.checkedInAt,
  });

  factory EventSummary.fromJson(Map<String, dynamic> row) => EventSummary(
    eventId: _string(row, 'eventId'),
    title: _string(row, 'title'),
    status: _string(row, 'status'),
    visibility: _string(row, 'visibility'),
    startsAt: _requiredDate(row, 'startsAt'),
    paymentRequired: row['paymentRequired'] == true,
    feeAmount: (row['feeAmount'] as num?)?.toDouble(),
    endsAt: _date(row, 'endsAt'),
    eventFormat: EventFormat.fromJson(row),
    venueName: _optional(row, 'venueName'),
    addressText: _optional(row, 'addressText'),
    registrationStatus: RegistrationStatus.tryParse(row['registrationStatus']),
    capacity: (row['capacity'] as num?)?.toInt(),
    registeredCount: (row['registeredCount'] as num?)?.toInt(),
    pendingPaymentCount: (row['pendingPaymentCount'] as num?)?.toInt(),
    registrationOpensAt: _date(row, 'registrationOpensAt'),
    registrationClosesAt: _date(row, 'registrationClosesAt'),
    checkedInAt: _date(row, 'checkedInAt'),
  );

  final String eventId;
  final String title;
  final String status;
  final String visibility;
  final DateTime startsAt;
  final bool paymentRequired;
  final double? feeAmount;
  final DateTime? endsAt;
  final EventFormat eventFormat;
  final String? venueName;
  final String? addressText;

  /// The caller's latest registration (cancelled ones included); null when it never registered.
  final RegistrationStatus? registrationStatus;
  final int? capacity;
  final int? registeredCount;

  /// Seats held while a payment is pending: they are taken too.
  final int? pendingPaymentCount;
  final DateTime? registrationOpensAt;
  final DateTime? registrationClosesAt;
  final DateTime? checkedInAt;

  String? get place => eventFormat == EventFormat.online ? null : venueName ?? addressText;

  EventPhase phaseAt(DateTime now) => EventPhase.of(
    status: status,
    startsAt: startsAt,
    endsAt: endsAt,
    now: now,
    opensAt: registrationOpensAt,
    closesAt: registrationClosesAt,
    capacity: capacity,
    taken: registeredCount == null || pendingPaymentCount == null
        ? null
        : registeredCount! + pendingPaymentCount!,
  );

  Participation? get participation =>
      Participation.of(registrationStatus, checkedInAt: checkedInAt);
}

final class EventScheduleItem {
  const EventScheduleItem(this.title, this.startsAt, this.endsAt, this.description);
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? description;
}

final class EventDetail {
  const EventDetail({
    required this.eventId,
    required this.title,
    required this.status,
    required this.visibility,
    required this.startsAt,
    required this.endsAt,
    required this.paymentRequired,
    this.feeAmount,
    this.description,
    this.eventFormat = EventFormat.offline,
    this.venueName,
    this.addressText,
    this.onlineUrl,
    this.capacity,
    this.registrationOpensAt,
    this.registrationClosesAt,
    this.registeredCount,
    this.pendingPaymentCount,
    this.waitlistedCount,
    this.schedule = const [],
    this.cancellationReason,
    this.onlineUrlHidden = false,
    this.readOnly = false,
  });

  factory EventDetail.fromJson(Object? value) {
    final row = _map(value);
    final schedule = (row['schedule'] is List ? row['schedule'] as List : const [])
        .map(_map)
        .map(
          (item) => EventScheduleItem(
            _string(item, 'title'),
            _requiredDate(item, 'startsAt'),
            _requiredDate(item, 'endsAt'),
            _optional(item, 'description'),
          ),
        )
        .toList();
    return EventDetail(
      eventId: _string(row, 'eventId'),
      title: _string(row, 'title'),
      status: _string(row, 'status'),
      visibility: _string(row, 'visibility'),
      startsAt: _requiredDate(row, 'startsAt'),
      endsAt: _requiredDate(row, 'endsAt'),
      paymentRequired: row['paymentRequired'] == true,
      feeAmount: (row['feeAmount'] as num?)?.toDouble(),
      description: _optional(row, 'description'),
      eventFormat: EventFormat.fromJson(row),
      venueName: _optional(row, 'venueName'),
      addressText: _optional(row, 'addressText'),
      onlineUrl: _optional(row, 'onlineUrl'),
      capacity: row['capacity'] is num ? (row['capacity'] as num).toInt() : null,
      registrationOpensAt: _date(row, 'registrationOpensAt'),
      registrationClosesAt: _date(row, 'registrationClosesAt'),
      registeredCount: (row['registeredCount'] as num?)?.toInt(),
      pendingPaymentCount: (row['pendingPaymentCount'] as num?)?.toInt(),
      waitlistedCount: (row['waitlistedCount'] as num?)?.toInt(),
      schedule: schedule,
      cancellationReason: _optional(row, 'cancellationReason'),
      onlineUrlHidden: row['onlineUrlHidden'] == true,
      readOnly: row['readOnly'] == true,
    );
  }

  final String eventId;
  final String title;
  final String status;
  final String visibility;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool paymentRequired;
  final double? feeAmount;
  final String? description;
  final EventFormat eventFormat;
  final String? venueName;
  final String? addressText;
  final String? onlineUrl;
  final int? capacity;
  final int? registeredCount, pendingPaymentCount, waitlistedCount;

  /// Why the association cancelled the event.
  final String? cancellationReason;

  /// The event is joined online but its link is shown only to a confirmed registration.
  final bool onlineUrlHidden;

  /// The association is suspended or closed: only the company's own registration remains to be read.
  final bool readOnly;

  bool meetingAvailableAt(DateTime now) =>
      eventFormat == EventFormat.online &&
      const {'PUBLISHED', 'OPEN', 'CLOSED'}.contains(status) &&
      now.isBefore(endsAt);

  Uri? meetingLinkAt(DateTime now, RegistrationStatus? registration) {
    if (registration != RegistrationStatus.confirmed ||
        !meetingAvailableAt(now) ||
        onlineUrlHidden) {
      return null;
    }
    final uri = Uri.tryParse(onlineUrl ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return null;
    }
    return uri;
  }

  EventPhase phaseAt(DateTime now) => EventPhase.of(
    status: status,
    startsAt: startsAt,
    endsAt: endsAt,
    now: now,
    opensAt: registrationOpensAt,
    closesAt: registrationClosesAt,
    capacity: capacity,
    taken: registeredCount == null || pendingPaymentCount == null
        ? null
        : registeredCount! + pendingPaymentCount!,
  );

  /// Pending payments reserve seats too; missing counts must not imply an empty event.
  int? get remainingSeats =>
      capacity == null || registeredCount == null || pendingPaymentCount == null
      ? null
      : (capacity! - registeredCount! - pendingPaymentCount!).clamp(0, capacity!);
  final DateTime? registrationOpensAt;
  final DateTime? registrationClosesAt;
  final List<EventScheduleItem> schedule;

  /// Mirrors Backend `EnsureRegistrationOpen`; the Backend still decides.
  bool registrationOpenAt(DateTime now) =>
      !readOnly &&
      status == 'OPEN' &&
      now.isBefore(startsAt) &&
      (registrationOpensAt == null || !now.isBefore(registrationOpensAt!)) &&
      (registrationClosesAt == null || now.isBefore(registrationClosesAt!));
}

enum RegistrationStatus {
  confirmed('CONFIRMED'),
  pendingPayment('PENDING_PAYMENT'),
  waitlisted('WAITLISTED'),
  cancelled('CANCELLED');

  const RegistrationStatus(this.code);
  final String code;

  static RegistrationStatus parse(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => throw const AppFailure(FailureCategory.unexpected),
  );

  /// Null for a missing or unknown value (list rows of events the company never registered to).
  static RegistrationStatus? tryParse(Object? code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}

/// The fee collected for a registration and the association's statement that it paid it back.
final class EventFeeRecord {
  const EventFeeRecord(this.invoiceNumber, this.paidAmount, this.refund);

  static EventFeeRecord? tryParse(Object? value) {
    if (value is! Map) return null;
    final row = _map(value);
    final refund = row['refund'];
    return EventFeeRecord(
      _string(row, 'invoiceNumber'),
      (row['paidAmount'] as num).toDouble(),
      refund is Map
          ? (refundedOn: '${refund['refundedOn']}', note: refund['note'] as String?)
          : null,
    );
  }

  final String invoiceNumber;
  final double paidAmount;
  final ({String refundedOn, String? note})? refund;
}

final class EventRegistration {
  const EventRegistration({
    required this.registrationId,
    required this.status,
    required this.registeredAt,
    required this.version,
    this.cancelledAt,
    this.billingInvoiceId,
    this.holdExpiresAt,
    this.payment,
  });

  factory EventRegistration.fromJson(Object? value) {
    final row = _map(value);
    return EventRegistration(
      registrationId: _string(row, 'registrationId'),
      status: RegistrationStatus.parse(_string(row, 'status')),
      registeredAt: _requiredDate(row, 'registeredAt'),
      cancelledAt: _date(row, 'cancelledAt'),
      version: _int(row, 'version'),
      billingInvoiceId: row['billingInvoiceId']?.toString(),
      holdExpiresAt: _date(row, 'holdExpiresAt'),
      payment: EventFeeRecord.tryParse(row['payment']),
    );
  }

  final String registrationId;
  final RegistrationStatus status;
  final DateTime registeredAt;
  final DateTime? cancelledAt;
  final int version;

  /// Billing invoice of a paid-event registration (set once Billing issues it).
  final String? billingInvoiceId;
  final DateTime? holdExpiresAt;

  /// Sent only while the association is suspended or closed.
  final EventFeeRecord? payment;

  bool get active => status != RegistrationStatus.cancelled;

  /// Mirrors Backend eligibility and the event start/end check-in window.
  bool checkInEligibleFor(EventDetail event, DateTime now) =>
      status == RegistrationStatus.confirmed &&
      const {'PUBLISHED', 'OPEN', 'CLOSED'}.contains(event.status) &&
      !now.isBefore(event.startsAt) &&
      !now.isAfter(event.endsAt);

  /// Mirrors Backend `EnsureCanCancelRegistration` plus the cancellable registration states.
  bool cancellableFor(EventDetail event, DateTime now) =>
      active &&
      !(event.paymentRequired && status == RegistrationStatus.confirmed) &&
      event.status != 'CANCELLING' &&
      event.status != 'COMPLETED' &&
      (event.status == 'CANCELLED' || now.isBefore(event.startsAt));
}

/// The caller's own attendance record (null until checked in).
final class AttendanceRecord {
  const AttendanceRecord(this.checkedInAt, this.method);

  factory AttendanceRecord.fromJson(Object? value) {
    final row = _map(value);
    return AttendanceRecord(_requiredDate(row, 'checkedInAt'), _string(row, 'method'));
  }

  final DateTime checkedInAt;
  final String method;
}

/// Venue QR shown by the organizer at the event: `cevq1.{tenant}.{event}.{window}.{signature}`
/// (ids without dashes). Only the Backend can verify it; the app checks it names this event.
final class VenueCode {
  const VenueCode._(this.value, this.tenantId, this.eventId);

  /// Null when [raw] is not a BizConnect venue code.
  static VenueCode? parse(String raw) {
    final value = raw.trim();
    if (value.length > 160 || !value.startsWith('cevq1.')) return null;
    final parts = value.substring(6).split('.');
    final id = RegExp(r'^[0-9a-fA-F]{32}$');
    if (parts.length != 4 || !id.hasMatch(parts[0]) || !id.hasMatch(parts[1])) return null;
    return VenueCode._(value, parts[0].toLowerCase(), parts[1].toLowerCase());
  }

  final String value;
  final String tenantId;
  final String eventId;

  bool names(String tenant, String event) =>
      tenantId == tenant.replaceAll('-', '').toLowerCase() &&
      eventId == event.replaceAll('-', '').toLowerCase();

  @override
  String toString() => 'VenueCode(<redacted>)';
}
