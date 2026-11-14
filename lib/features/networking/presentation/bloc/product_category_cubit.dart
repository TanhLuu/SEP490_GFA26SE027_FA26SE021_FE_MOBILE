import 'dart:async';

import 'package:bizconnect_mobile/features/community/community_api.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

class ProductCategoryCubit extends LoadCubit<List<ProductCategoryNode>> {
  ProductCategoryCubit(this.repository) : super(repository.productCategories);
  final NetworkingRepository repository;
  Future<void> refresh() {
    repository.clearProductCategoryCache();
    return load();
  }
}
