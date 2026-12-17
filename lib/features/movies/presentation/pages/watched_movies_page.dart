import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../explore/presentation/pages/movie_details_page.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/rating_label.dart';
import '../../../../core/utils/rating_format.dart';
import '../../../../core/widgets/meta_dot.dart';
import '../cubit/movie_watchlist_cubit.dart';
import '../cubit/movie_watchlist_state.dart';
import '../models/movie_sections.dart';

/// Every watched movie, most recently watched first. Opened by "See all" under
/// the history on the Movies tab. Reads the live watchlist, so a movie marked
/// unwatched on its own page is gone when the user comes back.
class WatchedMoviesPage extends StatelessWidget {
  const WatchedMoviesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'Watched movies',
          style: AppTextStyles.lg.copyWith(
            color: Theme.of(context).textTheme.bodyLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: const AppBackButton(),
      ),
      body: BlocBuilder<MovieWatchlistCubit, MovieWatchlistState>(
        // Keep the list on screen while the watchlist reloads.
        buildWhen: (previous, current) => current is MovieWatchlistSuccess,
        builder: (context, state) => _buildBody(
          context,
          state is MovieWatchlistSuccess
              ? MovieSections.from(state.movies, now: DateTime.now()).history
              : const [],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<Map<String, dynamic>> watchedMovies,
  ) {
    return watchedMovies.isEmpty
          ? Center(
              child: AppEmptyState(
                icon: Icons.movie_filter_outlined,
                title: 'No watched films yet',
                body:
                    'Films you finish will collect here as your personal log.',
                primaryLabel: 'Go back',
                onPrimary: () => Navigator.pop(context),
              ),
            )
          : GridView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.bottomTabPadding,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: AppSpacing.xs,
          mainAxisSpacing: AppSpacing.sm,
          childAspectRatio: 0.52,
        ),
        itemCount: watchedMovies.length,
        itemBuilder: (context, index) {
          final movie = watchedMovies[index];
          final movieId = (movie['id'] as num?)?.toInt() ?? 0;
          final title = movie['title'] as String? ?? 'Movie';
          final posterPath = movie['posterPath'] as String?;
          final voteAverage = (movie['voteAverage'] as num?)?.toDouble() ?? 0.0;
          final year = MovieSections.releaseDateOf(movie)?.year.toString() ?? '';
          return MergeSemantics(
            child: Semantics(
              button: true,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      color: context.palette.surfaceElevated,
                      width: double.infinity,
                      child: posterPath != null && posterPath.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: AppConstants.tmdbImageUrl(
                                posterPath,
                                size: 'w342',
                              ),
                              fit: BoxFit.cover,
                              memCacheWidth: 360,
                              errorWidget: (context, url, error) => Center(
                                child: Icon(
                                  Icons.movie_creation_outlined,
                                  size: 32,
                                  color: context.textTertiary,
                                ),
                              ),
                            )
                          : Center(
                              child: Icon(
                                Icons.movie_creation_outlined,
                                size: 32,
                                color: context.textTertiary,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Title
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.xsMedium.copyWith(
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                // Rating & Year row
                Row(
                  children: [
                    if (RatingFormat.isMeaningful(voteAverage, null)) ...[
                      RatingLabel(voteAverage),
                      if (year.isNotEmpty) ...[
                        AppSpacing.gapW4,
                        MetaDot(
                          style: AppTextStyles.xxs.copyWith(
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color ??
                                AppColors.textSecondary,
                          ),
                        ),
                        AppSpacing.gapW4,
                        Text(
                          year,
                          style: AppTextStyles.xxs.copyWith(
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color ??
                                AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ] else if (year.isNotEmpty) ...[
                      Text(
                        year,
                        style: AppTextStyles.xxs.copyWith(
                          color:
                              Theme.of(context).textTheme.bodyMedium?.color ??
                              AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
              ),
            ),
          );
        },
      );
  }
}
