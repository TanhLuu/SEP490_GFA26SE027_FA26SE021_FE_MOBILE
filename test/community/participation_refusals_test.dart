import 'package:bizconnect_mobile/core/error/app_failure.dart';
import 'package:bizconnect_mobile/features/community/domain/community_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('participation refusals explain the specific cause before falling back', () {
    String message(String code, CommunityCopy copy) =>
        communityMessage(AppFailure(FailureCategory.forbidden, code: code, statusCode: 403), copy);
    expect(message('SURVEY_MEMBERSHIP_REQUIRED', surveyCopy), contains('hội viên'));
    expect(message('SURVEY_NOT_IN_AUDIENCE', surveyCopy), contains('danh sách tham gia khảo sát'));
    expect(message('EVENT_MEMBERS_ONLY', eventCopy), contains('hội viên'));
    expect(message('EVENT_INVALID_VENUE_CODE', eventCopy), contains('quét lại mã điểm danh'));
    expect(message('UNKNOWN', eventCopy), eventCopy.forbidden);
  });
}
