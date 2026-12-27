part of 'networking_home_page.dart';

class _NetworkingHomeBody extends StatefulWidget {
  const _NetworkingHomeBody({required this.tenantId, this.blocked});
  final String tenantId;

  /// Said once in place of the lists, which would all be refused for this reason.
  final AppFailure? blocked;

  @override
  State<_NetworkingHomeBody> createState() => _NetworkingHomeBodyState();
}

class _NetworkingHomeBodyState extends State<_NetworkingHomeBody> {
  /// '' shows the suggestions; 'BUY' or 'SELL' the newest posts of that kind.
  String _choice = '';

  /// The newest posts of [_choice]; next to '' they fill the page while there is no suggestion.
  late LoadBloc<CommunityPage<BusinessNeed>> _posts = _open();

  LoadBloc<CommunityPage<BusinessNeed>> _open() {
    final repository = context.read<NetworkingRepository>(), needType = _choice;
    return LoadBloc(
      () => repository.needs(widget.tenantId, 1, '', needType: needType.isEmpty ? null : needType),
    )..add(LoadRequested());
  }

  void _choose(String choice) {
    _posts.close();
    setState(() {
      _choice = choice;
      _posts = _open();
    });
  }

  @override
  void dispose() {
    _posts.close();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
    context.read<LoadBloc<CommunityPage<NeedRecommendationsSummary>>>().ask(LoadRequested()),
    _posts.ask(LoadRequested()),
    context.read<MarketCountsBloc>().ask(LoadRequested()),
  ]);

  Future<void> _go(String path) async {
    await context.push(path);
    if (mounted) unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
      children: [
        if (widget.blocked case final blocked?) ...[
          FailureNotice(failure: blocked, message: networkingMessage(blocked)),
          const SizedBox(height: 14),
          NetworkingToolGrid(open: _go),
        ] else ...[
          DiscoveryMarketSearch(onTap: () => _go('$networkingNeedsPath?search=1')),
          const SizedBox(height: 14),
          NetworkingToolGrid(open: _go),
          const SizedBox(height: 14),
          SegmentedChoice<String>(
            options: const [('', 'Gợi ý cho bạn'), ('BUY', 'Cần mua'), ('SELL', 'Đang bán')],
            selected: _choice,
            onChanged: _choose,
          ),
          const SizedBox(height: 6),
          if (_choice.isEmpty)
            _HomeSuggestions(tenantId: widget.tenantId, posts: _posts, open: _go)
          else
            _HomePosts(tenantId: widget.tenantId, posts: _posts, needType: _choice, open: _go),
        ],
      ],
    ),
  );
}
