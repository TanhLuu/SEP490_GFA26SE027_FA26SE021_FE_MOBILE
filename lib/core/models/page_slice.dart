/// Read-only paging contract shared by feature-specific page models.
abstract interface class PageSlice<T> {
  List<T> get items;
  int get page;
  int get totalCount;
}
