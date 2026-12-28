import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_messages.dart';
import 'package:bizconnect_mobile/features/community/domain/community_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final opensAt = DateTime.utc(2026, 12, 20, 9);
  final closesAt = DateTime.utc(2026, 12, 20, 10);

  VotingSummary summary({String status = 'OPEN', String? phase}) => VotingSummary.fromJson({
    'votingSessionId': 'v',
    'title': 'Bầu ban chấp hành',
    'status': status,
    'opensAt': opensAt.toIso8601String(),
    'closesAt': closesAt.toIso8601String(),
    'phase': ?phase,
  });

  test('a started session whose voter list is not taken yet cannot take votes', () {
    expect(summary(phase: 'PREPARING').phaseAt(opensAt), VotingPhase.unavailable);
  });

  test('the server phase still stops votes at the closing time on the device', () {
    final voting = summary(phase: 'VOTING');
    expect(voting.phaseAt(opensAt.add(const Duration(minutes: 5))), VotingPhase.open);
    expect(voting.phaseAt(closesAt), VotingPhase.ended);
  });

  test('final server phases win over the stored status', () {
    expect(summary(phase: 'CLOSED').phaseAt(opensAt), VotingPhase.ended);
    expect(summary(phase: 'CANCELLED').phaseAt(opensAt), VotingPhase.cancelled);
  });

  test('without a server phase the local rule decides', () {
    expect(summary().phaseAt(opensAt.subtract(const Duration(minutes: 1))), VotingPhase.scheduled);
    expect(summary().phaseAt(opensAt), VotingPhase.open);
  });

  test('voting refusals explain their reason', () {
    String message(String code) => communityMessage(
      AppFailure(FailureCategory.forbidden, code: code, statusCode: 403),
      votingCopy,
    );
    expect(message('VOTING_DISABLED'), contains('chưa bật tính năng biểu quyết'));
    expect(
      message('VOTING_NOT_ELIGIBLE'),
      contains('không thuộc danh sách tham gia phiên biểu quyết'),
    );
    expect(message('VOTING_MEMBERSHIP_REQUIRED'), contains('hội viên còn hiệu lực'));
    expect(message('VOTING_ROLE_NOT_ALLOWED'), contains('chủ doanh nghiệp'));
    expect(
      communityMessage(const AppFailure(FailureCategory.forbidden, statusCode: 403), votingCopy),
      votingCopy.forbidden,
    );
  });
}
