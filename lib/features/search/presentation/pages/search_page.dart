import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/network/tmdb_client.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_segmented_tab_bar.dart';
import '../../data/explore_sources.dart';
import '../cubit/explore_feed_cubit.dart';
import '../cubit/explore_feed_state.dart';
import '../cubit/search_cubit.dart';
import '../cubit/search_state.dart';
import '../widgets/explore_poster_grid.dart';
import '../widgets/explore_section_row.dart';
import '../widgets/search_empty_state.dart';
import '../widgets/surprise_me_card.dart';
import '../widgets/surprise_me_sheet.dart';
import '../widgets/watchlisted_ids_builder.dart';
import '../../data/explore_genres.dart';
import '../widgets/explore_genre_pills_row.dart';
import '../widgets/explore_language_filter_button.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import '../../../movies/presentation/cubit/movie_watchlist_cubit.dart';
import '../../../movies/presentation/cubit/movie_watchlist_state.dart';
import '../../../profile/presentation/cubit/settings_cubit.dart';
import '../../../profile/presentation/widgets/preferred_genres_bottom_sheet.dart';
import 'explore_see_all_page.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/theme/app_radius.dart';

class SearchPage extends StatefulWidget {
  final ValueNotifier<int>? subTabNotifier;
  final ValueNotifier<int>? mainTabNotifier;
  const SearchPage({super.key, this.subTabNotifier, this.mainTabNotifier});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage>
    with SingleTickerProviderStateMixin {
  /// A row with fewer than this left after watchlist filtering fetches one
  /// more page: enough to fill its 5 slots and still know whether See All has
  /// anything more to show.
  static const int _minRowItems = 6;

  final TextEditingController _showsSearchController = TextEditingController();
  final TextEditingController _moviesSearchController = TextEditingController();
  final ScrollController _showsFeedScrollController = ScrollController();
  final ScrollController _moviesFeedScrollController = ScrollController();
  // Every search starts at the top, so these don't save their position.
  final ScrollController _showsSearchScrollController = ScrollController(
    keepScrollOffset: false,
  );
  final ScrollController _moviesSearchScrollController = ScrollController(
    keepScrollOffset: false,
  );
  late TabController _tabController;

  /// One search per tab, so a query in one never disturbs the other.
  late final SearchCubit _showsSearch;
  late final SearchCubit _moviesSearch;

  int _previousTabIndex = 0;
  bool _isGenreNudgeDismissed = true;

  static const Map<String, String> _languageNames = exploreLanguageNames;

  static ExploreMediaType _typeOf(bool isTv) =>
      isTv ? ExploreMediaType.tv : ExploreMediaType.movie;

  TextEditingController _searchControllerFor(bool isTv) =>
      isTv ? _showsSearchController : _moviesSearchController;

  SearchCubit _searchCubitFor(bool isTv) => isTv ? _showsSearch : _moviesSearch;

  bool _isSearching(bool isTv) =>
      _searchControllerFor(isTv).text.trim().length >=
          SearchCubit.minQueryLength ||
      _searchCubitFor(isTv).state is! SearchInitial;

  String _queryFor(bool isTv) => _searchControllerFor(isTv).text.trim();

  void _handleSubTabChange() {
    if (widget.subTabNotifier != null &&
        _tabController.index != widget.subTabNotifier!.value) {
      _tabController.animateTo(widget.subTabNotifier!.value);
    }
  }

  GenreOption? _topPersonalizedGenre() {
    final tvState = context.read<TvShowWatchlistCubit>().state;
    final movieState = context.read<MovieWatchlistCubit>().state;
    final tvShows = tvState is TvShowWatchlistSuccess ? tvState.shows : null;
    final movies = movieState is MovieWatchlistSuccess
        ? movieState.movies
        : null;
    return resolveTopWatchlistGenre(tvShows: tvShows, movies: movies);
  }

  List<GenreOption> _preferredGenres() {
    final labels = context.read<SettingsCubit>().state.preferredGenres;
    return resolvePreferredGenres(labels);
  }

  void _handleMainTabChange() {
    if (widget.mainTabNotifier == null) return;
    if (widget.mainTabNotifier!.value == 2) {
      // Coming back to Explore: reload the visible feed if it has gone stale.
      context.read<ExploreFeedCubit>().ensureLoaded(
        _typeOf(_tabController.index == 0),
        personalizedGenre: _topPersonalizedGenre(),
        preferredGenres: _preferredGenres(),
      );
    } else {
      // Dismiss keyboard when navigating away to other tabs without losing search/filter state.
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  void initState() {
    super.initState();
    final tmdbClient = context.read<TmdbClient>();
    _showsSearch = SearchCubit(tmdbClient: tmdbClient, isTv: true);
    _moviesSearch = SearchCubit(tmdbClient: tmdbClient, isTv: false);
    if (widget.mainTabNotifier != null) {
      widget.mainTabNotifier!.addListener(_handleMainTabChange);
    }
    _tabController = TabController(length: 2, vsync: this);
    if (widget.subTabNotifier != null) {
      _tabController.index = widget.subTabNotifier!.value;
      widget.subTabNotifier!.addListener(_handleSubTabChange);
    }
    _previousTabIndex = _tabController.index;

    _tabController.addListener(() {
      if (_tabController.index != _previousTabIndex) {
        _previousTabIndex = _tabController.index;

        // 1. Unfocus keyboard when switching subtabs
        FocusManager.instance.primaryFocus?.unfocus();

        // 2. Load (or refresh, if stale) the feed for the tab now showing
        context.read<ExploreFeedCubit>().ensureLoaded(
          _typeOf(_tabController.index == 0),
          personalizedGenre: _topPersonalizedGenre(),
          preferredGenres: _preferredGenres(),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ExploreFeedCubit>().ensureLoaded(
        _typeOf(_tabController.index == 0),
        personalizedGenre: _topPersonalizedGenre(),
        preferredGenres: _preferredGenres(),
      );
    });

    _showsSearchScrollController.addListener(() => _onSearchScroll(true));
    _moviesSearchScrollController.addListener(() => _onSearchScroll(false));
    unawaited(_loadGenreNudgeDismissed());
  }

  Future<void> _loadGenreNudgeDismissed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissed =
          prefs.getBool(AppStorageKeys.exploreGenreNudgeDismissed) ?? false;
      if (mounted && !dismissed) {
        setState(() => _isGenreNudgeDismissed = false);
      }
    } catch (_) {}
  }

  Future<void> _dismissGenreNudge() async {
    unawaited(AppHaptics.lightImpact());
    setState(() => _isGenreNudgeDismissed = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppStorageKeys.exploreGenreNudgeDismissed, true);
    } catch (_) {}
  }

  void _onSearchScroll(bool isTv) {
    final controller = isTv
        ? _showsSearchScrollController
        : _moviesSearchScrollController;
    if (!controller.hasClients) return;

    final currentState = _searchCubitFor(isTv).state;
    if (currentState is! SearchResultsSuccess ||
        currentState.isLoadingMore ||
        currentState.hasReachedMax) {
      return;
    }

    if (controller.position.pixels >=
        controller.position.maxScrollExtent - 400) {
      _searchCubitFor(isTv).loadMore();
    }
  }

  @override
  void dispose() {
    widget.subTabNotifier?.removeListener(_handleSubTabChange);
    widget.mainTabNotifier?.removeListener(_handleMainTabChange);
    _showsSearchController.dispose();
    _moviesSearchController.dispose();
    _showsFeedScrollController.dispose();
    _moviesFeedScrollController.dispose();
    _showsSearchScrollController.dispose();
    _moviesSearchScrollController.dispose();
    _tabController.dispose();
    _showsSearch.close();
    _moviesSearch.close();
    super.dispose();
  }

  void _syncPersonalizedGenreOnWatchlistChange() {
    final newGenre = _topPersonalizedGenre();
    final feedCubit = context.read<ExploreFeedCubit>();
    final activeType = _typeOf(_tabController.index == 0);
    final currentGenre = feedCubit.state.feedFor(activeType).personalizedGenre;

    if (currentGenre != newGenre) {
      feedCubit.ensureLoaded(
        activeType,
        personalizedGenre: newGenre,
        preferredGenres: _preferredGenres(),
      );
    }
  }

  void _syncPreferredGenresChange() {
    final newPreferred = _preferredGenres();
    final feedCubit = context.read<ExploreFeedCubit>();
    final activeType = _typeOf(_tabController.index == 0);
    final currentPreferred = feedCubit.state
        .feedFor(activeType)
        .preferredGenres;

    if (currentPreferred != newPreferred) {
      feedCubit.ensureLoaded(
        activeType,
        personalizedGenre: _topPersonalizedGenre(),
        preferredGenres: newPreferred,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TvShowWatchlistCubit, TvShowWatchlistState>(
          listener: (context, _) => _syncPersonalizedGenreOnWatchlistChange(),
        ),
        BlocListener<MovieWatchlistCubit, MovieWatchlistState>(
          listener: (context, _) => _syncPersonalizedGenreOnWatchlistChange(),
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (prev, current) =>
              prev.preferredGenres != current.preferredGenres,
          listener: (context, _) => _syncPreferredGenresChange(),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          titleSpacing: AppSpacing.md,
          title: Text(
            'Explore',
            style: AppTextStyles.xl.copyWith(
              color: context.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          bottom: AppSegmentedTabBar(
            controller: _tabController,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            tabs: const [
              Tab(text: 'SHOWS'),
              Tab(text: 'MOVIES'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _KeepAliveTab(
              key: const PageStorageKey('explore_shows_tab'),
              child: _buildTab(isTv: true),
            ),
            _KeepAliveTab(
              key: const PageStorageKey('explore_movies_tab'),
              child: _buildTab(isTv: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab({required bool isTv}) {
    final type = _typeOf(isTv);

    return Column(
      children: [
        _buildSearchBar(_searchControllerFor(isTv), isTv: isTv),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchControllerFor(isTv),
          builder: (context, value, child) =>
              BlocSelector<SearchCubit, SearchState, bool>(
                bloc: _searchCubitFor(isTv),
                selector: (state) => state is! SearchInitial,
                builder: (context, hasActiveSearch) {
                  final isSearching =
                      value.text.trim().length >= SearchCubit.minQueryLength ||
                      hasActiveSearch;
                  if (isSearching) return const SizedBox.shrink();
                  return BlocSelector<
                    ExploreFeedCubit,
                    ExploreFeedState,
                    GenreOption
                  >(
                    selector: (state) =>
                        state.feedFor(type).genre ?? kExploreGenres.first,
                    builder: (context, selectedGenre) => ExploreGenrePillsRow(
                      genres: kExploreGenres,
                      selectedGenre: selectedGenre,
                      onGenreSelected: (genre) {
                        final current = context
                            .read<ExploreFeedCubit>()
                            .state
                            .feedFor(type)
                            .genre;
                        final newGenre = (current == genre && !genre.isAll)
                            ? null
                            : (genre.isAll ? null : genre);
                        final feedScroll = isTv
                            ? _showsFeedScrollController
                            : _moviesFeedScrollController;
                        if (feedScroll.hasClients) feedScroll.jumpTo(0);
                        context.read<ExploreFeedCubit>().setGenre(
                          type,
                          newGenre,
                        );
                      },
                    ),
                  );
                },
              ),
        ),
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchControllerFor(isTv),
            builder: (context, value, child) =>
                BlocBuilder<SearchCubit, SearchState>(
                  bloc: _searchCubitFor(isTv),
                  builder: (context, searchState) {
                    final isSearching =
                        value.text.trim().length >=
                            SearchCubit.minQueryLength ||
                        searchState is! SearchInitial;
                    // Separate storage keys: with one shared key, the results opened
                    // at the feed's scroll position, and the feed at the results'.
                    if (isSearching) {
                      return RefreshIndicator.adaptive(
                        key: PageStorageKey('explore_${type.tmdbType}_results'),
                        color: context.primary,
                        backgroundColor: Theme.of(context).cardColor,
                        onRefresh: () async {
                          await _searchCubitFor(
                            isTv,
                          ).executeSearch(_queryFor(isTv));
                        },
                        child: _buildSearchResults(searchState, isTv: isTv),
                      );
                    }

                    return RefreshIndicator.adaptive(
                      key: PageStorageKey('explore_${type.tmdbType}_feed'),
                      color: context.primary,
                      backgroundColor: Theme.of(context).cardColor,
                      onRefresh: () async {
                        await context.read<ExploreFeedCubit>().refresh(type);
                      },
                      child: _buildFeed(isTv: isTv),
                    );
                  },
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(
    TextEditingController controller, {
    required bool isTv,
  }) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
      ),
      child: SizedBox(
        height: 44.0,
        child: TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onChanged: _searchCubitFor(isTv).onSearchTextChanged,
          onSubmitted: _searchCubitFor(isTv).submitSearch,
          style: AppTextStyles.smMedium.copyWith(
            color: context.textPrimary,
          ),
          cursorColor: context.primary,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            isDense: true,
            hintText: isTv ? 'Search shows...' : 'Search movies...',
            hintStyle: AppTextStyles.sm.copyWith(
              color: context.textTertiary,
            ),
            filled: true,
            fillColor: context.palette.surfaceElevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10.0,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 12.0, right: 8.0),
              child: Icon(
                Icons.search_rounded,
                size: 20,
                color: context.textTertiary,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
            suffixIconConstraints: const BoxConstraints(minHeight: 44),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, child) {
                    if (value.text.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return IconButton(
                      tooltip: 'Clear search',
                      icon: Icon(
                        Icons.cancel_rounded,
                        size: 18,
                        color: context.textTertiary,
                      ),
                      splashRadius: 18,
                      onPressed: () {
                        AppHaptics.lightImpact();
                        controller.clear();
                        _searchCubitFor(isTv).clear();
                      },
                    );
                  },
                ),
                Container(
                  width: 1,
                  height: 20,
                  margin: const EdgeInsets.only(right: AppSpacing.xxs),
                  color: context.textTertiary.withValues(alpha: 0.4),
                ),
                BlocSelector<ExploreFeedCubit, ExploreFeedState, String?>(
                  selector: (state) =>
                      state.feedFor(_typeOf(isTv)).language,
                  builder: (context, language) =>
                      ExploreLanguageFilterButton(
                        selectedLanguage: language,
                        onLanguageChanged: (lang) =>
                            _applyLanguage(isTv, lang),
                        sheetSubtitle: isTv
                            ? 'Discover TV shows in your preferred language'
                            : 'Discover movies in your preferred language',
                      ),
                ),
                AppSpacing.gapW4,
              ],
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: context.palette.border,
                width: 1.0,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: context.palette.border,
                width: 1.0,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              borderSide: BorderSide(
                color: context.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _applyLanguage(bool isTv, String? language) {
    final feedScroll = isTv
        ? _showsFeedScrollController
        : _moviesFeedScrollController;
    if (feedScroll.hasClients) feedScroll.jumpTo(0);

    _searchCubitFor(isTv).setLanguage(language);
    context.read<ExploreFeedCubit>().setLanguage(_typeOf(isTv), language);

    if (_isSearching(isTv)) {
      _searchCubitFor(isTv).executeSearch(_queryFor(isTv));
    }
  }

  // ---------------------------------------------------------------------------
  // Feed
  // ---------------------------------------------------------------------------

  Widget _buildFeed({required bool isTv}) {
    final type = _typeOf(isTv);

    return BlocBuilder<ExploreFeedCubit, ExploreFeedState>(
      buildWhen: (previous, current) =>
          previous.feedFor(type) != current.feedFor(type),
      builder: (context, feedState) => WatchlistedIdsBuilder(
        type: type,
        builder: (context, watchlisted) =>
            _buildFeedList(type, feedState.feedFor(type), watchlisted),
      ),
    );
  }

  Widget _buildFeedList(
    ExploreMediaType type,
    ExploreFeed feed,
    Set<int> watchlisted,
  ) {
    final defaultType = type.tmdbType;
    final trendingRow = feed.rowFor(ExploreSection.trending);

    // Top 5 is the head of the trending list, deliberately left unfiltered so
    // it always reads as the actual top five.
    final topWeek = trendingRow.items.take(5).toList(growable: false);
    final topWeekIds = <int>{
      for (final item in topWeek) ?exploreIdOf(item['id']),
    };

    Set<int> excludedFor(ExploreSection section) =>
        section == ExploreSection.trending
        ? {...watchlisted, ...topWeekIds}
        : watchlisted;

    final rows = <Widget>[];
    var anyLoading = trendingRow.isLoading;

    if (trendingRow.isLoading || topWeek.isNotEmpty) {
      final String topWeekTitle = ExploreSection.topWeek.titleFor(
        type,
        genre: feed.genre,
        language: feed.language,
      );

      rows.add(
        ExploreTopWeekRow(
          key: const ValueKey(ExploreSection.topWeek),
          title: topWeekTitle,
          items: topWeek,
          defaultType: defaultType,
          isLoading: trendingRow.isLoading,
        ),
      );
      rows.add(
        SurpriseMeCard(
          key: const ValueKey('surprise_me'),
          onTap: () => SurpriseMeSheet.show(
            context,
            language: feed.language,
            startOnMovies: type == ExploreMediaType.movie,
          ),
        ),
      );
    }

    final hasPreferredGenres =
        context.watch<SettingsCubit>().state.preferredGenres.isNotEmpty;
    if (!hasPreferredGenres &&
        !_isGenreNudgeDismissed &&
        (feed.genre?.isAll ?? true)) {
      rows.add(
        _ExploreGenreNudgeBanner(
          onPickGenres: () => PreferredGenresBottomSheet.show(context),
          onDismiss: _dismissGenreNudge,
        ),
      );
    }

    for (final section in const [
      ExploreSection.forYou,
      ExploreSection.trending,
      ExploreSection.comingSoon,
      ExploreSection.newlyAdded,
    ]) {
      final row = feed.rowFor(section);
      anyLoading |= row.isLoading;
      final isBackdropRow = section == ExploreSection.comingSoon;
      final String sectionTitle = section.titleFor(
        type,
        genre: feed.genre,
        language: feed.language,
        personalizedGenre: feed.personalizedGenre,
        preferredGenres: feed.preferredGenres,
      );

      if (row.isLoading) {
        rows.add(
          isBackdropRow
              ? ExploreBackdropSectionRow(
                  key: ValueKey(section),
                  storageId: section.name,
                  title: sectionTitle,
                  items: const [],
                  defaultType: defaultType,
                  isLoading: true,
                )
              : ExploreSectionRow(
                  key: ValueKey(section),
                  storageId: section.name,
                  title: sectionTitle,
                  items: const [],
                  defaultType: defaultType,
                  isLoading: true,
                ),
        );
        continue;
      }

      final excluded = excludedFor(section);
      final items = [
        for (final item in row.items)
          if (exploreIdOf(item['id']) case final id?
              when !excluded.contains(id))
            item,
      ];

      if (section == ExploreSection.comingSoon) {
        // Exclude titles whose release date is in the past (e.g. from cache or API anomalies)
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        items.removeWhere((item) {
          final dateStr =
              (item['release_date'] ?? item['first_air_date'] as String?);
          if (dateStr == null || dateStr.isEmpty) return false;
          final dt = DateTime.tryParse(dateStr);
          return dt != null && dt.isBefore(today);
        });

        // Chronological upcoming release order (releasing soonest first)
        items.sort((a, b) {
          final aDate =
              (a['release_date'] ?? a['first_air_date'] as String?) ?? '';
          final bDate =
              (b['release_date'] ?? b['first_air_date'] as String?) ?? '';
          if (aDate.isEmpty && bDate.isEmpty) return 0;
          if (aDate.isEmpty) return 1;
          if (bDate.isEmpty) return -1;
          return aDate.compareTo(bDate);
        });
      } else if (section == ExploreSection.newlyAdded) {
        // Latest to oldest (newest release date descending)
        items.sort((a, b) {
          final aDate =
              (a['release_date'] ?? a['first_air_date'] as String?) ?? '';
          final bDate =
              (b['release_date'] ?? b['first_air_date'] as String?) ?? '';
          if (aDate.isEmpty && bDate.isEmpty) return 0;
          if (aDate.isEmpty) return 1;
          if (bDate.isEmpty) return -1;
          return bDate.compareTo(aDate);
        });
      }

      if (row.items.isNotEmpty && items.length < _minRowItems) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<ExploreFeedCubit>().fillRow(type, section);
        });
      }
      if (items.isEmpty) continue;

      void onSeeAll() => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ExploreSeeAllPage(
            type: type,
            section: section,
            language: feed.language,
            genre: feed.genre,
            personalizedGenre: feed.personalizedGenre,
            preferredGenres: feed.preferredGenres,
            excludedIds: section == ExploreSection.trending
                ? topWeekIds
                : const {},
          ),
        ),
      );

      rows.add(
        isBackdropRow
            ? ExploreBackdropSectionRow(
                key: ValueKey(section),
                storageId: section.name,
                title: sectionTitle,
                items: items,
                isLoadingMore: row.isLoadingMore,
                defaultType: defaultType,
                onSeeAll: onSeeAll,
              )
            : ExploreSectionRow(
                key: ValueKey(section),
                storageId: section.name,
                title: sectionTitle,
                items: items,
                isLoadingMore: row.isLoadingMore,
                defaultType: defaultType,
                onSeeAll: onSeeAll,
              ),
      );
    }

    final feedScroll = type == ExploreMediaType.tv
        ? _showsFeedScrollController
        : _moviesFeedScrollController;

    if (rows.isEmpty && !anyLoading) {
      return _buildFeedEmpty(type, feedScroll, genre: feed.genre);
    }

    return ListView(
      controller: feedScroll,
      physics: const AlwaysScrollableScrollPhysics(),
      // The feed is only a handful of rows. Keeping them all built stops a
      // row from being torn down when it scrolls out of view and rebuilt
      // (horizontal list, posters, Top 5 numbers) mid-fling as it returns.
      scrollCacheExtent: const ScrollCacheExtent.pixels(2000),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.bottomTabPadding),
      children: rows,
    );
  }

  /// Every row came back empty — offline, or nothing in this language / genre.
  Widget _buildFeedEmpty(
    ExploreMediaType type,
    ScrollController controller, {
    GenreOption? genre,
  }) {
    final bool isSpecificGenre = genre != null && !genre.isAll;

    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.bottomTabPadding,
              ),
              child: isSpecificGenre
                  ? AppEmptyState(
                      icon: Icons.category_outlined,
                      title: 'Nothing in ${genre.displayName} right now',
                      body:
                          'Try another genre or check your connection.',
                      primaryLabel: 'Try again',
                      onPrimary: () =>
                          context.read<ExploreFeedCubit>().retry(type),
                      compact: true,
                    )
                  : AppEmptyState(
                      icon: Icons.tv_off_rounded,
                      title: 'Couldn\'t load the feed',
                      body: 'Check your connection and give it another shot.',
                      primaryLabel: 'Try again',
                      onPrimary: () =>
                          context.read<ExploreFeedCubit>().retry(type),
                      compact: true,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Search results
  // ---------------------------------------------------------------------------

  /// Repeats a search on the other tab.
  void _searchOtherType(String query, {required bool isTv}) {
    AppHaptics.lightImpact();
    _searchControllerFor(!isTv).text = query;
    _searchCubitFor(!isTv).executeSearch(query);
    _tabController.animateTo(isTv ? 1 : 0);
  }

  Widget _buildSearchResults(SearchState state, {required bool isTv}) {
    final defaultType = isTv ? 'tv' : 'movie';

    if (state is SearchError) {
      return AppErrorView(
        failure: state.failure,
        onRetry: () => _searchCubitFor(isTv).executeSearch(_queryFor(isTv)),
      );
    }

    // Loading, or still debouncing the first query.
    if (state is! SearchResultsSuccess) {
      return ExplorePosterGrid.skeleton(defaultType);
    }

    if (state.results.isEmpty) {
      final language = context
          .read<ExploreFeedCubit>()
          .state
          .feedFor(_typeOf(isTv))
          .language;
      return SearchEmptyState(
        query: state.query,
        isTv: isTv,
        languageName: language == null
            ? null
            : _languageNames[language] ?? language,
        onSearchOtherType: () => _searchOtherType(state.query, isTv: isTv),
        onSearchAllLanguages: () => _applyLanguage(isTv, null),
      );
    }

    return ExplorePosterGrid(
      items: state.results,
      defaultType: defaultType,
      controller: isTv
          ? _showsSearchScrollController
          : _moviesSearchScrollController,
      isLoadingMore: state.isLoadingMore,
      hasLoadMoreError: state.hasLoadMoreError,
      onRetry: _searchCubitFor(isTv).loadMore,
      hasReachedMax: state.hasReachedMax,
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;
  const _KeepAliveTab({super.key, required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _ExploreGenreNudgeBanner extends StatelessWidget {
  final VoidCallback onPickGenres;
  final VoidCallback onDismiss;

  const _ExploreGenreNudgeBanner({
    required this.onPickGenres,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: context.palette.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: context.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Personalize your feed',
                    style: AppTextStyles.smBold.copyWith(
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pick 2–3 genres to unlock tailored rows.',
                    style: AppTextStyles.xs.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            TextButton(
              onPressed: onPickGenres,
              style: TextButton.styleFrom(
                backgroundColor: context.primary,
                foregroundColor: context.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              child: Text(
                'Pick genres',
                style: AppTextStyles.xsBold.copyWith(
                  color: context.onPrimary,
                ),
              ),
            ),
            AppCloseButton(tooltip: 'Dismiss', onPressed: onDismiss),
          ],
        ),
      ),
    );
  }
}
