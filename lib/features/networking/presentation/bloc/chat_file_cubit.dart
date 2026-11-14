import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

class ChatFileCubit extends Cubit<LoadState<Uint8List>> {
  ChatFileCubit(this.repository, this.company, this.attachment) : super(const LoadState());
  final NetworkingRepository repository;
  final String company, attachment;
  Future<Uint8List>? _pending;
  Future<Uint8List> bytes() => _pending ??= _read();
  Future<Uint8List> _read() async {
    emit(LoadState(data: state.data));
    try {
      final data = await repository.attachment(company, attachment);
      if (!isClosed) emit(LoadState(data: data, loading: false));
      return data;
    } catch (error) {
      _pending = null;
      if (!isClosed) emit(LoadState(loading: false, failure: communityFailure(error)));
      rethrow;
    }
  }

  Future<void> load() async {
    try {
      await bytes();
    } catch (_) {
      /* failure is represented in state */
    }
  }

  void forget() {
    _pending = null;
    if (!isClosed) emit(const LoadState(loading: false));
  }
}
