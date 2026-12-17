import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/widgets/app_confirm_sheet.dart';
import '../../../../core/widgets/animated_check_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/ticket_card.dart';
import '../../../../core/widgets/ticket_swipe.dart';
import '../../../../core/widgets/polaroid_share_modal.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/tv_show_watchlist_cubit.dart';
import '../cubit/watchlist_enrichment_cubit.dart';
import '../models/enriched_show.dart';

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

  /// The card's next state, looked up while the stub tears so the next
  /// episode can slide in right behind it. Belongs to [_nextFor].
  Future<Map<String, dynamic>?>? _next;
  String? _nextFor;

  /// The card shimmers between the tear and the next episode: for one full
  /// sweep, or longer while waiting for [_next], up to this long.
  static const Duration _maxLookup = Duration(milliseconds: 1500);

  String? _lastMarkedEpisodeCode;
  Timer? _markingSafetyTimer;
  /// Torn off; the card shimmers until the next episode is in.
  bool _isLoadingNext = false;

  /// The shimmer has played; the next update brings the next episode.
  bool _isSaving = false;

  @override
  void dispose() {
    _markingSafetyTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(EpisodeProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _showNextIfReady();
  }

  /// Ends the shimmer once the next episode has arrived, but never before the
  /// shimmer has played in full.
  void _showNextIfReady() {
    if (!_isLoadingNext || !_isSaving) return;
    final hasAdvanced =
        widget.enrichedShow.episodeCode != _lastMarkedEpisodeCode ||
        widget.enrichedShow.isUpToDate;
    if (hasAdvanced) _resetMarking();
  }

  void _resetMarking() {
    _markingSafetyTimer?.cancel();
    setState(() {
      _isMarkingAsWatched = false;
      _isLoadingNext = false;
      _isSaving = false;
      _lastMarkedEpisodeCode = null;
    });
  }

  void _prepareNext() {
    final show = widget.enrichedShow;
    final episodeKey = '${show.targetSeason}-${show.targetEpisode}';
    if (_nextFor == episodeKey) return;
    // Null in the guest preview, which has nothing to look up.
    final enrichment = context.read<WatchlistEnrichmentCubit?>();
    _nextFor = episodeKey;
    _next = enrichment?.previewAfterWatching(show.rawShowData, episodeKey);
  }

  Future<void> _markAsWatched({
    Duration tearTime = TicketCard.tearDuration,
  }) async {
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
    _prepareNext();
    final next = _next;
    setState(() {
      _isMarkingAsWatched = true;
    });

    _markingSafetyTimer?.cancel();
    _markingSafetyTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isMarkingAsWatched) _resetMarking();
    });

    // Read now: the mark is saved even if the card is gone by then.
    final authState = context.read<AuthCubit>().state;
    final watchlist = context.read<TvShowWatchlistCubit>();
    final rootContext = Navigator.of(context, rootNavigator: true).context;

    await Future.delayed(tearTime);
    if (authState is Authenticated) {
      Future<void>? shimmer;
      if (mounted) {
        setState(() => _isLoadingNext = true);
        shimmer = Future.delayed(TicketCard.shimmerDuration);
      }
      final nextEpisode = await next?.timeout(
        _maxLookup,
        onTimeout: () => null,
      );
      // Saving can move the card to another section or off the list, so the
      // shimmer always plays in full first.
      await shimmer;
      _isSaving = true;
      _next = null;
      _nextFor = null;

      final uid = authState.user.uid;
      final showId = show.rawShowData['id'];
      final episodeKey = '${show.targetSeason}-${show.targetEpisode}';

      try {
        await watchlist.toggleEpisodeWatched(
          uid: uid,
          showId: showId,
          episodeKey: episodeKey,
          isWatched: true,
          showName: show.rawShowData['name']?.toString(),
          showPoster: show.rawShowData['posterPath']?.toString(),
          episodeTitle: show.episodeTitle,
          nextEpisode: nextEpisode,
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
          _resetMarking();
          AppSnackbar.showError(
            context,
            'Failed to mark episode as watched. Please try again.',
          );
        }
      }
    } else {
      _markingSafetyTimer?.cancel();
      if (mounted) {
        _resetMarking();
        AppSnackbar.showInfo(context, 'Sign in to track episodes');
      }
    }
  }

  Future<void> _showStopWatchingSheet() async {
    final showName = (widget.enrichedShow.rawShowData['name'] ?? 'this show')
        .toString();
    final showId = widget.enrichedShow.rawShowData['id'] as int;

    if (!mounted || _isMarkingAsWatched) return;

    final confirmed = await AppConfirmSheet.show(
      context,
      icon: Icons.stop_circle_outlined,
      title: 'Stop watching?',
      message:
          '"$showName" will be removed from your Shows tab. Your episode progress is saved.',
      confirmLabel: 'Stop watching',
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
            actionLabel: 'Undo',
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
    final String showTitle = show.rawShowData['name'] ?? 'Unknown';

    // A bundled poster (guest preview) wins over the TMDB paths. The slot is
    // upright, so the poster comes before the wide backdrop.
    final String rawPoster = show.rawShowData['posterPath']?.toString() ?? '';
    final String rawBackdrop =
        show.rawShowData['backdropPath']?.toString() ?? '';
    final String imagePath = rawPoster.isNotEmpty ? rawPoster : rawBackdrop;
    final imageUrl =
        show.rawShowData['posterAsset'] as String? ??
        (imagePath.isEmpty
            ? ''
            : AppConstants.tmdbImageUrl(imagePath, size: 'w500'));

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
            unawaited(_markAsWatched());
          }
        },
        const CustomSemanticsAction(label: 'Stop watching show'): () {
          _showStopWatchingSheet();
        },
      },
      child: TicketSwipe(
        canMark: !isWatched && !isDummy && !_isMarkingAsWatched,
        onMarkSwipeStart: _prepareNext,
        onMark: (tearTime) => unawaited(_markAsWatched(tearTime: tearTime)),
        onSwipeRight: _showStopWatchingSheet,
        rightLabel: 'Stop watching',
        rightIcon: Icons.stop_circle_outlined,
        builder: (context, swipe) => TicketCard(
          swipe: swipe,
          imageUrl: imageUrl,
          fallbackIcon: Icons.tv_outlined,
          title: showTitle,
          badgeLabel: isDummy ? null : badgeLabel,
          isTearing: _isMarkingAsWatched && !_isLoadingNext,
          isLoading: _isLoadingNext,
          lines: [
            TicketLine(show.episodeTitle.isNotEmpty ? show.episodeTitle : 'TBA'),
            if (!isWatched && (show.extraCount ?? '').isNotEmpty)
              TicketLine('${show.extraCount} more to watch', strong: true),
          ],
          stub: TicketStubFact.episode(
            show.episodeCode,
            action: Opacity(
              opacity: isDummy ? 0.0 : 1.0,
              // In the card's own shimmer the check is a plain circle.
              child: _isLoadingNext
                  ? const TicketCheckBone()
                  : Skeleton.ignore(
                      child: AnimatedCheckButton(
                        isWatched: isWatched || _isMarkingAsWatched,
                        isFinale: show.isSeasonFinale || show.isSeriesFinale,
                        size: 36.0,
                        onTap: () {
                          if (!isWatched && !isDummy && !_isMarkingAsWatched) {
                            _markAsWatched();
                          }
                        },
                      ),
                    ),
            ),
          ),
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
        ),
      ),
    );
  }
}
