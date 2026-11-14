export '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/bloc/load_bloc.dart';
import 'dart:typed_data';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

part 'chat_file_event.dart';

class ChatFileBloc extends Bloc<ChatFileEvent, LoadState<Uint8List>> {
  ChatFileBloc(this.repository, this.company, this.attachment) : super(const LoadState()) {
    on<ChatFileBytesRequested>(_onBytes);
    on<ChatFileLoadRequested>(_onLoad);
    on<ChatFileForgetRequested>(_onForget);
  }
  final NetworkingRepository repository;
  final String company, attachment;
  Future<Uint8List>? _pending;
  Future<void> _onBytes(ChatFileBytesRequested event, Emitter<LoadState<Uint8List>> emit) =>
      event.settle(() => _pending ??= _read(emit));
  Future<Uint8List> _read(Emitter<LoadState<Uint8List>> emit) async {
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

  Future<void> _onLoad(ChatFileLoadRequested event, Emitter<LoadState<Uint8List>> emit) async {
    try {
      await _onBytes(ChatFileBytesRequested(), emit);
    } catch (_) {
      /* failure is represented in state */
    }
  }

  void _onForget(ChatFileForgetRequested event, Emitter<LoadState<Uint8List>> emit) {
    _pending = null;
    if (!isClosed) emit(const LoadState(loading: false));
  }
}
