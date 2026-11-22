import '../../../../core/bloc/load_bloc.dart';
import '../../domain/networking_repository.dart';

import '../../domain/networking_models.dart';

class ProductCategoryBloc extends LoadBloc<List<ProductCategoryNode>> {
  ProductCategoryBloc(NetworkingRepository repository)
    : super(repository.productCategories, discardCache: repository.clearProductCategoryCache);
}
