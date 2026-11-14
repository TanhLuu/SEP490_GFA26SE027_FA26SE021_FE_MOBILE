import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/trade_details.dart';

class MeasurementUnitsCubit extends LoadCubit<List<MeasurementUnit>> {
  MeasurementUnitsCubit(NetworkingRepository repository)
    : super(() => repository.measurementUnits(1, pageSize: 100).then((page) => page.items));
}
