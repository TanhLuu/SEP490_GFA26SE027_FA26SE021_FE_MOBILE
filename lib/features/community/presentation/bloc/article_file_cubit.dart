import 'dart:typed_data';
import 'load_cubit.dart';

class ArticleFileCubit extends LoadCubit<Uint8List> {
  ArticleFileCubit(super.load) {
    emit(const LoadState(loading: false));
  }
}
