import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_storage_keys.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../custom_lists/domain/models/custom_list_model.dart';
import '../../../custom_lists/presentation/cubit/custom_lists_cubit.dart';
import '../../../custom_lists/presentation/cubit/custom_lists_state.dart';
import '../../../custom_lists/presentation/pages/custom_list_details_page.dart';
import '../../../custom_lists/presentation/pages/create_list_page.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import '../../../explore/presentation/pages/movie_details_page.dart';
import '../../../movies/presentation/cubit/movie_watchlist_cubit.dart';
import '../../../movies/presentation/cubit/movie_watchlist_state.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import 'profile_overview_page.dart';
import '../widgets/library_status_chips.dart';
import '../widgets/library_sort_sheet.dart';
import '../widgets/library_poster_badges.dart';
import '../widgets/profile_quick_actions_sheet.dart';
import '../../../../core/theme/app_radius.dart';

class HorizontalItem {
  final int movieId;
  final String title;
  final String imageUrl;
  final double voteAverage;
  final String releaseDate;
  final bool isFavorite;
  final bool isWatched;
  final bool isMovie;
  final bool isStopped;
  final String? addedAt;
  final String? watchedAt;
  final int watchedCount;
  final int totalEpisodes;
  final String? category;

  HorizontalItem({
    required this.movieId,
    required this.title,
    required this.imageUrl,
    required this.voteAverage,
    required this.releaseDate,
    this.isFavorite = false,
    this.isWatched = false,
    this.isMovie = true,
    this.isStopped = false,
    this.addedAt,
    this.watchedAt,
    this.watchedCount = 0,
    this.totalEpisodes = 0,
    this.category,
  });
}

class ProfilePage extends StatefulWidget {
  final ValueListenable<int>? tabNotifier;
  final VoidCallback? onNavigateToShowsExplore;
  final VoidCallback? onNavigateToMoviesExplore;

  const ProfilePage({
    super.key,
    this.tabNotifier,
    this.onNavigateToShowsExplore,
    this.onNavigateToMoviesExplore,
  });

  @visibleForTesting
  static String normalizeShowCategory(Map<String, dynamic> s) =>
      _ProfilePageState._normalizeShowCategory(s);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  // Remembered between visits (see [_loadFilters]); a first visit opens on
  // what is being watched now.
  static const String _defaultShowProgress = 'Watching';
  static const String _defaultMovieProgress = 'Not watched';

  String _movieSortOption = LibrarySortSheet.defaultSort;
  String _movieProgressOption = _defaultMovieProgress;
  String _showSortOption = LibrarySortSheet.defaultSort;
  String _showProgressOption = _defaultShowProgress;

  bool _isFilteringMovies = false;
  bool _isFilteringShows = false;

  late TabController _tabController;
  int _previousTabIndex = 0;

  // Dates parsed for the sort comparators, kept per watchlist state: this
  // page stays mounted in the shell's IndexedStack and rebuilds often.
  MovieWatchlistState? _datesMovieState;
  TvShowWatchlistState? _datesShowState;
  final Map<String, DateTime?> _parsedDates = {};

  void _keepDatesForShows(TvShowWatchlistState shows) {
    if (identical(shows, _datesShowState)) {
      return;
    }
    _datesShowState = shows;
    _parsedDates.clear();
  }

  void _keepDatesForMovies(MovieWatchlistState movies) {
    if (identical(movies, _datesMovieState)) {
      return;
    }
    _datesMovieState = movies;
    _parsedDates.clear();
  }

  // Lets a new filter reset the grid's scroll position through NestedScrollView's
  // own coordinated inner controller (the grids must not own a controller,
  // or they scroll independently of the header).
  final GlobalKey<NestedScrollViewState> _nestedScrollKey =
      GlobalKey<NestedScrollViewState>();

  void _scrollGridToTop() {
    final inner = _nestedScrollKey.currentState?.innerController;
    if (inner == null || !inner.hasClients) return;
    if (inner.positions.any((p) => p.pixels > 0)) inner.jumpTo(0);
  }

  SharedPreferences? get _prefs {
    try {
      return context.read<SharedPreferences>();
    } catch (_) {
      return null;
    }
  }

  void _loadFilters() {
    final prefs = _prefs;
    if (prefs == null) return;
    String pick(String key, List<String> allowed, String fallback) {
      final saved = prefs.getString(key);
      return saved != null && allowed.contains(saved) ? saved : fallback;
    }

    const sorts = LibrarySortSheet.options;
    _showProgressOption = pick(
      AppStorageKeys.libraryShowProgress,
      libraryShowStatuses,
      _defaultShowProgress,
    );
    _showSortOption = pick(
      AppStorageKeys.libraryShowSort,
      sorts,
      LibrarySortSheet.defaultSort,
    );
    _movieProgressOption = pick(
      AppStorageKeys.libraryMovieProgress,
      libraryMovieStatuses,
      _defaultMovieProgress,
    );
    _movieSortOption = pick(
      AppStorageKeys.libraryMovieSort,
      sorts,
      LibrarySortSheet.defaultSort,
    );
  }

  Future<void> _saveFilters({required bool isShows}) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final progressKey = isShows
        ? AppStorageKeys.libraryShowProgress
        : AppStorageKeys.libraryMovieProgress;
    final sortKey = isShows
        ? AppStorageKeys.libraryShowSort
        : AppStorageKeys.libraryMovieSort;

    Future<bool> writeLatestPair() async {
      final progress = isShows ? _showProgressOption : _movieProgressOption;
      final sort = isShows ? _showSortOption : _movieSortOption;
      final results = await Future.wait([
        prefs.setString(progressKey, progress),
        prefs.setString(sortKey, sort),
      ]);
      return results.every((ok) => ok);
    }

    try {
      final ok = await writeLatestPair();
      if (!ok) {
        await writeLatestPair();
      }
    } catch (e) {
      debugPrint('Failed to save library filters: $e');
      try {
        await writeLatestPair();
      } catch (_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    _loadFilters();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _previousTabIndex) {
        setState(() {
          _previousTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _goToExplore() {
    if (widget.onNavigateToShowsExplore != null) {
      widget.onNavigateToShowsExplore!();
    } else if (widget.tabNotifier is ValueNotifier<int>) {
      (widget.tabNotifier as ValueNotifier<int>).value = 2;
    }
  }

  void _openProfile() {
    AppHaptics.lightImpact();
    Navigator.push(
      context,
      ProfileOverviewPage.route(context, onBrowseExplore: _goToExplore),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isListsTab = _tabController.index == 2;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        titleSpacing: AppSpacing.md,
        title: Text(
          'Library',
          style: AppTextStyles.xl.copyWith(
            color: context.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          if (!isListsTab)
            _HeaderButton(
              tooltip: 'Sort and filter',
              icon: Icons.tune_rounded,
              onPressed: () =>
                  _openLibraryFilter(isShows: _tabController.index == 0),
            ),
          ValueListenableBuilder<bool>(
            valueListenable: NotificationService().hasUnreadNotifier,
            builder: (context, hasUnread, _) => _HeaderButton(
              tooltip: hasUnread ? 'Profile, unread notifications' : 'Profile',
              icon: Icons.person_outline_rounded,
              showDot: hasUnread,
              onPressed: _openProfile,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: NestedScrollView(
        key: _nestedScrollKey,
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            // Absorbs the pinned tab bar's overlap; each tab's scroll view
            // injects it so its first row isn't hidden under the bar.
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverPersistentHeader(
                pinned: true,
                delegate: _PinnedHeaderDelegate(
                  height: _LibrarySwitch.height,
                  child: _LibrarySwitch(controller: _tabController),
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildShowsTab(),
            _buildMoviesTab(),
            _buildCustomListsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildShowsTab() {
    return BlocBuilder<TvShowWatchlistCubit, TvShowWatchlistState>(
      builder: (context, showWatchlistState) {
        _keepDatesForShows(showWatchlistState);
        List<HorizontalItem> displayedShows = [];
        final isLoadingShows =
            showWatchlistState is TvShowWatchlistLoading ||
            showWatchlistState is TvShowWatchlistInitial;

        if (showWatchlistState is TvShowWatchlistSuccess) {
          // Normalize categories (0 episodes watched can never be FINISHED or UP_TO_DATE)
          // before filtering and sorting.
          var filteredShows = showWatchlistState.shows.map((s) {
            final normalized = _normalizeShowCategory(s);
            return Map<String, dynamic>.from(s)..['category'] = normalized;
          }).toList();

          // The chosen status chip. Stopped shows only appear under
          // Stopped (and Favorites).
          if (_showProgressOption == 'Favorites') {
            filteredShows = filteredShows
                .where((s) => s['isFavorite'] as bool? ?? false)
                .toList();
          } else if (_showProgressOption == 'Stopped') {
            filteredShows = filteredShows
                .where((s) => s['status'] == 'STOPPED')
                .toList();
          } else {
            final category = _showCategoryForProgress[_showProgressOption];
            filteredShows = filteredShows
                .where(
                  (s) =>
                      s['status'] != 'STOPPED' && s['category'] == category,
                )
                .toList();
          }

          displayedShows = filteredShows
              .map(
                (s) => _showToHorizontalItem(
                  s,
                  watchedAt: s['watchedAt'] as String?,
                ),
              )
              .toList();
        }

        if (isLoadingShows) {
          displayedShows = List.generate(
            9,
            (index) => HorizontalItem(
              movieId: index,
              title: 'Loading Show',
              imageUrl: '',
              voteAverage: 9.9,
              releaseDate: '',
            ),
          );
        }

        _sortItems(displayedShows, _showSortOption);

        final authState = context.read<AuthCubit>().state;
        final uid = authState is Authenticated ? authState.user.uid : null;
        final hasShowError = showWatchlistState is TvShowWatchlistError;
        final hasNoShows =
            showWatchlistState is TvShowWatchlistSuccess &&
            showWatchlistState.shows.isEmpty;
        final Widget showsEmptyWidget = hasShowError
            ? AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Couldn\'t load shows',
                body: showWatchlistState.message,
                primaryLabel: uid == null ? null : 'Try again',
                onPrimary: uid == null
                    ? null
                    : () => context.read<TvShowWatchlistCubit>().watchWatchlist(
                        uid,
                      ),
                compact: true,
              )
            : hasNoShows
                ? AppEmptyState(
                    icon: Icons.live_tv_outlined,
                    title: 'No shows yet',
                    body: 'Add a show you\'re watching and your collection will build from there.',
                    primaryLabel: 'Browse shows',
                    onPrimary:
                        widget.onNavigateToShowsExplore ??
                        () {
                          if (widget.tabNotifier is ValueNotifier<int>) {
                            (widget.tabNotifier as ValueNotifier<int>).value =
                                2;
                          }
                        },
                    compact: true,
                  )
                : AppEmptyState(
                    icon: _showProgressOption == 'Favorites'
                        ? Icons.favorite_border_rounded
                        : Icons.live_tv_outlined,
                    title: _showProgressOption == 'Favorites'
                        ? 'No favorite shows yet'
                        : 'No shows here',
                    body: _showProgressOption == 'Favorites'
                        ? 'Heart the shows you love to keep them pinned here.'
                        : 'None of your shows are in $_showProgressOption right now.',
                    compact: true,
                  );

        return Skeletonizer(
          enabled: isLoadingShows || _isFilteringShows,
          child: _buildShowsGrid(
            displayedShows,
            showsEmptyWidget,
            isLoading: isLoadingShows || _isFilteringShows,
            showFilterBar: !hasShowError && !hasNoShows && !isLoadingShows,
          ),
        );
      },
    );
  }

  Widget _buildMoviesTab() {
    return BlocBuilder<MovieWatchlistCubit, MovieWatchlistState>(
      builder: (context, watchlistState) {
        _keepDatesForMovies(watchlistState);
        List<HorizontalItem> displayedMovies = [];
        final isLoadingMovies =
            watchlistState is MovieWatchlistLoading ||
            watchlistState is MovieWatchlistInitial;

        if (watchlistState is MovieWatchlistSuccess) {
          var filteredMovies = watchlistState.movies;

          if (_movieProgressOption == 'Favorites') {
            filteredMovies = filteredMovies
                .where((m) => m['isFavorite'] as bool? ?? false)
                .toList();
          } else if (_movieProgressOption == 'Watched') {
            filteredMovies = filteredMovies
                .where((m) => m['isWatched'] as bool? ?? false)
                .toList();
          } else if (_movieProgressOption == 'Not watched') {
            filteredMovies = filteredMovies.where((m) {
              final isWatched = m['isWatched'] as bool? ?? false;
              if (isWatched) return false;
              final dateStr = m['releaseDate'] as String? ?? '';
              final date = _parseDate(dateStr);
              if (date == null) return false;
              return !date.isAfter(DateTime.now());
            }).toList();
          } else if (_movieProgressOption == 'Upcoming') {
            filteredMovies = filteredMovies.where((m) {
              final isWatched = m['isWatched'] as bool? ?? false;
              if (isWatched) return false;
              final dateStr = m['releaseDate'] as String? ?? '';
              final date = _parseDate(dateStr);
              if (date == null) return true;
              return date.isAfter(DateTime.now());
            }).toList();
          }

          displayedMovies = filteredMovies
              .map(
                (m) => HorizontalItem(
                  movieId: (m['id'] as num?)?.toInt() ?? 0,
                  title: m['title'] as String? ?? '',
                  imageUrl: _getImageUrl(m['posterPath'] as String?),
                  voteAverage: (m['voteAverage'] as num?)?.toDouble() ?? 0.0,
                  releaseDate: m['releaseDate'] as String? ?? '',
                  isFavorite: m['isFavorite'] as bool? ?? false,
                  isWatched: m['isWatched'] as bool? ?? false,
                  isMovie: true,
                  addedAt: m['addedAt'] as String?,
                  watchedAt: m['watchedAt'] as String?,
                ),
              )
              .toList();
        }

        if (isLoadingMovies) {
          displayedMovies = List.generate(
            9,
            (index) => HorizontalItem(
              movieId: index,
              title: 'Loading Movie',
              imageUrl: '',
              voteAverage: 9.9,
              releaseDate: '',
            ),
          );
        }

        _sortItems(displayedMovies, _movieSortOption);

        final authState = context.read<AuthCubit>().state;
        final uid = authState is Authenticated ? authState.user.uid : null;
        final hasMovieError = watchlistState is MovieWatchlistError;
        final hasNoMovies =
            watchlistState is MovieWatchlistSuccess &&
            watchlistState.movies.isEmpty;
        final Widget moviesEmptyWidget = hasMovieError
            ? AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Couldn\'t load movies',
                body: watchlistState.message,
                primaryLabel: uid == null ? null : 'Try again',
                onPrimary: uid == null
                    ? null
                    : () => context.read<MovieWatchlistCubit>().watchWatchlist(
                        uid,
                      ),
                compact: true,
              )
            : hasNoMovies
                ? AppEmptyState(
                    icon: Icons.movie_creation_outlined,
                    title: 'No movies yet',
                    body: 'Save films to your watchlist and they\'ll show up here.',
                    primaryLabel: 'Browse movies',
                    onPrimary:
                        widget.onNavigateToMoviesExplore ??
                        () {
                          if (widget.tabNotifier is ValueNotifier<int>) {
                            (widget.tabNotifier as ValueNotifier<int>).value =
                                2;
                          }
                        },
                    compact: true,
                  )
                : AppEmptyState(
                    icon: _movieProgressOption == 'Favorites'
                        ? Icons.favorite_border_rounded
                        : Icons.movie_creation_outlined,
                    title: _movieProgressOption == 'Favorites'
                        ? 'No favorite movies yet'
                        : 'No movies here',
                    body: _movieProgressOption == 'Favorites'
                        ? 'Heart the films you love to keep them pinned here.'
                        : 'None of your movies are in $_movieProgressOption right now.',
                    compact: true,
                  );

        return Skeletonizer(
          enabled: isLoadingMovies || _isFilteringMovies,
          child: _buildMoviesGrid(
            displayedMovies,
            moviesEmptyWidget,
            isLoading: isLoadingMovies || _isFilteringMovies,
            showFilterBar: !hasMovieError && !hasNoMovies && !isLoadingMovies,
          ),
        );
      },
    );
  }

  void _sortItems(List<HorizontalItem> items, String sortOption) {
    final mode = sortOption.toLowerCase();
    items.sort((a, b) {
      if (mode == 'alphabetical') {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      } else if (mode == 'last added') {
        final dateA = _parseDate(a.addedAt ?? '');
        final dateB = _parseDate(b.addedAt ?? '');
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      } else if (mode == 'last watched') {
        return _compareLastWatched(a, b);
      }
      return 0;
    });
  }

  /// [showStopped] marks stopped shows on the poster. Only needed where no
  /// "Stopped Watching" header already says so.
  Widget _buildGridRow(
    List<HorizontalItem> items,
    int rowIndex, {
    bool showStopped = false,
  }) {
    final start = rowIndex * 3;
    final rowItems = items.sublist(start, min(start + 3, items.length));
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.micro,
        vertical: 1.0,
      ),
      child: Row(
        children: [
          for (int j = 0; j < 3; j++)
            Expanded(
              child: j < rowItems.length
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.0),
                      child: AspectRatio(
                        aspectRatio: 2 / 3,
                        child: _buildGridItem(
                          rowItems[j],
                          showStopped: showStopped,
                        ),
                      ),
                    )
                  : const SizedBox(),
            ),
        ],
      ),
    );
  }

  /// Posters for the chosen chip, three to a row, or [emptyWidget] below the
  /// filter bar when the chosen status has no matches. Keeping the same scroll
  /// view structure prevents the chip bar from remounting and jumping to 0.
  Widget _buildStatusTabContent({
    required List<HorizontalItem> items,
    required Widget emptyWidget,
    required bool isShows,
    required bool isLoading,
    required bool showFilterBar,
    bool showStopped = false,
  }) {
    final filterBar = showFilterBar
        ? _buildFilterBar(isShows: isShows, count: isLoading ? 0 : items.length)
        : null;
    if (items.isEmpty && filterBar == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.bottomTabPadding),
          child: emptyWidget,
        ),
      );
    }
    final rowCount = (items.length / 3).ceil();
    return Builder(
      builder: (context) => CustomScrollView(
        slivers: [
          SliverOverlapInjector(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
          SliverPadding(
            padding: const EdgeInsets.only(top: AppSpacing.micro),
            sliver: SliverToBoxAdapter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?filterBar,
                  AppSpacing.gapH16,
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverToBoxAdapter(child: emptyWidget)
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, rowIndex) =>
                    _buildGridRow(items, rowIndex, showStopped: showStopped),
                childCount: rowCount,
              ),
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSpacing.bottomTabPadding),
          ),
        ],
      ),
    );
  }

  /// One chip per status; the chosen one carries its count. Sort stays in
  /// the sheet behind the header's filter button.
  Widget _buildFilterBar({required bool isShows, required int count}) {
    final options = isShows ? libraryShowStatuses : libraryMovieStatuses;
    final selected = isShows ? _showProgressOption : _movieProgressOption;
    return Skeleton.keep(
      child: LibraryStatusChips(
        options: options,
        selected: selected,
        selectedCount: count,
        onSelected: (progress) {
          if (progress == selected) return;
          _applyLibraryFilter(
            isShows: isShows,
            sort: isShows ? _showSortOption : _movieSortOption,
            progress: progress,
          );
        },
      ),
    );
  }

  Future<void> _openLibraryFilter({required bool isShows}) async {
    final result = await LibrarySortSheet.show(
      context,
      selectedSort: isShows ? _showSortOption : _movieSortOption,
      selectedProgress: isShows ? _showProgressOption : _movieProgressOption,
      defaultProgress: isShows ? _defaultShowProgress : _defaultMovieProgress,
      progressOptions: isShows ? libraryShowStatuses : libraryMovieStatuses,
    );
    if (result == null || !mounted) return;
    await _applyLibraryFilter(
      isShows: isShows,
      sort: result.sort,
      progress: result.progress,
    );
  }

  /// The watchlist category each show status chip stands for.
  static const _showCategoryForProgress = <String, String>{
    'Watching': 'WATCH_NEXT',
    "Haven't started": 'HAVENT_STARTED',
    'Up to date': 'UP_TO_DATE',
    'Finished': 'FINISHED',
  };

  Future<void> _applyLibraryFilter({
    required bool isShows,
    required String sort,
    required String progress,
  }) async {
    setState(() {
      if (isShows) {
        _showSortOption = sort;
        _showProgressOption = progress;
        _isFilteringShows = true;
      } else {
        _movieSortOption = sort;
        _movieProgressOption = progress;
        _isFilteringMovies = true;
      }
    });
    unawaited(_saveFilters(isShows: isShows));
    _scrollGridToTop();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      if (isShows) {
        _isFilteringShows = false;
      } else {
        _isFilteringMovies = false;
      }
    });
  }

  /// Posters for the chosen chip, three to a row. The chip names the group,
  /// so there are no section headers.
  Widget _buildMoviesGrid(
    List<HorizontalItem> items,
    Widget emptyWidget, {
    bool isLoading = false,
    bool showFilterBar = false,
  }) => _buildStatusTabContent(
    items: items,
    emptyWidget: emptyWidget,
    isShows: false,
    isLoading: isLoading,
    showFilterBar: showFilterBar,
  );

  Widget _buildShowsGrid(
    List<HorizontalItem> items,
    Widget emptyWidget, {
    bool isLoading = false,
    bool showFilterBar = false,
  }) => _buildStatusTabContent(
    items: items,
    emptyWidget: emptyWidget,
    isShows: true,
    isLoading: isLoading,
    showFilterBar: showFilterBar,
    // Stopped shows only appear among Favorites without their own chip.
    showStopped: _showProgressOption == 'Favorites',
  );

  /// Screen-reader label for a Profile grid poster: the title plus the state
  /// the badges show visually (progress, stopped, watched, favorite).
  String _gridItemSemanticLabel(HorizontalItem item) {
    final parts = <String>[item.title];
    if (item.isMovie) {
      parts.add('movie');
      if (item.isWatched) parts.add('watched');
    } else if (item.totalEpisodes > 0) {
      final watched = item.watchedCount.clamp(0, item.totalEpisodes);
      parts.add('$watched of ${item.totalEpisodes} episodes watched');
    }
    if (item.isStopped) parts.add('stopped watching');
    if (item.isFavorite) parts.add('favorite');
    return parts.join(', ');
  }

  Widget _buildGridItem(HorizontalItem item, {bool showStopped = false}) {
    // One node per poster: the label carries the title and state; the
    // visual badges and progress bar are excluded so they aren't read
    // separately ("18/18", "100").
    return Semantics(
      container: true,
      button: true,
      label: _gridItemSemanticLabel(item),
      child: GestureDetector(
        onTap: () {
          if (item.movieId <= 0) return;
          if (item.isMovie) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MovieDetailsPage(movieId: item.movieId),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ShowDetailsPage(
                  mediaId: item.movieId,
                  mediaType: 'tv',
                  title: item.title,
                ),
              ),
            );
          }
        },
        onLongPress: () {
          if (item.movieId <= 0) return;
          showProfileQuickActions(context, item: item);
        },
        child: ExcludeSemantics(
          child: SizedBox(
            width: 150,
            height: 225,
            child: Stack(
              fit: StackFit.expand,
              children: [
                item.imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: item.imageUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 360,
                        placeholder: (context, url) =>
                            Container(color: context.palette.surfaceInset),
                        errorWidget: (context, url, error) => Container(
                          color: context.palette.surfaceInset,
                          child: Center(
                            child: Icon(
                              Icons.movie_outlined,
                              color: context.textTertiary,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        color: context.palette.surfaceInset,
                        child: Center(
                          child: Icon(
                            Icons.movie_outlined,
                            color: context.textTertiary,
                          ),
                        ),
                      ),
                LibraryPosterBadges(
                  isMovie: item.isMovie,
                  isFavorite: item.isFavorite,
                  watchedCount: item.watchedCount,
                  totalEpisodes: item.totalEpisodes,
                  showStopped: showStopped && item.isStopped,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getImageUrl(String? path, {String size = 'w342'}) {
    return AppConstants.tmdbImageUrl(path ?? '', size: size);
  }

  static (int, int)? _parseSeasonEpisode(String? code) {
    if (code == null || code.isEmpty) return null;
    final match = RegExp(
      r'S(\d+)\s*(?:\|\s*)?E?(\d+)',
      caseSensitive: false,
    ).firstMatch(code);
    if (match == null) return null;
    final s = int.tryParse(match.group(1) ?? '');
    final e = int.tryParse(match.group(2) ?? '');
    if (s == null || e == null) return null;
    return (s, e);
  }

  static String _normalizeShowCategory(Map<String, dynamic> s) {
    if ((s['status'] as String?) == 'STOPPED') return 'STOPPED';

    final watchedEps = (s['watchedEpisodes'] as List?) ?? [];
    final watchedCount = watchedEps.length;
    var rawCategory = (s['category'] as String? ?? '').trim();
    if (rawCategory == 'COMPLETED') rawCategory = 'FINISHED';

    if (watchedCount == 0) {
      // Shows with 0 watched episodes are unstarted / unreleased, never Finished or Up to date
      return 'HAVENT_STARTED';
    }

    // Check if an aired unwatched episode is established
    final nextCode = s['nextEpisodeCode'] as String? ?? '';
    final hasUpcoming = s['hasUpcoming'] as bool? ?? false;
    final upcomingCode = s['upcomingEpisodeCode'] as String? ?? '';

    int? upcomingDaysLeft;
    final String? upcomingAirDateStr = s['upcomingAirDate'] as String?;
    if (upcomingAirDateStr != null && upcomingAirDateStr.isNotEmpty) {
      try {
        final parsed = DateTime.parse(upcomingAirDateStr);
        final upcomingAirDate = parsed.toLocal();
        final now = DateTime.now();
        final today = DateTime.utc(now.year, now.month, now.day);
        final targetDate = DateTime.utc(
          upcomingAirDate.year,
          upcomingAirDate.month,
          upcomingAirDate.day,
        );
        upcomingDaysLeft = targetDate.difference(today).inDays;
      } catch (_) {}
    }

    final nextParsed = _parseSeasonEpisode(nextCode);
    final upcomingParsed = _parseSeasonEpisode(upcomingCode);
    final bool codesMatch =
        (nextParsed != null &&
            upcomingParsed != null &&
            nextParsed.$1 == upcomingParsed.$1 &&
            nextParsed.$2 == upcomingParsed.$2) ||
        (upcomingCode.isNotEmpty && upcomingCode == nextCode);

    final bool isNextUpcoming =
        hasUpcoming &&
        upcomingDaysLeft != null &&
        upcomingDaysLeft > 0 &&
        codesMatch;

    final bool isAlreadyWatched =
        nextParsed != null &&
        (watchedEps.contains('${nextParsed.$1}-${nextParsed.$2}') ||
            watchedEps.contains(nextCode));

    final String nextCodeNormalized = nextCode.trim().toUpperCase();
    final bool hasAiredUnwatched =
        nextCode.isNotEmpty &&
        nextCodeNormalized != 'UP TO DATE' &&
        nextCodeNormalized != 'TBA' &&
        nextParsed != null &&
        !isAlreadyWatched &&
        !isNextUpcoming;

    // User has watched at least 1 episode:
    if (rawCategory == 'FINISHED') {
      if (hasAiredUnwatched) {
        return 'WATCH_NEXT';
      }
      return 'FINISHED';
    }

    if (rawCategory == 'UP_TO_DATE') {
      return hasAiredUnwatched ? 'WATCH_NEXT' : 'UP_TO_DATE';
    }

    if (rawCategory == 'UPCOMING_ONLY' ||
        rawCategory == 'HAVENT_STARTED' ||
        rawCategory.isEmpty) {
      if (hasAiredUnwatched) {
        return 'WATCH_NEXT';
      }
      final totalEpisodes = (s['totalEpisodes'] as num?)?.toInt() ?? 0;
      if (isNextUpcoming ||
          (totalEpisodes > 0 && watchedCount >= totalEpisodes)) {
        return 'UP_TO_DATE';
      }
      return 'WATCH_NEXT';
    }

    return rawCategory;
  }

  HorizontalItem _showToHorizontalItem(
    Map<String, dynamic> s, {
    String? watchedAt,
  }) {
    return HorizontalItem(
      movieId: (s['id'] as num?)?.toInt() ?? 0,
      title: s['name'] as String? ?? '',
      imageUrl: _getImageUrl(s['posterPath'] as String?),
      voteAverage: (s['voteAverage'] as num?)?.toDouble() ?? 0.0,
      releaseDate: s['firstAirDate'] as String? ?? '',
      isFavorite: s['isFavorite'] as bool? ?? false,
      isWatched: (s['watchedEpisodes'] as List?)?.isNotEmpty ?? false,
      isMovie: false,
      isStopped: (s['status'] as String?) == 'STOPPED',
      addedAt: s['addedAt'] as String?,
      watchedAt: watchedAt,
      watchedCount: (s['watchedEpisodes'] as List?)?.length ?? 0,
      totalEpisodes: (s['totalEpisodes'] as num?)?.toInt() ?? 0,
      category: s['category'] as String?,
    );
  }

  /// Orders watched titles by `watchedAt` (newest first) ahead of unwatched
  /// titles, which fall back to `addedAt` (newest first, nulls last).
  int _compareLastWatched(HorizontalItem a, HorizontalItem b) {
    final watchA = _parseDate(a.watchedAt ?? '');
    final watchB = _parseDate(b.watchedAt ?? '');
    if (watchA != null && watchB != null) return watchB.compareTo(watchA);
    if (watchA != null) return -1;
    if (watchB != null) return 1;

    final addedA = _parseDate(a.addedAt ?? '');
    final addedB = _parseDate(b.addedAt ?? '');
    if (addedA == null && addedB == null) return 0;
    if (addedA == null) return 1;
    if (addedB == null) return -1;
    return addedB.compareTo(addedA);
  }

  // Cached: the sort comparators call this O(n log n) times per build.
  DateTime? _parseDate(String dateStr) => _parsedDates.putIfAbsent(dateStr, () {
    if (dateStr.isEmpty || dateStr.toUpperCase() == 'TBA') return null;
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return null;
    }
  });

  /// Scroll view for a Profile tab inside the NestedScrollView body. Uses the
  /// NestedScrollView's coordinated controller (no own controller) and injects
  /// the pinned tab bar's overlap.
  Widget _buildTabScrollView({
    required EdgeInsetsGeometry padding,
    required List<Widget> children,
  }) {
    return Builder(
      builder: (context) => CustomScrollView(
        slivers: [
          SliverOverlapInjector(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
          SliverPadding(
            padding: padding,
            sliver: SliverList(delegate: SliverChildListDelegate(children)),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomListsTab() {
    final borderColor = context.palette.border;
    final primaryColor = context.primary;
    final authState = context.watch<AuthCubit>().state;
    final uid = authState is Authenticated ? authState.user.uid : null;

    return BlocBuilder<CustomListsCubit, CustomListsState>(
      builder: (context, state) {
        if (state is CustomListsLoading) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }

        final lists = state is CustomListsSuccess
            ? state.lists
            : <CustomListModel>[];

        if (lists.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.bottomTabPadding,
              ),
              child: AppEmptyState(
                icon: Icons.playlist_add_rounded,
                title: 'No Lists Yet',
                body: 'Group movies and shows your way.',
                primaryLabel: 'Create first list',
                onPrimary: () {
                  AppHaptics.lightImpact();
                  CreateListPage.show(context);
                },
                compact: true,
              ),
            ),
          );
        }

        return _buildTabScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.bottomTabPadding,
          ),
          children: [
            // Top "+ Create New List" banner card
            InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () {
                AppHaptics.lightImpact();
                CreateListPage.show(context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: context.primaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        color: primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create new list',
                            style: AppTextStyles.smBold.copyWith(
                              color: context.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Start a new collection for movies & shows',
                            style: AppTextStyles.xs.copyWith(
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // User lists
            for (final list in lists) ...[
              _buildCustomListSection(context, list, uid),
              const SizedBox(height: AppSpacing.lg),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCustomListSection(
    BuildContext context,
    CustomListModel list,
    String? uid,
  ) {
    final primaryColor = context.primary;
    final borderColor = context.palette.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      list.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mdBold.copyWith(
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      '${list.itemCount}',
                      style: AppTextStyles.xxs.copyWith(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                AppHaptics.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (pushedContext) => CustomListDetailsPage(
                      listId: list.id,
                      onBrowseExplore: () {
                        Navigator.of(pushedContext).pop();
                        _goToExplore();
                      },
                    ),
                  ),
                );
              },
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View all',
                    style: AppTextStyles.xsMedium.copyWith(color: primaryColor),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 10,
                    color: primaryColor,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (list.description.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            list.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.xs.copyWith(color: context.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),

        // Horizontal items
        if (list.items.isEmpty)
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: borderColor),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_to_photos_outlined,
                    size: 22,
                    color: context.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '0 items added yet',
                        style: AppTextStyles.smMedium.copyWith(
                          color: context.textPrimary,
                        ),
                      ),
                      Text(
                        'Open any movie or show to add it here',
                        style: AppTextStyles.xs.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 175,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.items.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = list.items[index];
                final posterUrl = _getImageUrl(item.posterPath, size: 'w342');

                return GestureDetector(
                  onTap: () {
                    AppHaptics.lightImpact();
                    if (item.isMovie) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              MovieDetailsPage(movieId: item.id),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ShowDetailsPage(
                            mediaId: item.id,
                            mediaType: item.mediaType,
                            title: item.title,
                          ),
                        ),
                      );
                    }
                  },
                  child: SizedBox(
                    width: 100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                posterUrl.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: posterUrl,
                                        fit: BoxFit.cover,
                                        memCacheWidth: 300,
                                        errorWidget: (c, u, e) => Container(
                                          color:
                                              context.palette.surfaceElevated,
                                          child: Icon(
                                            item.isMovie
                                                ? Icons.movie_outlined
                                                : Icons.tv_outlined,
                                            color: context.textTertiary,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: context.palette.surfaceElevated,
                                        child: Icon(
                                          item.isMovie
                                              ? Icons.movie_outlined
                                              : Icons.tv_outlined,
                                          color: context.textTertiary,
                                        ),
                                      ),
                                Positioned(
                                  top: 3,
                                  left: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.75,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.xs,
                                      ),
                                    ),
                                    child: Text(
                                      item.isMovie ? 'MOVIE' : 'TV',
                                      style: AppTextStyles.xxs.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textOnPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.xsMedium.copyWith(
                            color: context.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  _PinnedHeaderDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_PinnedHeaderDelegate oldDelegate) => true;
}

/// Shows, Movies and Lists as one pill-shaped switch.
class _LibrarySwitch extends StatelessWidget {
  const _LibrarySwitch({required this.controller});

  static const double height = 64.0; // 4 top + 44 switch + 16 gap

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xxs,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xxs),
        decoration: BoxDecoration(
          color: context.palette.surfaceInset,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: context.palette.border.withValues(alpha: 0.7)),
        ),
        child: TabBar(
          controller: controller,
          indicator: BoxDecoration(
            color: context.palette.surfaceOverlay,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: context.textPrimary,
          unselectedLabelColor: context.textPrimary.withValues(alpha: 0.72),
          labelStyle: AppTextStyles.smBold,
          unselectedLabelStyle: AppTextStyles.smMedium,
          splashBorderRadius: BorderRadius.circular(AppRadius.md),
          tabs: const [
            Tab(text: 'Shows', height: 36),
            Tab(text: 'Movies', height: 36),
            Tab(text: 'Lists', height: 36),
          ],
        ),
      ),
    );
  }
}

/// Round button in the Library header, with an optional dot for news.
class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.showDot = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.palette.surface,
              border: Border.all(color: context.palette.border),
            ),
            child: Icon(icon, size: 20, color: context.textPrimary),
          ),
          if (showDot)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
