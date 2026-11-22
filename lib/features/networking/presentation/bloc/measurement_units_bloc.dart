import '../../../../core/bloc/load_bloc.dart';
import '../../domain/networking_repository.dart';

import '../../domain/trade_details.dart';

class MeasurementUnitsBloc extends LoadBloc<List<MeasurementUnit>> {
  MeasurementUnitsBloc(NetworkingRepository repository)
    : super(() => repository.measurementUnits(1, pageSize: 100).then((page) => page.items));
}
