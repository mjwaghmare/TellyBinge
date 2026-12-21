import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/tmdb_client.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/tv_show_watchlist_cubit.dart';

/// Post-login first-minute anchor shown on the empty Watch Next tab.
///
/// Offers 6 trending TV shows so a new user can tap one they're watching and
/// immediately seed a live Watch Next card (and countdown, if airing).
/// Falls back cleanly to [AppEmptyState] when offline or unavailable.
class EmptyShowsQuickPick extends StatefulWidget {
  const EmptyShowsQuickPick({
    super.key,
    required this.uid,
    this.onNavigateToExplore,
    this.tmdbClient,
  });

  final String uid;
  final VoidCallback? onNavigateToExplore;
  final TmdbClient? tmdbClient;

  @override
  State<EmptyShowsQuickPick> createState() => _EmptyShowsQuickPickState();
}

class _EmptyShowsQuickPickState extends State<EmptyShowsQuickPick> {
  static const int _maxSuggestions = 6;

  bool _isLoading = true;
  int? _addingShowId;
  List<Map<String, dynamic>> _shows = const [];

  @override
  void initState() {
    super.initState();
    _loadTrending();
  }

  Future<void> _loadTrending() async {
    try {
      final client = widget.tmdbClient ?? TmdbClient();
      final results = await client.getTrendingTvShows();
      final filtered = results
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['id'] is int && (item['name'] as String?)?.isNotEmpty == true)
          .take(_maxSuggestions)
          .toList();
      if (!mounted) return;
      setState(() {
        _shows = filtered;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _shows = const [];
        _isLoading = false;
      });
    }
  }

  Future<void> _addShow(Map<String, dynamic> show) async {
    final showId = show['id'] as int;
    if (_addingShowId != null) return;
    unawaited(AppHaptics.selectionClick());
    setState(() => _addingShowId = showId);

    try {
      await context.read<TvShowWatchlistCubit>().addShow(
            uid: widget.uid,
            showId: showId,
            name: (show['name'] as String?) ?? '',
            posterPath: show['poster_path'] as String?,
            backdropPath: show['backdrop_path'] as String?,
            firstAirDate: show['first_air_date'] as String?,
            voteAverage: (show['vote_average'] as num?)?.toDouble() ?? 0.0,
            originCountry: show['origin_country'],
            originalLanguage: show['original_language'] as String?,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _addingShowId = null);
      AppSnackbar.show(
        context,
        message: 'Could not add show. Please try again.',
        type: AppSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoading && _shows.isEmpty) {
      return AppEmptyState(
        icon: Icons.tv_outlined,
        title: 'Nothing queued up',
        body: 'Add a show you\'re watching and we\'ll track what\'s next.',
        primaryLabel: 'Browse shows',
        onPrimary: widget.onNavigateToExplore,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - AppSpacing.xl * 2).clamp(0.0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'What are you watching?',
                  style: AppTextStyles.lg.copyWith(
                    color: context.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapH8,
                Text(
                  'Tap a show to start your Watch Next queue.',
                  style: AppTextStyles.xs.copyWith(color: context.textSecondary),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.gapH24,
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _isLoading ? _maxSuggestions : _shows.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: AppSpacing.sm,
                    mainAxisSpacing: AppSpacing.md,
                    childAspectRatio: 0.56,
                  ),
                  itemBuilder: (context, index) {
                    if (_isLoading) {
                      return _PlaceholderTile(color: context.palette.surfaceElevated);
                    }
                    final show = _shows[index];
                    final showId = show['id'] as int;
                    return _QuickPickPosterTile(
                      show: show,
                      isAdding: _addingShowId == showId,
                      isBusy: _addingShowId != null,
                      onTap: () => _addShow(show),
                    );
                  },
                ),
                if (widget.onNavigateToExplore != null) ...[
                  AppSpacing.gapH24,
                  OutlinedButton.icon(
                    onPressed: widget.onNavigateToExplore,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Search all shows'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.textPrimary,
                      side: BorderSide(color: context.palette.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlaceholderTile extends StatelessWidget {
  const _PlaceholderTile({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
        ),
        AppSpacing.gapH8,
        Container(
          height: 10,
          width: double.infinity,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
        ),
      ],
    );
  }
}

class _QuickPickPosterTile extends StatelessWidget {
  const _QuickPickPosterTile({
    required this.show,
    required this.isAdding,
    required this.isBusy,
    required this.onTap,
  });

  final Map<String, dynamic> show;
  final bool isAdding;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = (show['name'] as String?) ?? '';
    final posterPath = show['poster_path'] as String?;
    final posterUrl = (posterPath != null && posterPath.isNotEmpty)
        ? AppConstants.tmdbImageUrl(posterPath, size: 'w342')
        : '';

    return Semantics(
      button: true,
      label: 'Track $name',
      child: InkWell(
        onTap: isBusy ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: posterUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: posterUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => ColoredBox(
                              color: context.palette.surfaceElevated,
                            ),
                            errorWidget: (_, _, _) => ColoredBox(
                              color: context.palette.surfaceElevated,
                              child: Icon(
                                Icons.tv_outlined,
                                color: context.textTertiary,
                              ),
                            ),
                          )
                        : ColoredBox(
                            color: context.palette.surfaceElevated,
                            child: Icon(
                              Icons.tv_outlined,
                              color: context.textTertiary,
                            ),
                          ),
                  ),
                  Positioned(
                    right: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: context.primary,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isAdding
                          ? Padding(
                              padding: const EdgeInsets.all(6),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.onPrimary,
                              ),
                            )
                          : Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: context.onPrimary,
                            ),
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.gapH8,
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.xxsMedium.copyWith(color: context.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
