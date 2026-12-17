import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../../../features/auth/presentation/cubit/auth_state.dart';
import '../../domain/models/watch_history_item.dart';
import '../../../../core/widgets/animated_check_button.dart';
import '../cubit/tv_show_watchlist_cubit.dart';
import '../cubit/watch_history_cubit.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/ticket_card.dart';

class WatchedEpisodeCard extends StatefulWidget {
  final WatchHistoryItem item;

  const WatchedEpisodeCard({super.key, required this.item});

  @override
  State<WatchedEpisodeCard> createState() => _WatchedEpisodeCardState();
}

class _WatchedEpisodeCardState extends State<WatchedEpisodeCard> {
  /// Hides the card and shows an UNDO snackbar; the episode is only marked
  /// unwatched once the undo window passes (see [WatchHistoryCubit]).
  void _handleUnwatch() {
    final authState = context.read<AuthCubit>().state;
    if (authState is! Authenticated) return;

    unawaited(AppHaptics.lightImpact());
    final item = widget.item;
    final historyCubit = context.read<WatchHistoryCubit>();
    final watchlistCubit = context.read<TvShowWatchlistCubit>();
    final uid = authState.user.uid;

    // Grab the messenger before staging: staging removes this card.
    AppSnackbar.showWithAction(
      context,
      message: '${item.showName} ${item.displayCode} marked unwatched',
      actionLabel: 'Undo',
      onAction: () {
        AppHaptics.lightImpact();
        historyCubit.cancelPendingUnwatch(item.id);
      },
      onDismissed: () => historyCubit.commitPendingUnwatch(item.id),
    );
    historyCubit.stageUnwatch(
      item,
      delay: AppSnackbar.undoCommitDelay(context),
      commit: () => watchlistCubit.toggleEpisodeWatched(
        uid: uid,
        showId: item.showId,
        episodeKey: item.episodeKey,
        isWatched: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final posterPath = item.showPoster ?? '';

    return TicketCard(
      imageUrl: posterPath.isEmpty
          ? ''
          : AppConstants.tmdbImageUrl(posterPath, size: 'w342'),
      fallbackIcon: Icons.tv_outlined,
      dimPoster: true,
      title: item.showName.isNotEmpty ? item.showName : 'Unknown',
      lines: [
        TicketLine(item.episodeTitle.isNotEmpty ? item.episodeTitle : 'TBA'),
      ],
      stub: TicketStubFact.episode(
        item.displayCode,
        action: AnimatedCheckButton(
          isWatched: true,
          size: 36.0,
          onTap: _handleUnwatch,
        ),
      ),
    );
  }
}
