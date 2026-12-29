import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/network/tmdb_client.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/tv_show_watchlist_cubit.dart';
import '../cubit/tv_show_watchlist_state.dart';
import '../cubit/watchlist_enrichment_cubit.dart';
import '../cubit/watch_history_cubit.dart';
import '../cubit/watch_history_state.dart';
import '../widgets/empty_shows_quick_pick.dart';
import '../widgets/episode_progress_card.dart';
import '../widgets/watched_episode_card.dart';
import '../widgets/watched_episode_grid_card.dart';
import '../widgets/upcoming_episode_card.dart';
import '../models/enriched_show.dart';
import '../../domain/models/watch_history_item.dart';
import '../../../../core/services/widget_service.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/poster_progress_bar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/tab_bar_with_trailing.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/utils/upcoming_groups.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/theme/app_radius.dart';

class DashboardPage extends StatefulWidget {
  final VoidCallback? onNavigateToExplore;
  const DashboardPage({super.key, this.onNavigateToExplore});

  /// Sorts shows in the "Watch Next" section by actionability:
  /// 1. `PREMIERE` and `NEW` episode tags first (`PREMIERE` ahead of `NEW`).
  /// 2. Most recently watched activity (from watch history or `lastWatchedAt`).
  /// 3. Soonest upcoming episode air date.
  /// 4. Fallback: `firstAirDate` descending.
  @visibleForTesting
  static int compareWatchNext(
    EnrichedShow a,
    EnrichedShow b, {
    Map<int, DateTime> lastWatchedByShowId = const {},
  }) {
    int tagRank(EnrichedShow show) {
      if (show.isPremiere) return 0;
      if (show.isNew) return 1;
      return 2;
    }

    final tagCmp = tagRank(a).compareTo(tagRank(b));
    if (tagCmp != 0) return tagCmp;

    DateTime? parseDate(dynamic value) {
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
      return null;
    }

    DateTime? lastWatchedOf(EnrichedShow show) {
      final id = (show.rawShowData['id'] as num?)?.toInt();
      if (id != null && lastWatchedByShowId.containsKey(id)) {
        return lastWatchedByShowId[id];
      }
      return parseDate(show.rawShowData['lastWatchedAt']);
    }

    final aWatched = lastWatchedOf(a);
    final bWatched = lastWatchedOf(b);
    if (aWatched != null && bWatched != null) {
      final watchedCmp = bWatched.compareTo(aWatched);
      if (watchedCmp != 0) return watchedCmp;
    } else if (aWatched != null) {
      return -1;
    } else if (bWatched != null) {
      return 1;
    }

    final aAir = a.upcomingAirDate;
    final bAir = b.upcomingAirDate;
    if (aAir != null && bAir != null) {
      final airCmp = aAir.compareTo(bAir);
      if (airCmp != 0) return airCmp;
    } else if (aAir != null) {
      return -1;
    } else if (bAir != null) {
      return 1;
    }

    final aRelease = parseDate(
      a.rawShowData['firstAirDate'] ??
          a.rawShowData['first_air_date'] ??
          a.rawShowData['releaseDate'] ??
          a.rawShowData['release_date'],
    );
    final bRelease = parseDate(
      b.rawShowData['firstAirDate'] ??
          b.rawShowData['first_air_date'] ??
          b.rawShowData['releaseDate'] ??
          b.rawShowData['release_date'],
    );
    if (aRelease == null && bRelease == null) return 0;
    if (aRelease == null) return 1;
    if (bRelease == null) return -1;
    return bRelease.compareTo(aRelease);
  }

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {

  final ScrollController watchlistScrollController = ScrollController();
  final ScrollController upcomingScrollController = ScrollController();
  bool _isGridView = false;
  late WatchlistEnrichmentCubit _enrichmentCubit;
  late WatchHistoryCubit _watchHistoryCubit;
  DateTime _shownDay = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enrichmentCubit = WatchlistEnrichmentCubit(
      tmdbClient: context.read<TmdbClient>(),
    );
    _watchHistoryCubit = WatchHistoryCubit();

    // Start the history stream once, here rather than in build. The shell
    // only shows this page while signed in, and signing out disposes it, so
    // the user can't change underneath it.
    final authState = context.read<AuthCubit>().state;
    if (authState is Authenticated) {
      _watchHistoryCubit.init(authState.user.uid);
    }
  }

  /// Both tabs depend on today's date. If the app was left open overnight,
  /// rebuild so episodes airing today move from Upcoming to Watch Next.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final today = DateUtils.dateOnly(DateTime.now());
    if (today != _shownDay) setState(() => _shownDay = today);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    watchlistScrollController.dispose();
    upcomingScrollController.dispose();
    _enrichmentCubit.close();
    _watchHistoryCubit.close();
    super.dispose();
  }

  void scrollToTop() {
    if (watchlistScrollController.hasClients) {
      watchlistScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    if (upcomingScrollController.hasClients) {
      upcomingScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _refreshShows(
    List<Map<String, dynamic>> rawShows,
    String uid,
  ) async {
    try {
      await _enrichmentCubit
          .enrichShows(rawShows, uid, force: true)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Refresh timed out. Please check your connection and try again.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Could not refresh shows. Please try again.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          titleSpacing: AppSpacing.md,
          title: Text(
            'Shows',
            style: AppTextStyles.xl.copyWith(
              color: context.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          // The layout toggle lives in the tab bar (not floating over the list)
          // and only appears when there are shows to lay out.
          actions: [
            BlocSelector<AuthCubit, AuthState, bool>(
              selector: (state) => state is Authenticated,
              builder: (context, isAuthenticated) {
                if (!isAuthenticated) return const SizedBox.shrink();
                return BlocSelector<
                  TvShowWatchlistCubit,
                  TvShowWatchlistState,
                  bool
                >(
                  selector: (state) =>
                      state is! TvShowWatchlistError &&
                      !(state is TvShowWatchlistSuccess && state.shows.isEmpty),
                  builder: (context, showGridToggle) {
                    if (!showGridToggle) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: GridListToggleButton(
                        isGridView: _isGridView,
                        onToggle: () =>
                            setState(() => _isGridView = !_isGridView),
                      ),
                    );
                  },
                );
              },
            ),
          ],
          bottom: const TabBarWithTrailing(
            tabs: [
              Tab(text: 'WATCHLIST'),
              Tab(text: 'UPCOMING'),
            ],
          ),
        ),
        body: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            if (authState is! Authenticated) {
              return AppEmptyState(
                icon: Icons.login_rounded,
                title: 'Sign in to see your queue',
                body: 'Keep your shows, episodes, and air-date alerts in sync.',
                primaryLabel: 'Sign in',
                onPrimary: () => context.read<AuthCubit>().signInWithGoogle(),
              );
            }
            final uid = authState.user.uid;
            return BlocConsumer<TvShowWatchlistCubit, TvShowWatchlistState>(
              listener: (context, state) {
                if (state is TvShowWatchlistSuccess) {
                  // Trigger background enrichment — does NOT block the UI.
                  _enrichmentCubit.enrichShows(state.shows, uid);

                  // Keep Home Screen widget in sync with latest data.
                  // Use the shows already in hand — syncWatchlistToWidget(uid)
                  // would re-read the whole collection on every stream emission,
                  // and enrichment writes re-trigger this listener.
                  WidgetService.syncWatchlistDataToWidget(state.shows);
                }
              },
              builder: (context, watchlistState) {
                if (watchlistState is TvShowWatchlistLoading ||
                    watchlistState is TvShowWatchlistInitial) {
                  // Shimmer skeleton while Firestore is loading
                  return _buildShimmerSkeleton();
                } else if (watchlistState is TvShowWatchlistError) {
                  return AppErrorView(
                    failure: Failure.fromException(watchlistState.message),
                    onRetry: () => context
                        .read<TvShowWatchlistCubit>()
                        .watchWatchlist(uid),
                  );
                } else if (watchlistState is TvShowWatchlistSuccess) {
                  if (watchlistState.shows.isEmpty) {
                    return TabBarView(
                      children: [
                        EmptyShowsQuickPick(
                          uid: uid,
                          onNavigateToExplore: widget.onNavigateToExplore,
                        ),
                        AppEmptyState(
                          icon: Icons.calendar_today_outlined,
                          title: 'Nothing airing soon',
                          body: 'None of your tracked shows have upcoming episodes scheduled yet.',
                          primaryLabel: 'Browse shows',
                          onPrimary: widget.onNavigateToExplore,
                        ),
                      ],
                    );
                  }

                  // Create EnrichedShow objects DIRECTLY from Firebase data.
                  // This is instant — no TMDB call needed.
                  final enrichedShows = watchlistState.shows
                      .map((data) => EnrichedShow.fromShowData(data))
                      .toList();

                  return MultiBlocProvider(
                    providers: [
                      BlocProvider.value(value: _enrichmentCubit),
                      BlocProvider.value(value: _watchHistoryCubit),
                    ],
                    child: TabBarView(
                      children: [
                        _buildWatchListView(
                          enrichedShows,
                          watchlistState.shows,
                          uid,
                        ),
                        _buildUpcomingView(
                          enrichedShows,
                          watchlistState.shows,
                          uid,
                        ),
                      ],
                    ),
                  );
                }
                return Center(child: Text('No data'));
              },
            );
          },
        ),
      ),
    );
  }

  // --- SHIMMER SKELETON (shown while Firestore loads) ---

  Widget _buildShimmerSkeleton() {
    final dummyShows = List.generate(
      4,
      (index) => EnrichedShow(
        rawShowData: {
          'id': -1,
          'name': 'Loading Show Name...',
          'backdropPath': '',
          'posterPath': '',
        },
        episodeCode: 'S01 | E01',
        episodeTitle: 'Loading episode title...',
        isPremiere: false,
        isNew: false,
        isUpToDate: false,
        targetSeason: 0,
        targetEpisode: 0,
        watchlistStatus: 'WATCH_NEXT',
        upcomingEpisodeCode: 'S01 | E01',
        upcomingEpisodeTitle: 'Loading...',
        upcomingIsPremiere: false,
        upcomingIsNew: false,
        hasUpcoming: false,
      ),
    );

    return TabBarView(
      children: [
        // Watchlist shimmer
        Skeletonizer(
          enabled: true,
          child: Stack(
            children: [
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.bottomTabPadding,
                ),
                children: [
                  _buildCenteredHeaderRow('WATCH NEXT'),
                  ...dummyShows
                      .take(2)
                      .map(
                        (item) => EpisodeProgressCard(
                          key: ValueKey(
                            'shimmer_wl_${dummyShows.indexOf(item)}',
                          ),
                          enrichedShow: item,
                          isGridView: _isGridView,
                        ),
                      ),
                  AppSpacing.gapH16,
                  _buildCenteredHeaderRow('HAVEN\'T STARTED'),
                  ...dummyShows
                      .skip(2)
                      .map(
                        (item) => EpisodeProgressCard(
                          key: ValueKey(
                            'shimmer_hs_${dummyShows.indexOf(item)}',
                          ),
                          enrichedShow: item,
                          isGridView: _isGridView,
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
        // Upcoming shimmer
        Skeletonizer(
          enabled: true,
          child: Stack(
            children: [
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.bottomTabPadding,
                ),
                children: [
                  _buildCenteredHeaderRow('TOMORROW'),
                  ...dummyShows
                      .take(2)
                      .map(
                        (item) => UpcomingEpisodeCard(
                          key: ValueKey(
                            'shimmer_up_${dummyShows.indexOf(item)}',
                          ),
                          enrichedShow: item,
                        ),
                      ),
                  AppSpacing.gapH16,
                  _buildCenteredHeaderRow('LATER'),
                  ...dummyShows
                      .skip(2)
                      .take(1)
                      .map(
                        (item) => UpcomingEpisodeCard(
                          key: ValueKey(
                            'shimmer_up_l_${dummyShows.indexOf(item)}',
                          ),
                          enrichedShow: item,
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- VIEW BUILDERS ---

  Widget _buildWatchListView(
    List<EnrichedShow> shows,
    List<Map<String, dynamic>> rawShows,
    String uid,
  ) {
    final watchNext = <EnrichedShow>[];
    final haventStarted = <EnrichedShow>[];

    for (var show in shows) {
      if ((show.rawShowData['status'] as String?) == 'STOPPED') continue;
      if (show.watchlistStatus == 'UPCOMING_ONLY') continue;
      if (show.watchlistStatus == 'UP_TO_DATE' ||
          show.watchlistStatus == 'FINISHED') {
        continue;
      }

      if (show.watchlistStatus == 'HAVENT_STARTED') {
        haventStarted.add(show);
      } else {
        watchNext.add(show);
      }
    }

    DateTime? getReleaseDate(EnrichedShow show) {
      final dateStr =
          (show.rawShowData['firstAirDate'] ??
                  show.rawShowData['first_air_date'] ??
                  show.rawShowData['releaseDate'] ??
                  show.rawShowData['release_date'])
              as String?;
      if (dateStr == null || dateStr.isEmpty) return null;
      return DateTime.tryParse(dateStr);
    }

    haventStarted.sort((a, b) {
      final aDate = getReleaseDate(a);
      final bDate = getReleaseDate(b);
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });

    return BlocBuilder<WatchHistoryCubit, WatchHistoryState>(
      builder: (context, historyState) {
            List<WatchHistoryItem> history = [];
            final lastWatchedByShowId = <int, DateTime>{};
            if (historyState is WatchHistoryLoaded) {
              // The stream's cutoff is set when it starts; check again here so
              // the heading stays true if the app is left open for days.
              final weekAgo = DateTime.now()
                  .subtract(const Duration(days: 7))
                  .toIso8601String();
              history = historyState.history
                  .where((h) => h.watchedAt.compareTo(weekAgo) > 0)
                  .toList();
              // Defensive sort: latest watched first
              history.sort((a, b) => b.watchedAt.compareTo(a.watchedAt));

              for (final item in historyState.history) {
                final watchedAt = DateTime.tryParse(item.watchedAt);
                if (watchedAt == null) continue;
                final existing = lastWatchedByShowId[item.showId];
                if (existing == null || watchedAt.isAfter(existing)) {
                  lastWatchedByShowId[item.showId] = watchedAt;
                }
              }
            }

            final sortedWatchNext = List<EnrichedShow>.from(watchNext)
              ..sort(
                (a, b) => DashboardPage.compareWatchNext(
                  a,
                  b,
                  lastWatchedByShowId: lastWatchedByShowId,
                ),
              );

            if (sortedWatchNext.isEmpty && haventStarted.isEmpty && history.isEmpty) {
              return AppEmptyState(
                icon: Icons.tv_outlined,
                title: 'Nothing queued up',
                body: 'Add a show you\'re watching and we\'ll track what\'s next.',
                primaryLabel: 'Browse shows',
                onPrimary: widget.onNavigateToExplore,
              );
            }

            return Stack(
              children: [
                RefreshIndicator.adaptive(
                  onRefresh: () => _refreshShows(rawShows, uid),
                  child: CustomScrollView(
                    controller: watchlistScrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                  if (sortedWatchNext.isNotEmpty)
                    SliverMainAxisGroup(
                      slivers: [
                        _buildStickyHeader('WATCH NEXT'),
                        SliverPadding(
                          padding: EdgeInsets.only(
                            bottom: AppSpacing.xl,
                            left: _isGridView ? AppSpacing.sm : 0,
                            right: _isGridView ? AppSpacing.sm : 0,
                          ),
                          sliver: _isGridView
                              ? SliverGrid(
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        childAspectRatio: 2 / 3,
                                      ),
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final item = sortedWatchNext[index];
                                    return _buildShowGridCard(
                                      item,
                                      showProgress: true,
                                    );
                                  }, childCount: sortedWatchNext.length),
                                )
                              : SliverList(
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final item = sortedWatchNext[index];
                                    return EpisodeProgressCard(
                                      key: ValueKey(
                                        'show_${item.rawShowData['id']}',
                                      ),
                                      enrichedShow: item,
                                      isGridView: _isGridView,
                                    );
                                  }, childCount: sortedWatchNext.length),
                                ),
                        ),
                      ],
                    ),
                  if (haventStarted.isNotEmpty)
                    SliverMainAxisGroup(
                      slivers: [
                        _buildStickyHeader('HAVEN\'T STARTED'),
                        SliverPadding(
                          padding: EdgeInsets.only(
                            bottom: AppSpacing.xxl,
                            left: _isGridView ? AppSpacing.sm : 0,
                            right: _isGridView ? AppSpacing.sm : 0,
                          ),
                          sliver: _isGridView
                              ? SliverGrid(
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        childAspectRatio: 2 / 3,
                                      ),
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final item = haventStarted[index];
                                    return _buildShowGridCard(
                                      item,
                                      showProgress: false,
                                    );
                                  }, childCount: haventStarted.length),
                                )
                              : SliverList(
                                  delegate: SliverChildBuilderDelegate((
                                    context,
                                    index,
                                  ) {
                                    final item = haventStarted[index];
                                    return EpisodeProgressCard(
                                      key: ValueKey(
                                        'show_${item.rawShowData['id']}',
                                      ),
                                      enrichedShow: item,
                                      isGridView: _isGridView,
                                    );
                                  }, childCount: haventStarted.length),
                                ),
                        ),
                      ],
                    ),
                  if (history.isNotEmpty)
                    SliverMainAxisGroup(
                      slivers: [
                        _buildStickyHeader('Watched in the last 7 days'),
                        SliverPadding(
                          padding: EdgeInsets.only(
                            bottom: AppSpacing.xl,
                            top: AppSpacing.xxs,
                            left: _isGridView ? AppSpacing.sm : 0,
                            right: _isGridView ? AppSpacing.sm : 0,
                          ),
                          sliver: _isGridView
                              ? SliverGrid(
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        childAspectRatio: 2 / 3,
                                      ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) => WatchedEpisodeGridCard(
                                      key: ValueKey(
                                        'history_${history[index].id}',
                                      ),
                                      item: history[index],
                                    ),
                                    childCount: history.length,
                                  ),
                                )
                              : SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) => WatchedEpisodeCard(
                                      key: ValueKey(
                                        'history_${history[index].id}',
                                      ),
                                      item: history[index],
                                    ),
                                    childCount: history.length,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  const SliverPadding(
                    padding:
                        EdgeInsets.only(bottom: AppSpacing.bottomTabPadding),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUpcomingView(
    List<EnrichedShow> shows, [
    List<Map<String, dynamic>>? rawShows,
    String? uid,
  ]) {
    final groups = groupUpcoming(
      // Shows without a dated next episode don't belong on this tab.
      shows.where(
        (show) =>
            (show.rawShowData['status'] as String?) != 'STOPPED' &&
            show.hasUpcoming &&
            show.upcomingAirDate != null,
      ),
      dateOf: (show) => show.upcomingAirDate,
      now: DateTime.now(),
    );

    final List<Widget> slivers = [];

    void addGroup(String title, List<EnrichedShow> items) {
      final List<Widget> groupSlivers = [_buildStickyHeader(title)];

      if (_isGridView) {
        groupSlivers.add(
          SliverPadding(
            padding: const EdgeInsets.only(
              bottom: AppSpacing.xl,
              left: AppSpacing.sm,
              right: AppSpacing.sm,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 2 / 3,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                return _buildShowGridCard(
                  items[index],
                  showProgress: false,
                  isUpcoming: true,
                );
              }, childCount: items.length),
            ),
          ),
        );
      } else {
        groupSlivers.add(
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              return UpcomingEpisodeCard(
                key: ValueKey('upcoming_${items[index].rawShowData['id']}'),
                enrichedShow: items[index],
              );
            }, childCount: items.length),
          ),
        );
        groupSlivers.add(const SliverToBoxAdapter(child: AppSpacing.gapH16));
      }

      slivers.add(SliverMainAxisGroup(slivers: groupSlivers));
    }

    for (final group in groups) {
      addGroup(group.title, group.items);
    }

    if (slivers.isEmpty) {
      return AppEmptyState(
        icon: Icons.calendar_today_outlined,
        title: 'Nothing airing soon',
        body: 'None of your tracked shows have upcoming episodes scheduled yet.',
        primaryLabel: 'Browse shows',
        onPrimary: widget.onNavigateToExplore,
      );
    }

    return Stack(
      children: [
        RefreshIndicator.adaptive(
          onRefresh: () async {
            if (rawShows != null && uid != null) {
              await _refreshShows(rawShows, uid);
            }
          },
          child: CustomScrollView(
            controller: upcomingScrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  bottom: AppSpacing.bottomTabPadding,
                ),
                sliver: SliverMainAxisGroup(slivers: slivers),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- COMPONENT BUILDERS ---



  Widget _buildStickyHeader(String title) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: GroupLabel(title),
          ),
        ),
      ),
    );
  }

  Widget _buildCenteredHeaderRow(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Center(child: GroupLabel(title)),
    );
  }

  Widget _buildShowGridCard(
    EnrichedShow show, {
    bool showProgress = false,
    bool isUpcoming = false,
  }) {
    final posterPath = show.rawShowData['posterPath'] as String?;
    final showId = show.rawShowData['id'] as int;
    final title = show.rawShowData['name'] as String? ?? 'Unknown TV Show';

    final watchedCount =
        (show.rawShowData['watchedEpisodes'] as List?)?.length ?? 0;
    final totalEpisodes = show.totalEpisodes;
    double progress = 0.0;
    if (totalEpisodes > 0) {
      progress = (watchedCount / totalEpisodes).clamp(0.0, 1.0);
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (context) => ShowDetailsPage(
              mediaId: showId,
              mediaType: 'tv',
              title: title,
              initialTabIndex: isUpcoming ? 0 : 1,
            ),
          ),
        );
      },
      child: Container(
        margin: AppSpacing.allXXS,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          color: Theme.of(context).cardColor,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            posterPath != null && posterPath.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: AppConstants.tmdbImageUrl(posterPath, size: 'w342'),
                    fit: BoxFit.cover,
                    memCacheWidth: 360,
                    placeholder: (context, url) => ColoredBox(
                      color: context.palette.surfaceElevated,
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: context.palette.surfaceElevated,
                      child: Icon(
                        Icons.tv_outlined,
                        color: context.textTertiary,
                      ),
                    ),
                  )
                : Container(
                    color: context.palette.surfaceElevated,
                    child: Icon(
                      Icons.tv_outlined,
                      color: context.textTertiary,
                    ),
                  ),
            if (showProgress && totalEpisodes > 0) ...[
              Positioned(
                bottom: 4,
                left: 4,
                right: 4,
                child: PosterProgressBar(value: progress),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    '$watchedCount/$totalEpisodes',
                    style: AppTextStyles.xsBold.copyWith(
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                ),
              ),
            ], // This closes the first if statement
            if (show.upcomingAirDate != null && isUpcoming) ...[
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.darkBackground.withValues(alpha: 0.95),
                        AppColors.darkBackground.withValues(alpha: 0.4),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: Builder(
                  builder: (context) {
                    final airDate = show.upcomingAirDate!;
                    final daysLeft = calendarDaysBetween(
                      DateTime.now(),
                      airDate,
                    );

                    // Upcoming tab: Just show days left
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$daysLeft',
                          style: AppTextStyles.xl.copyWith(
                            color: AppColors.textOnPrimary,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                            shadows: const [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 4.0,
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          daysLeft == 1 ? 'DAY' : 'DAYS',
                          style: AppTextStyles.smBold.copyWith(
                            color: AppColors.textOnPrimary,
                            letterSpacing: 0.5,
                            shadows: const [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 4.0,
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          DateFormats.weekdayDayMonth(airDate),
                          style: AppTextStyles.xsBold.copyWith(
                            color: AppColors.textOnPrimary,
                            shadows: const [
                              Shadow(
                                offset: Offset(0, 1),
                                blurRadius: 4.0,
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _StickyHeaderDelegate({required this.child});

  @override
  double get minExtent => 48.0;

  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // Solid bar so cards scroll underneath it instead of showing through.
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SizedBox.expand(child: child),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}
