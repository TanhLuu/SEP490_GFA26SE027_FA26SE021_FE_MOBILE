import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/support_repository.dart';

final class SupportImageState {
  const SupportImageState({this.bytes, this.error});
  final Uint8List? bytes;
  final Object? error;
}

class SupportImageCubit extends Cubit<SupportImageState> {
  SupportImageCubit(SupportRepository repository, String company, String request, String attachment)
    : _read = (() => repository.imageBytes(company, request, attachment)),
      super(const SupportImageState());
  final Future<Uint8List> Function() _read;

  Future<void> load() async {
    emit(const SupportImageState());
    try {
      final bytes = await _read();
      if (!isClosed) emit(SupportImageState(bytes: bytes));
    } catch (error) {
      if (!isClosed) emit(SupportImageState(error: error));
    }
  }
}
