import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_confirm_sheet.dart';
import '../../../../core/widgets/animated_check_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/polaroid_share_modal.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/tv_show_watchlist_cubit.dart';
import '../models/enriched_show.dart';
import 'episode_card_layout.dart';

class EpisodeProgressCard extends StatefulWidget {
  final EnrichedShow enrichedShow;
  final bool isGridView;

  const EpisodeProgressCard({
    super.key,
    required this.enrichedShow,
    this.isGridView = false,
  });

  @override
  State<EpisodeProgressCard> createState() => _EpisodeProgressCardState();
}

class _EpisodeProgressCardState extends State<EpisodeProgressCard> {
  bool _isMarkingAsWatched = false;
  bool _isSwipeMarking = false;
  bool _hasFiredSlideHaptic = false;
  String? _lastMarkedEpisodeCode;
  Timer? _markingSafetyTimer;
  DateTime? _markStartTime;

  @override
  void dispose() {
    _markingSafetyTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(EpisodeProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isMarkingAsWatched) {
      final hasAdvanced =
          widget.enrichedShow.episodeCode != _lastMarkedEpisodeCode ||
          widget.enrichedShow.isUpToDate;
      if (hasAdvanced) {
        _markingSafetyTimer?.cancel();
        final elapsed = _markStartTime != null
            ? DateTime.now().difference(_markStartTime!)
            : const Duration(milliseconds: 500);
        const minDuration = Duration(milliseconds: 500);
        if (elapsed < minDuration) {
          final remaining = minDuration - elapsed;
          _markingSafetyTimer = Timer(remaining, () {
            if (mounted) {
              setState(() {
                _isMarkingAsWatched = false;
                _isSwipeMarking = false;
                _lastMarkedEpisodeCode = null;
                _markStartTime = null;
              });
            }
          });
        } else {
          setState(() {
            _isMarkingAsWatched = false;
            _isSwipeMarking = false;
            _lastMarkedEpisodeCode = null;
            _markStartTime = null;
          });
        }
      }
    }
  }

  Future<void> _markAsWatched({bool fromSwipe = false}) async {
    final show = widget.enrichedShow;
    if (show.isUpToDate ||
        show.targetSeason <= 0 ||
        show.targetEpisode <= 0 ||
        _isMarkingAsWatched) {
      return;
    }

    final isFinale = show.isSeasonFinale;
    final isSeries = show.isSeriesFinale;
    final showName = (show.rawShowData['name'] ?? 'Show').toString();

    _lastMarkedEpisodeCode = show.episodeCode;
    _markStartTime = DateTime.now();
    setState(() {
      _isMarkingAsWatched = true;
      _isSwipeMarking = fromSwipe;
    });

    _markingSafetyTimer?.cancel();
    _markingSafetyTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isMarkingAsWatched) {
        setState(() {
          _isMarkingAsWatched = false;
          _isSwipeMarking = false;
          _lastMarkedEpisodeCode = null;
          _markStartTime = null;
        });
      }
    });

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final authState = context.read<AuthCubit>().state;
    if (authState is Authenticated) {
      final uid = authState.user.uid;
      final showId = show.rawShowData['id'];
      final episodeKey = '${show.targetSeason}-${show.targetEpisode}';

      final rootContext = Navigator.of(context, rootNavigator: true).context;
      try {
        await context.read<TvShowWatchlistCubit>().toggleEpisodeWatched(
          uid: uid,
          showId: showId,
          episodeKey: episodeKey,
          isWatched: true,
          showName: show.rawShowData['name']?.toString(),
          showPoster: show.rawShowData['posterPath']?.toString(),
          episodeTitle: show.episodeTitle,
        );

        if (mounted && (isSeries || isFinale)) {
          final milestone = isSeries
              ? 'Series Complete'
              : 'Season ${show.targetSeason} · Wrapped';
          final message = isSeries
              ? '$showName — series wrapped'
              : '$showName · Season ${show.targetSeason} wrapped';
          final backdropPath = show.rawShowData['backdropPath'] as String?;
          final posterPath = show.rawShowData['posterPath'] as String?;
          final imagePath = (backdropPath != null && backdropPath.isNotEmpty)
              ? backdropPath
              : posterPath;
          final shareImageUrl = (imagePath != null && imagePath.isNotEmpty)
              ? AppConstants.tmdbImageUrl(imagePath, size: 'w780')
              : null;
          final voteAverage =
              (show.rawShowData['voteAverage'] as num?)?.toDouble();

          AppSnackbar.showWithAction(
            context,
            message: message,
            actionLabel: 'View card',
            type: AppSnackbarType.success,
            onAction: () {
              if (!rootContext.mounted) return;
              PolaroidShareModal.show(
                rootContext,
                title: showName,
                milestoneLabel: milestone,
                imageUrl: shareImageUrl,
                rating: voteAverage != null && voteAverage > 0
                    ? voteAverage
                    : null,
                watchedDate: DateTime.now(),
                mediaType: 'tv',
                tmdbId: showId,
              );
            },
          );
        }
      } catch (e) {
        _markingSafetyTimer?.cancel();
        if (mounted) {
          setState(() {
            _isMarkingAsWatched = false;
            _isSwipeMarking = false;
            _lastMarkedEpisodeCode = null;
            _markStartTime = null;
          });
          AppSnackbar.showError(
            context,
            'Failed to mark episode as watched. Please try again.',
          );
        }
      }
    } else {
      _markingSafetyTimer?.cancel();
      if (mounted) {
        setState(() {
          _isMarkingAsWatched = false;
          _isSwipeMarking = false;
          _lastMarkedEpisodeCode = null;
          _markStartTime = null;
        });
        AppSnackbar.showInfo(context, 'Sign in to track episodes');
      }
    }
  }

  Future<void> _showStopWatchingSheet() async {
    final showName = (widget.enrichedShow.rawShowData['name'] ?? 'this show')
        .toString();
    final showId = widget.enrichedShow.rawShowData['id'] as int;

    if (!mounted) return;

    final confirmed = await AppConfirmSheet.show(
      context,
      icon: Icons.stop_circle_outlined,
      title: 'Stop Watching?',
      message:
          '"$showName" will be removed from your Shows tab. Your episode progress is saved.',
      confirmLabel: 'Stop Watching',
    );
    if (!confirmed || !mounted) return;

    final authState = context.read<AuthCubit>().state;
    if (authState is Authenticated) {
      unawaited(AppHaptics.mediumImpact());
      final cubit = context.read<TvShowWatchlistCubit>();
      final staged = cubit.stageStopWatchingShow(
        uid: authState.user.uid,
        showId: showId,
        delay: AppSnackbar.undoCommitDelay(context),
      );
      if (staged) {
        if (mounted) {
          AppSnackbar.showWithAction(
            context,
            message: 'Stopped watching "$showName"',
            actionLabel: 'UNDO',
            onAction: () {
              AppHaptics.lightImpact();
              cubit.cancelPendingStopWatching(showId);
            },
            onDismissed: () => cubit.commitPendingStopWatching(showId),
          );
        }
      } else {
        unawaited(
          cubit.stopWatchingShow(
            uid: authState.user.uid,
            showId: showId,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final show = widget.enrichedShow;
    final dismissibleKey = ValueKey(
      'swipe_${show.rawShowData['id']}_${show.episodeCode}',
    );
    final String showTitle = show.rawShowData['name'] ?? 'Unknown';

    final String rawBackdrop = show.rawShowData['backdropPath']?.toString() ?? '';
    final String rawPoster = show.rawShowData['posterPath']?.toString() ?? '';
    // A bundled poster (guest preview) wins over the TMDB paths.
    final String? posterAsset = show.rawShowData['posterAsset'] as String?;
    final imageUrl = posterAsset ??
        (rawBackdrop.isNotEmpty
        ? AppConstants.tmdbImageUrl(rawBackdrop, size: 'w500')
        : (rawPoster.isNotEmpty
            ? AppConstants.tmdbImageUrl(rawPoster, size: 'w500')
            : ''));

    bool isWatched = show.isUpToDate;
    // At most one badge: a premiere outranks a just-aired episode.
    final String? badgeLabel = isWatched
        ? null
        : show.isPremiere
        ? 'Premiere'
        : show.isNew
        ? 'New'
        : null;

    // Skeletonizer inside DashboardPage controls the overall shimmer,
    // so we don't need a local isLoading state here anymore!
    // But we check if the ID is -1 (dummy skeleton) to hide the action circle.
    final isDummy = show.rawShowData['id'] == -1;

    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(
          label: isWatched ? 'Mark up to date' : 'Mark next episode watched',
        ): () {
          if (!isWatched && !isDummy && !_isMarkingAsWatched) {
            unawaited(_markAsWatched(fromSwipe: true));
          }
        },
        const CustomSemanticsAction(label: 'Stop watching show'): () {
          _showStopWatchingSheet();
        },
      },
      child: Dismissible(
        key: dismissibleKey,
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.endToStart) {
            if (!isWatched && !isDummy && !_isMarkingAsWatched) {
              unawaited(_markAsWatched(fromSwipe: true));
            }
          } else {
            await _showStopWatchingSheet();
          }
          return false;
        },
        onUpdate: (details) {
          if (details.progress > 0.05 && !_hasFiredSlideHaptic) {
            _hasFiredSlideHaptic = true;
          }
          if (details.progress < 0.05) {
            _hasFiredSlideHaptic = false;
          }
        },
        background: Container(
          margin: AppSpacing.cardMargin,
          decoration: BoxDecoration(
            color: AppColors.error,
            borderRadius: BorderRadius.circular(6.0),
          ),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: AppSpacing.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.stop_circle_outlined, color: AppColors.textOnPrimary, size: 28),
              AppSpacing.gapW8,
              Text(
                'STOP WATCHING',
                style: AppTextStyles.smBold.copyWith(
                  color: AppColors.textOnPrimary,
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
        secondaryBackground: Container(
          margin: AppSpacing.cardMargin,
          decoration: BoxDecoration(
            color: context.statusColors.completeFill,
            borderRadius: BorderRadius.circular(6.0),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: AppSpacing.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'WATCHED',
                style: AppTextStyles.smBold.copyWith(
                  color: AppColors.textOnPrimary,
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
              AppSpacing.gapW8,
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.textOnPrimary,
                size: 28,
              ),
            ],
          ),
        ),
        child: GestureDetector(
          onTap: () {
            if (isDummy) return;
            final showId = show.rawShowData['id'];
            Navigator.push(
              context,
              CupertinoPageRoute(
                builder: (context) => ShowDetailsPage(
                  mediaId: showId,
                  mediaType: 'tv',
                  title: show.rawShowData['name'] ?? '',
                ),
              ),
            );
          },
          child: Container(
            margin: AppSpacing.cardMargin,
            clipBehavior: Clip.antiAlias,
            constraints: const BoxConstraints(
              minHeight: EpisodeCardLayout.minHeight,
            ),
            decoration: BoxDecoration(
            color: _isSwipeMarking
                ? context.adaptiveColor(
                    light: AppColors.lightSurfaceElevated,
                    dark: AppColors.surface,
                  )
                : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(6.0),
          ),
          child: _isSwipeMarking
              ? Center(
                  child: CircularProgressIndicator.adaptive(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation(
                      context.statusColors.complete,
                    ),
                  ),
                )
              : EpisodeCardLayout(
                  imageUrl: imageUrl,
                  imageWidth: 100,
                  showTitle: showTitle,
                  episodeCode: show.episodeCode,
                  extraCount: isWatched ? null : show.extraCount,
                  episodeTitle: show.episodeTitle,
                  badgeLabel: badgeLabel,
                  isDummy: isDummy,
                  trailing: Opacity(
                    opacity: isDummy ? 0.0 : 1.0,
                    child: Skeleton.ignore(
                      child: AnimatedCheckButton(
                        isWatched: isWatched,
                        isLoading: _isMarkingAsWatched,
                        isFinale: show.isSeasonFinale || show.isSeriesFinale,
                        size: 40.0,
                        onTap: () {
                          if (!isWatched && !isDummy && !_isMarkingAsWatched) {
                            _markAsWatched();
                          }
                        },
                      ),
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
}
}
