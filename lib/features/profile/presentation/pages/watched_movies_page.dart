import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_empty_state.dart';
import 'profile_page.dart'; // For HorizontalItem
import '../../../../features/explore/presentation/pages/movie_details_page.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/theme/app_radius.dart';

class WatchedMoviesPage extends StatelessWidget {
  final List<HorizontalItem> watchedMovies;
  final String title;

  const WatchedMoviesPage({
    super.key,
    required this.watchedMovies,
    this.title = 'Watched movies',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          title,
          style: AppTextStyles.lg.copyWith(
            color: Theme.of(context).textTheme.bodyLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: const AppBackButton(),
      ),
      body: watchedMovies.isEmpty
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
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      MovieDetailsPage(movieId: movie.movieId),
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
                      child: movie.imageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: movie.imageUrl,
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
                  movie.title,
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
                    if (movie.voteAverage > 0.0) ...[
                      Icon(Icons.star, color: AppColors.primary, size: 10.0),
                      const SizedBox(width: 3),
                      Text(
                        movie.voteAverage.toStringAsFixed(1),
                        style: AppTextStyles.xxs.copyWith(
                          color:
                              Theme.of(context).textTheme.bodyMedium?.color ??
                              AppColors.textSecondary,
                        ),
                      ),
                      if (_getYear(movie.releaseDate).isNotEmpty) ...[
                        AppSpacing.gapW4,
                        Text(
                          '•',
                          style: AppTextStyles.xxs.copyWith(
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color ??
                                AppColors.textSecondary,
                          ),
                        ),
                        AppSpacing.gapW4,
                        Text(
                          _getYear(movie.releaseDate),
                          style: AppTextStyles.xxs.copyWith(
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color ??
                                AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ] else if (_getYear(movie.releaseDate).isNotEmpty) ...[
                      Text(
                        _getYear(movie.releaseDate),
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
          );
        },
      ),
    );
  }

  String _getYear(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      return DateTime.parse(dateStr).year.toString();
    } catch (_) {
      if (dateStr.length >= 4) {
        return dateStr.substring(0, 4);
      }
      return '';
    }
  }
}
