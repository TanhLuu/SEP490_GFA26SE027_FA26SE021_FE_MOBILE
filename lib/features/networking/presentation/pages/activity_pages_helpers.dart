import '../../../../core/error/app_failure.dart';

import '../../../../core/widgets/record_widgets.dart';

import '../../domain/networking_messages.dart';

const activityIntroductionStatus = {
  'PROPOSED': ('Đề xuất', StatusTone.neutral),
  'SENT': ('Đã gửi', StatusTone.info),
  'ACCEPTED': ('Đã nhận lời', StatusTone.success),
  'DECLINED': ('Đã từ chối', StatusTone.neutral),
  'EXPIRED': ('Hết hạn', StatusTone.warning),
};

String activityDescribe(AppFailure failure) => networkingMessage(failure, networkingCopy);
