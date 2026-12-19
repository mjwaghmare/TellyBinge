import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_segmented_tab_bar.dart';
import '../../../../core/widgets/tab_bar_with_trailing.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/ticket_card.dart';
import '../../../../core/widgets/ticket_swipe.dart';
import '../../../../core/widgets/polaroid_share_modal.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../explore/presentation/pages/movie_details_page.dart';
import '../cubit/movie_watchlist_cubit.dart';
import '../cubit/movie_watchlist_state.dart';
import '../models/movie_sections.dart';
import '../widgets/movie_ticket_card.dart';
import 'watched_movies_page.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/utils/upcoming_groups.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/theme/app_radius.dart';

class MoviesPage extends StatefulWidget {
  final VoidCallback? onNavigateToExplore;
  const MoviesPage({super.key, this.onNavigateToExplore});

  @override
  State<MoviesPage> createState() => MoviesPageState();
}

class MoviesPageState extends State<MoviesPage> with WidgetsBindingObserver {
  /// How much history the tab lists before "See all": four rows of posters.
  static const int _historyPreviewCount = 12;

  final ScrollController watchlistScrollController = ScrollController();
  final ScrollController upcomingScrollController = ScrollController();

  bool _isGridView = true;
  DateTime _shownDay = DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Both tabs depend on today's date. If the app was left open overnight,
  /// rebuild so "Tomorrow" and the day headings stay right.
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

  String _getImageUrl(String? path, {String size = 'w342'}) {
    return AppConstants.tmdbImageUrl(path ?? '', size: size);
  }

  String _getImageUrlOrEmpty(String? path) =>
      path == null || path.isEmpty ? '' : _getImageUrl(path);

  Map<int, int> _buildIndexMap(List<Map<String, dynamic>> items) {
    final map = <int, int>{};
    for (int i = 0; i < items.length; i++) {
      final id = (items[i]['id'] as num?)?.toInt();
      if (id != null) map[id] = i;
    }
    return map;
  }

  /// Lets a sliver delegate locate an already-built tile after the list order
  /// shifts (marking a movie watched moves it between sections), so the tile is
  /// reused instead of torn down and rebuilt at its new index.
  int? Function(Key) _findChildIndex(String prefix, Map<int, int> indexMap) {
    return (Key key) {
      if (key is ValueKey<String> && key.value.startsWith(prefix)) {
        final id = int.tryParse(key.value.substring(prefix.length));
        if (id != null) return indexMap[id];
      }
      return null;
    };
  }


  String _formatRuntime(int? minutes) {
    if (minutes == null || minutes == 0) return '';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    final String? uid = authState is Authenticated ? authState.user.uid : null;

    return BlocBuilder<MovieWatchlistCubit, MovieWatchlistState>(
      builder: (context, state) {
        var sections = const MovieSections();
        bool isLoading =
            state is MovieWatchlistLoading || state is MovieWatchlistInitial;

        if (state is MovieWatchlistSuccess) {
          sections = MovieSections.from(state.movies, now: DateTime.now());
        } else if (state is MovieWatchlistError) {
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: SafeArea(
              child: AppErrorView(
                failure: Failure.fromException(state.message),
                onRetry: uid != null
                    ? () =>
                        context.read<MovieWatchlistCubit>().watchWatchlist(uid)
                    : null,
              ),
            ),
          );
        }

        if (state is MovieWatchlistSuccess && state.movies.isEmpty) {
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
                  'Movies',
                  style: AppTextStyles.xl.copyWith(
                    color: context.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                bottom: const AppSegmentedTabBar(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  tabs: [
                    Tab(text: 'WATCHLIST'),
                    Tab(text: 'UPCOMING'),
                  ],
                ),
              ),
              body: TabBarView(
                children: [
                  AppEmptyState(
                    icon: Icons.movie_filter_outlined,
                    title: 'Your movie list is empty',
                    body:
                        'Save films from Explore to keep track of what you want to watch next.',
                    primaryLabel: 'Browse movies',
                    onPrimary: widget.onNavigateToExplore,
                  ),
                  AppEmptyState(
                    icon: Icons.event_outlined,
                    title: 'No upcoming premieres',
                    body:
                        'Add an unreleased film from Explore and we\'ll count down to opening day.',
                    primaryLabel: 'Browse movies',
                    onPrimary: widget.onNavigateToExplore,
                  ),
                ],
              ),
            ),
          );
        }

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
                'Movies',
                style: AppTextStyles.xl.copyWith(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: GridListToggleButton(
                    isGridView: _isGridView,
                    onToggle: () => setState(() => _isGridView = !_isGridView),
                  ),
                ),
              ],
              bottom: const TabBarWithTrailing(
                tabs: [
                  Tab(text: 'WATCHLIST'),
                  Tab(text: 'UPCOMING'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _buildWatchListView(sections, isLoading, uid),
                _buildUpcomingView(sections.upcoming, isLoading, uid),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWatchListView(
    MovieSections sections,
    bool isLoading,
    String? uid,
  ) {
    if (!isLoading && sections.watchNext.isEmpty && sections.history.isEmpty) {
      return AppEmptyState(
        icon: Icons.movie_filter_outlined,
        title: 'Your movie list is empty',
        body: 'Save films from Explore to keep track of what you want to watch next.',
        primaryLabel: 'Browse movies',
        onPrimary: widget.onNavigateToExplore,
      );
    }

    // Generate dummy skeleton data if loading
    final displayWatchedHistory = isLoading
        ? <Map<String, dynamic>>[]
        : sections.history.take(_historyPreviewCount).toList();
    final displayWatchNext = isLoading
        ? List.generate(
            4,
            (index) => {
              'id': index,
              'title': 'Loading Movie Title',
              'genres': 'Action, Adventure',
              'runtime': 120,
              'posterPath': '',
              'isWatched': false,
            },
          )
        : sections.watchNext;

    final watchedHistoryIndexMap = _buildIndexMap(displayWatchedHistory);
    final watchNextIndexMap = _buildIndexMap(displayWatchNext);

    return Stack(
      children: [
        Skeletonizer(
          enabled: isLoading,
          child: RefreshIndicator.adaptive(
        onRefresh: () async {
          if (uid != null) {
            unawaited(
              context.read<MovieWatchlistCubit>().syncUpcomingMovies(
                uid,
                force: true,
              ),
            );
          }
          await Future.delayed(const Duration(milliseconds: 600));
        },
        child: CustomScrollView(
          controller: watchlistScrollController,
          physics: isLoading
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (displayWatchNext.isNotEmpty) ...[
              SliverMainAxisGroup(
                slivers: [
                  _buildStickyHeader('WATCH NEXT'),
                  if (_isGridView)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2 / 3,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => RepaintBoundary(
                            key: ValueKey(
                              'next_${displayWatchNext[index]['id']}',
                            ),
                            child: _buildMovieGridCard(
                              displayWatchNext[index],
                              uid,
                            ),
                          ),
                          childCount: displayWatchNext.length,
                          findChildIndexCallback: _findChildIndex(
                            'next_',
                            watchNextIndexMap,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => RepaintBoundary(
                          key: ValueKey(
                            'next_${displayWatchNext[index]['id']}',
                          ),
                          child: _buildMovieProgressCard(
                            displayWatchNext[index],
                            uid,
                          ),
                        ),
                        childCount: displayWatchNext.length,
                        findChildIndexCallback: _findChildIndex(
                          'next_',
                          watchNextIndexMap,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: AppSpacing.gapH32),
                ],
              ),
            ],
            if (displayWatchedHistory.isNotEmpty) ...[
              SliverMainAxisGroup(
                slivers: [
                  _buildStickyHeader('Watched history'),
                  if (_isGridView)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2 / 3,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => RepaintBoundary(
                            key: ValueKey(
                              'history_${displayWatchedHistory[index]['id']}',
                            ),
                            child: _buildMovieGridCard(
                              displayWatchedHistory[index],
                              uid,
                            ),
                          ),
                          childCount: displayWatchedHistory.length,
                          findChildIndexCallback: _findChildIndex(
                            'history_',
                            watchedHistoryIndexMap,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => RepaintBoundary(
                          key: ValueKey(
                            'history_${displayWatchedHistory[index]['id']}',
                          ),
                          child: _buildMovieProgressCard(
                            displayWatchedHistory[index],
                            uid,
                          ),
                        ),
                        childCount: displayWatchedHistory.length,
                        findChildIndexCallback: _findChildIndex(
                          'history_',
                          watchedHistoryIndexMap,
                        ),
                      ),
                    ),
                  if (sections.history.length > displayWatchedHistory.length)
                    SliverToBoxAdapter(
                      child: _buildSeeAllHistory(sections.history.length),
                    ),
                ],
              ),
              const SliverToBoxAdapter(child: AppSpacing.gapH16),
            ],
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpacing.bottomTabPadding),
            ),
          ],
        ),
      ),
    ),
      ],
    );
  }

  Widget _buildUpcomingView(
    List<Map<String, dynamic>> items,
    bool isLoading,
    String? uid,
  ) {
    if (!isLoading && items.isEmpty) {
      return AppEmptyState(
        icon: Icons.event_outlined,
        title: 'No upcoming premieres',
        body: 'Add an unreleased film from Explore and we\'ll count down to opening day.',
        primaryLabel: 'Browse movies',
        onPrimary: widget.onNavigateToExplore,
      );
    }

    // Skeleton placeholder items
    final displayItems = isLoading
        ? List.generate(
            3,
            (index) => {
              'id': index,
              'title': 'Loading Movie Title',
              'genres': 'Family, Musical',
              'releaseDate': DateTime.now()
                  .add(const Duration(days: 4))
                  .toIso8601String(),
              'posterPath': '',
            },
          )
        : items;
    final groups = groupUpcoming(
      displayItems,
      dateOf: MovieSections.releaseDateOf,
      now: DateTime.now(),
    );

    return Stack(
      children: [
        Skeletonizer(
          enabled: isLoading,
          child: RefreshIndicator.adaptive(
        onRefresh: () async {
          if (uid != null) {
            unawaited(
              context.read<MovieWatchlistCubit>().syncUpcomingMovies(
                uid,
                force: true,
              ),
            );
          }
          await Future.delayed(const Duration(milliseconds: 600));
        },
        child: CustomScrollView(
        controller: upcomingScrollController,
        physics: isLoading
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverPadding(padding: EdgeInsets.only(top: AppSpacing.xs)),
          ...groups.expand((group) {
            final grouped = group.items;
            final groupedIndexMap = _buildIndexMap(grouped);

            return [
              SliverMainAxisGroup(
                slivers: [
                  _buildStickyHeader(group.title),
                  if (_isGridView)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 2 / 3,
                            ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => RepaintBoundary(
                            key: ValueKey('upcoming_${grouped[index]['id']}'),
                            child: _buildMovieGridCard(
                              grouped[index],
                              uid,
                              isUpcoming: true,
                            ),
                          ),
                          childCount: grouped.length,
                          findChildIndexCallback: _findChildIndex(
                            'upcoming_',
                            groupedIndexMap,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => RepaintBoundary(
                          key: ValueKey('upcoming_${grouped[index]['id']}'),
                          child: _buildUpcomingMovieCard(grouped[index]),
                        ),
                        childCount: grouped.length,
                        findChildIndexCallback: _findChildIndex(
                          'upcoming_',
                          groupedIndexMap,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: AppSpacing.gapH16),
                ],
              ),
            ];
          }),
          const SliverPadding(
            padding: EdgeInsets.only(bottom: AppSpacing.bottomTabPadding),
          ),
        ],
      ),
    ),
  ),
      ],
    );
  }



  Widget _buildStickyHeader(String title) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _MovieStickyHeaderDelegate(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: GroupLabel(title),
          ),
        ),
      ),
    );
  }

  Widget _buildSeeAllHistory(int total) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Center(
        child: TextButton(
          onPressed: () {
            AppHaptics.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WatchedMoviesPage()),
            );
          },
          style: TextButton.styleFrom(foregroundColor: context.primary),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'See all ${NumberFormat.decimalPattern().format(total)}',
                style: AppTextStyles.smBold,
              ),
              const Icon(Icons.chevron_right_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _showWatchedMovieCardBanner(
    BuildContext context, {
    required BuildContext rootContext,
    required int movieId,
    required String title,
    required String? backdropPath,
    required String? posterPath,
    required double voteAverage,
  }) {
    final imagePath = (backdropPath != null && backdropPath.isNotEmpty)
        ? backdropPath
        : posterPath;
    final shareImageUrl = (imagePath != null && imagePath.isNotEmpty)
        ? AppConstants.tmdbImageUrl(imagePath, size: 'w780')
        : null;

    AppSnackbar.showWithAction(
      context,
      message: 'Watched "$title"',
      actionLabel: 'View card',
      type: AppSnackbarType.success,
      onAction: () {
        if (!rootContext.mounted) return;
        PolaroidShareModal.show(
          rootContext,
          title: title,
          milestoneLabel: 'Just Watched',
          imageUrl: shareImageUrl,
          rating: voteAverage > 0 ? voteAverage : null,
          watchedDate: DateTime.now(),
          mediaType: 'movie',
          tmdbId: movieId,
        );
      },
    );
  }

  /// Movies whose stub is tearing off, and those shimmering after it. Kept
  /// here so a list update in the middle doesn't cut either short.
  final Set<int> _tearingMovies = {};
  final Set<int> _shimmeringMovies = {};

  /// Tears the ticket, lets it shimmer, then saves, which moves the movie to
  /// the history.
  Future<void> _markMovieWatched(
    Map<String, dynamic> item,
    String uid,
    Duration tearTime,
  ) async {
    final movieId = (item['id'] as num?)?.toInt() ?? 0;
    final title = item['title'] as String? ?? '';
    final cubit = context.read<MovieWatchlistCubit>();

    setState(() => _tearingMovies.add(movieId));
    await Future.delayed(tearTime);
    _tearingMovies.remove(movieId);
    if (mounted) {
      setState(() => _shimmeringMovies.add(movieId));
      await Future.delayed(TicketCard.shimmerDuration);
    }
    _shimmeringMovies.remove(movieId);
    if (mounted) setState(() {});
    try {
      await cubit.toggleWatched(uid: uid, movieId: movieId, isWatched: true);
      if (!mounted) return;
      _showWatchedMovieCardBanner(
        context,
        rootContext: Navigator.of(context, rootNavigator: true).context,
        movieId: movieId,
        title: title,
        backdropPath: item['backdropPath'] as String?,
        posterPath: item['posterPath'] as String?,
        voteAverage: (item['voteAverage'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.showError(context, 'Failed to mark "$title" as watched.');
    }
  }

  Widget _buildMovieProgressCard(Map<String, dynamic> item, String? uid) {
    final title = item['title'] as String? ?? '';
    final posterPath = item['posterPath'] as String?;
    final runtime = (item['runtime'] as num?)?.toInt();
    final isWatched = item['isWatched'] as bool? ?? false;
    final movieId = (item['id'] as num?)?.toInt() ?? 0;
    final voteAverage = (item['voteAverage'] as num?)?.toDouble() ?? 0.0;
    final genres = item['genres'] as String? ?? '';

    final isTearing = _tearingMovies.contains(movieId);
    final isShimmering = _shimmeringMovies.contains(movieId);
    final isMarkingAsWatched = isTearing || isShimmering;
    bool isRemoving = false;

    return StatefulBuilder(
      builder: (context, setState) {
        Future<void> executeAction(
          DismissDirection direction, {
          Duration tearTime = TicketCard.tearDuration,
        }) async {
          if (uid == null) return;
          if (direction == DismissDirection.endToStart) {
            if (!isWatched && !isMarkingAsWatched && !isRemoving) {
              await _markMovieWatched(item, uid, tearTime);
            }
          } else if (!isMarkingAsWatched) {
            setState(() => isRemoving = true);
            await Future.delayed(const Duration(milliseconds: 300));
            if (context.mounted) {
              final movieTitle = title;
              final movieCubit = context.read<MovieWatchlistCubit>();
              final staged = movieCubit.stageRemoveMovie(
                uid: uid,
                movieId: movieId,
                delay: AppSnackbar.undoCommitDelay(context),
              );
              if (staged) {
                AppSnackbar.showWithAction(
                  context,
                  message: 'Removed "$movieTitle" from watchlist',
                  actionLabel: 'Undo',
                  onAction: () {
                    AppHaptics.lightImpact();
                    movieCubit.cancelPendingMovieRemoval(movieId);
                  },
                  onDismissed: () => movieCubit.commitPendingMovieRemoval(movieId),
                );
              }
            }
          }
        }

        return Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(
              label: isWatched ? 'Mark as unwatched' : 'Mark as watched',
            ): () => executeAction(DismissDirection.endToStart),
            const CustomSemanticsAction(label: 'Remove from watchlist'): () =>
                executeAction(DismissDirection.startToEnd),
          },
          child: TicketSwipe(
            key: ValueKey('movie_swipe_$movieId'),
            canMark:
                uid != null && !isWatched && !isMarkingAsWatched && !isRemoving,
            onMark: (tearTime) => unawaited(
              executeAction(DismissDirection.endToStart, tearTime: tearTime),
            ),
            onSwipeRight: () => executeAction(DismissDirection.startToEnd),
            rightLabel: 'Remove',
            rightIcon: Icons.delete_outline,
            builder: (context, swipe) => MovieTicketCard(
              swipe: swipe,
              title: title,
              poster: _getImageUrlOrEmpty(posterPath),
              voteAverage: voteAverage,
              runtimeLabel: _formatRuntime(runtime),
              releaseLabel:
                  MovieSections.releaseDateOf(item)?.year.toString() ?? '',
              genres: genres,
              isWatched: isWatched,
              isMarking: isTearing,
              isShimmering: isShimmering,
              isLoading: isRemoving,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MovieDetailsPage(
                      movieId: movieId,
                      title: title,
                      posterPath: posterPath,
                    ),
                  ),
                );
              },
              onCheckTap: () async {
                if (uid != null && !isMarkingAsWatched && !isRemoving) {
                  if (!isWatched) {
                    await _markMovieWatched(
                      item,
                      uid,
                      TicketCard.tearDuration,
                    );
                  } else {
                    setState(() => isRemoving = true);
                    await Future.delayed(
                      const Duration(milliseconds: 300),
                    );
                    if (context.mounted) {
                      try {
                        await context
                            .read<MovieWatchlistCubit>()
                            .toggleWatched(
                              uid: uid,
                              movieId: movieId,
                              isWatched: false,
                            );
                        if (context.mounted) {
                          AppSnackbar.showInfo(
                            context,
                            'Moved "$title" back to Watch Next',
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          setState(() => isRemoving = false);
                          AppSnackbar.showError(
                            context,
                            'Failed to update "$title".',
                          );
                        }
                      }
                    }
                  }
                }
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildUpcomingMovieCard(Map<String, dynamic> item) {
    final title = item['title'] as String? ?? '';
    final posterPath = item['posterPath'] as String?;
    final releaseDate = MovieSections.releaseDateOf(item);
    final movieId = (item['id'] as num?)?.toInt() ?? 0;

    return MovieTicketCard.upcoming(
      title: title,
      poster: _getImageUrlOrEmpty(posterPath),
      releaseLabel: releaseDate == null ? '' : DateFormats.full(releaseDate),
      genres: item['genres'] as String? ?? '',
      daysLeft: releaseDate == null
          ? null
          : calendarDaysBetween(DateTime.now(), releaseDate),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsPage(
              movieId: movieId,
              title: title,
              posterPath: posterPath,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMovieGridCard(
    Map<String, dynamic> item,
    String? uid, {
    bool isUpcoming = false,
  }) {
    final posterPath = item['posterPath'] as String?;
    final movieId = (item['id'] as num?)?.toInt() ?? 0;

    final title = item['title'] as String? ?? 'Movie';
    final isWatched = item['isWatched'] == true;

    // One node per poster: title plus what the date overlay means, instead
    // of the overlay alone ("04 Dec").
    return Semantics(
      container: true,
      button: true,
      label:
          _movieGridSemanticLabel(title, item['releaseDate'] as String?) +
          (isWatched ? ', watched' : ''),
      child: GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailsPage(
              movieId: movieId,
              title: title,
              posterPath: posterPath,
            ),
          ),
        );
      },
      child: ExcludeSemantics(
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
            // Only the artwork is dimmed once watched.
            Opacity(
              opacity: isWatched ? 0.6 : 1.0,
              child: posterPath != null && posterPath.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: _getImageUrl(posterPath),
                        fit: BoxFit.cover,
                        memCacheWidth: 360,
                        placeholder: (context, url) => Container(
                          color: context.palette.surfaceElevated,
                          child: Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  context.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: context.palette.surfaceElevated,
                          child: Icon(
                            Icons.movie_outlined,
                            color: context.textTertiary,
                          ),
                        ),
                      )
                    : Container(
                        color: context.palette.surfaceElevated,
                        child: Icon(
                          Icons.movie_creation_outlined,
                          color: context.textTertiary,
                        ),
                      ),
            ),
            if (item['releaseDate'] != null) ...[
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
                    final releaseDateStr = item['releaseDate'] as String;
                    final relDate = DateTime.tryParse(releaseDateStr);
                    if (relDate == null) return const SizedBox.shrink();

                    final now = DateTime.now();
                    final today = DateTime.utc(now.year, now.month, now.day);
                    final targetDate = DateTime.utc(
                      relDate.year,
                      relDate.month,
                      relDate.day,
                    );
                    final daysLeft = targetDate.difference(today).inDays;

                    final months = [
                      'Jan',
                      'Feb',
                      'Mar',
                      'Apr',
                      'May',
                      'Jun',
                      'Jul',
                      'Aug',
                      'Sep',
                      'Oct',
                      'Nov',
                      'Dec',
                    ];
                    final dayStr = relDate.day.toString().padLeft(2, '0');
                    final monthStr = months[relDate.month - 1];

                    if (!isUpcoming) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dayStr,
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
                            monthStr,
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
                        ],
                      );
                    } else {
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
                        ],
                      );
                    }
                  },
                ),
              ),
            ],
          ],
        ),
      ),
      ),
      ),
    );
  }

  String _movieGridSemanticLabel(String title, String? releaseDate) {
    final relDate = DateTime.tryParse(releaseDate ?? '');
    if (relDate == null) return title;
    final now = DateTime.now();
    final days = DateTime.utc(relDate.year, relDate.month, relDate.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
    if (days == 0) return '$title, releases today';
    if (days == 1) return '$title, releases tomorrow';
    if (days > 1) return '$title, releases in $days days';
    return '$title, released ${DateFormats.spoken(relDate)}';
  }

}

class _MovieStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _MovieStickyHeaderDelegate({required this.child});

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
  bool shouldRebuild(covariant _MovieStickyHeaderDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}
