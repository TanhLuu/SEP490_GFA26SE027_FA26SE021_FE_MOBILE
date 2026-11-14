part of 'company_posts_bloc.dart';

sealed class CompanyPostsEvent {
  const CompanyPostsEvent();
}

final class CompanyPostsLoadRequested extends CompanyPostsEvent {
  const CompanyPostsLoadRequested({this.page});
  final int? page;
}
