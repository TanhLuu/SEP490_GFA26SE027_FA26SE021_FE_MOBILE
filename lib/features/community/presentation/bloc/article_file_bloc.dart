import 'dart:typed_data';
import '../../../../core/bloc/load_bloc.dart';

class ArticleFileBloc extends LoadBloc<Uint8List> {
  ArticleFileBloc(super.load) : super(initial: const LoadState(loading: false));
}
