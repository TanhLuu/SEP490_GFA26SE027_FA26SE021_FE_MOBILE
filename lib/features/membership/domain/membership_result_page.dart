class MembershipResultPage<T> {
  const MembershipResultPage(this.items, this.page, this.total);
  final List<T> items;
  final int page, total;
  bool get hasMore => page * 20 < total;
}
