import 'dart:async';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_confirm_sheet.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import '../../../explore/presentation/pages/movie_details_page.dart';
import '../../../movies/presentation/cubit/movie_watchlist_cubit.dart';
import '../../../movies/presentation/cubit/movie_watchlist_state.dart';
import '../../../show_details/presentation/pages/show_details_page.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/notification_alerts.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/theme/app_radius.dart';

/// Clean Notification Model supporting poster, title, episode code, and deep link
class CleanNotificationItem {
  final String id;
  final String title;
  final String? episodeSubtitle;
  final String? posterPath;
  final String? payload;
  final DateTime timestamp;
  final bool isRead;
  final bool isMovie;

  const CleanNotificationItem({
    required this.id,
    required this.title,
    this.episodeSubtitle,
    this.posterPath,
    this.payload,
    required this.timestamp,
    this.isRead = false,
    this.isMovie = false,
  });

  CleanNotificationItem copyWith({
    String? id,
    String? title,
    String? episodeSubtitle,
    String? posterPath,
    String? payload,
    DateTime? timestamp,
    bool? isRead,
    bool? isMovie,
  }) {
    return CleanNotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      episodeSubtitle: episodeSubtitle ?? this.episodeSubtitle,
      posterPath: posterPath ?? this.posterPath,
      payload: payload ?? this.payload,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      isMovie: isMovie ?? this.isMovie,
    );
  }
}

class SarcasticEmptyState {
  final IconData icon;
  final String title;
  final String subtitle;

  const SarcasticEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

class NotificationsPage extends StatefulWidget {
  final VoidCallback? onBrowseExplore;

  const NotificationsPage({super.key, this.onBrowseExplore});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<CleanNotificationItem> _notifications = [];
  bool _isLoading = true;
  String? _errorMessage;
  late SarcasticEmptyState _emptyState;

  static const List<SarcasticEmptyState> _emptyStates = [
    SarcasticEmptyState(
      icon: Icons.notifications_none_rounded,
      title: 'All quiet for now',
      subtitle:
          'No episode or premiere alerts yet. Either your shows are between seasons or your watchlist is waiting.',
    ),
    SarcasticEmptyState(
      icon: Icons.local_movies_outlined,
      title: 'Nothing on the schedule',
      subtitle:
          'Add a few airing shows or upcoming movies and we\'ll ping you right before they drop.',
    ),
    SarcasticEmptyState(
      icon: Icons.tv_off_rounded,
      title: 'Total radio silence',
      subtitle:
          'No new episodes, no premieres, zero cliffhangers. A rare night to catch up on your backlog.',
    ),
    SarcasticEmptyState(
      icon: Icons.weekend_outlined,
      title: 'Suspiciously peaceful',
      subtitle:
          'Nothing airing tonight to ruin your sleep schedule. Enjoy the quiet while it lasts.',
    ),
    SarcasticEmptyState(
      icon: Icons.live_tv_rounded,
      title: 'Tray is clear',
      subtitle:
          'No upcoming drops on your radar. Explore something new to keep the queue moving.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _emptyState = _emptyStates[Random().nextInt(_emptyStates.length)];
    _fetchReceivedNotifications();
  }

  Future<void> _fetchReceivedNotifications({bool isRefresh = false}) async {
    // Read in-memory watchlist data before async call to populate real posters
    final tvState = context.read<TvShowWatchlistCubit>().state;
    final movieState = context.read<MovieWatchlistCubit>().state;
    final showsList = tvState is TvShowWatchlistSuccess
        ? tvState.shows
        : <Map<String, dynamic>>[];
    final moviesList = movieState is MovieWatchlistSuccess
        ? movieState.movies
        : <Map<String, dynamic>>[];

    setState(() {
      if (!isRefresh) {
        _isLoading = true;
      }
      _errorMessage = null;
    });

    try {
      final rawItems = await NotificationService().getReceivedNotifications();
      final List<CleanNotificationItem> mapped = [];

      // Map real notifications
      for (final raw in rawItems) {
        final payload = raw.payload;
        String? posterPath;
        bool isMovie = false;
        String? episodeSubtitle;

        if (payload != null) {
          final parsed = _parsePayload(payload);
          if (parsed.movieId != null) {
            isMovie = true;
            final movie = moviesList.firstWhere((m) {
              final mId =
                  (m['id'] as num?)?.toInt() ??
                  int.tryParse(m['id']?.toString() ?? '');
              return mId == parsed.movieId;
            }, orElse: () => <String, dynamic>{});
            posterPath = movie['posterPath'] as String?;
          } else if (parsed.showId != null) {
            final show = showsList.firstWhere((s) {
              final sId =
                  (s['id'] as num?)?.toInt() ??
                  int.tryParse(s['id']?.toString() ?? '');
              return sId == parsed.showId;
            }, orElse: () => <String, dynamic>{});
            posterPath = show['posterPath'] as String?;
          }
        }

        DateTime dt;
        try {
          dt = DateTime.parse(raw.timestamp);
        } catch (_) {
          dt = DateTime.now();
        }

        // Clean leading emojis from title and keep only the media name in title
        String cleanTitle = raw.title
            .replaceAll(RegExp(r'^[^\w\s]+'), '')
            .trim();
        if (cleanTitle.isEmpty) cleanTitle = raw.title;

        String? titleEpisodeCode;
        if (!isMovie) {
          final epTitleMatch = RegExp(
            r'\s*[·•\-]\s*S(\d+)[E\s\|]+(\d+)\s*$',
            caseSensitive: false,
          ).firstMatch(cleanTitle);
          if (epTitleMatch != null) {
            titleEpisodeCode = _formatEpisodeCode(epTitleMatch);
            final stripped = cleanTitle
                .substring(0, epTitleMatch.start)
                .trim();
            if (stripped.isNotEmpty) {
              cleanTitle = stripped;
            }
          }
        }

        episodeSubtitle = _formatNotificationSubtitle(
          rawBody: raw.body,
          isMovie: isMovie,
          fallbackEpisodeCode: titleEpisodeCode,
        );

        mapped.add(
          CleanNotificationItem(
            id: raw.id,
            title: cleanTitle,
            episodeSubtitle: episodeSubtitle,
            posterPath: posterPath,
            payload: payload,
            timestamp: dt,
            isRead: false,
            isMovie: isMovie,
          ),
        );
      }

      // Sort newest first
      mapped.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      if (mounted) {
        setState(() {
          _notifications = mapped;
          _isLoading = false;
          _errorMessage = null;
        });
      }

      try {
        await NotificationService().markNotificationsAsRead();
      } catch (e) {
        debugPrint('Failed to mark notifications as read: $e');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load notifications. Please try again.';
        });
      }
    }
  }

  Future<void> _clearAllNotifications() async {
    final confirmed = await AppConfirmSheet.show(
      context,
      icon: Icons.delete_sweep_rounded,
      title: 'Clear all notifications?',
      message: 'This will remove all alerts from your notification center.',
      confirmLabel: 'Clear all',
    );
    if (!mounted) return;

    if (confirmed) {
      unawaited(AppHaptics.mediumImpact());
      final previousNotifications = List<CleanNotificationItem>.from(
        _notifications,
      );
      setState(() {
        _notifications.clear();
        _errorMessage = null;
      });
      try {
        await NotificationService().clearAllUserNotifications();
      } catch (e) {
        if (mounted) {
          setState(() {
            _notifications = previousNotifications;
            _errorMessage = 'Failed to clear notifications. Please try again.';
          });
        }
      }
    }
  }

  static String _formatEpisodeCode(RegExpMatch match) {
    final sNum = match.group(1)?.padLeft(2, '0');
    final eNum = match.group(2)?.padLeft(2, '0');
    return 'S$sNum | E$eNum';
  }

  /// Formats a concise notification subtitle with episode code (if any) and
  /// primary timing/status clause without duplicating details in the title.
  static String? _formatNotificationSubtitle({
    required String rawBody,
    required bool isMovie,
    String? fallbackEpisodeCode,
  }) {
    final trimmed = rawBody.trim();
    if (trimmed.isEmpty) {
      if (isMovie) return 'Movie release alert';
      return fallbackEpisodeCode;
    }

    // Keep only the concise primary clause (drop secondary tagline sentence).
    String concise(String text) {
      final dotIdx = text.indexOf('.');
      final first = dotIdx > 0 ? text.substring(0, dotIdx).trim() : text.trim();
      if (first.isEmpty) return '';
      return '${first[0].toUpperCase()}${first.substring(1)}';
    }

    if (isMovie) {
      final result = concise(trimmed);
      return result.isEmpty ? 'Movie release alert' : result;
    }

    final epRegex = RegExp(r'S(\d+)[E\s\|]+(\d+)', caseSensitive: false);
    final epMatch = epRegex.firstMatch(trimmed);
    final String? episodeCode;
    final String rest;

    if (epMatch != null) {
      episodeCode = _formatEpisodeCode(epMatch);
      rest = concise(trimmed.substring(epMatch.end));
    } else {
      episodeCode = fallbackEpisodeCode;
      rest = concise(trimmed);
    }

    if (episodeCode != null) {
      return rest.isNotEmpty ? '$episodeCode · $rest' : episodeCode;
    }
    return rest.isEmpty ? null : rest;
  }

  void _onNotificationTap(CleanNotificationItem item) {
    AppHaptics.lightImpact();

    // Mark as read locally
    setState(() {
      final index = _notifications.indexWhere((n) => n.id == item.id);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
      }
    });

    final payload = item.payload;
    if (payload != null && payload.isNotEmpty) {
      final parsed = _parsePayload(payload);
      final showId = parsed.showId;
      final movieId = parsed.movieId;

      if (showId != null) {
        // Resolve show title from watchlist if available
        String showTitle = item.title;
        final tvState = context.read<TvShowWatchlistCubit>().state;
        if (tvState is TvShowWatchlistSuccess) {
          final show = tvState.shows.firstWhere((s) {
            final sId =
                (s['id'] as num?)?.toInt() ??
                int.tryParse(s['id']?.toString() ?? '');
            return sId == showId;
          }, orElse: () => <String, dynamic>{});
          if (show['name'] is String && (show['name'] as String).isNotEmpty) {
            showTitle = show['name'] as String;
          }
        }

        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (_) => ShowDetailsPage(
              mediaId: showId,
              mediaType: 'tv',
              title: showTitle,
              initialTabIndex: 0,
            ),
          ),
        );
        return;
      }

      if (movieId != null) {
        // Resolve movie title from watchlist if available
        String movieTitle = item.title;
        final movieState = context.read<MovieWatchlistCubit>().state;
        if (movieState is MovieWatchlistSuccess) {
          final movie = movieState.movies.firstWhere((m) {
            final mId =
                (m['id'] as num?)?.toInt() ??
                int.tryParse(m['id']?.toString() ?? '');
            return mId == movieId;
          }, orElse: () => <String, dynamic>{});
          if (movie['title'] is String &&
              (movie['title'] as String).isNotEmpty) {
            movieTitle = movie['title'] as String;
          }
        }

        Navigator.push(
          context,
          CupertinoPageRoute(
            builder: (_) => MovieDetailsPage(
              movieId: movieId,
              title: movieTitle,
              posterPath: item.posterPath,
            ),
          ),
        );
        return;
      }

      NotificationService().onNotificationTap?.call(payload);
    }
  }

  static ({int? showId, int? movieId}) _parsePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      return (showId: null, movieId: null);
    }

    final trimmed = payload.trim();
    int? showId;
    int? movieId;

    if (trimmed.startsWith('popverse://show/') ||
        trimmed.startsWith('popverse:///show/') ||
        trimmed.startsWith('tvtimeapp://show/') ||
        trimmed.startsWith('tvtimeapp:///show/')) {
      final idStr = trimmed.replaceFirst(
        RegExp(
          r'^popverse:\/\/\/show\/|^popverse:\/\/show\/|^tvtimeapp:\/\/\/show\/|^tvtimeapp:\/\/show\/',
        ),
        '',
      );
      showId = int.tryParse(idStr);
    } else if (trimmed.startsWith('popverse://movie/') ||
        trimmed.startsWith('popverse:///movie/') ||
        trimmed.startsWith('tvtimeapp://movie/') ||
        trimmed.startsWith('tvtimeapp:///movie/')) {
      final idStr = trimmed.replaceFirst(
        RegExp(
          r'^popverse:\/\/\/movie\/|^popverse:\/\/movie\/|^tvtimeapp:\/\/\/movie\/|^tvtimeapp:\/\/movie\/',
        ),
        '',
      );
      movieId = int.tryParse(idStr);
    } else {
      // Fallback URI parsing for any custom scheme variations
      final uri = Uri.tryParse(trimmed);
      if (uri != null) {
        if (uri.host == 'show' ||
            uri.pathSegments.contains('show') ||
            uri.path.contains('show')) {
          final seg = uri.pathSegments.isNotEmpty
              ? uri.pathSegments.last
              : uri.path.replaceAll(RegExp(r'[^\d]'), '');
          showId = int.tryParse(seg);
        } else if (uri.host == 'movie' ||
            uri.pathSegments.contains('movie') ||
            uri.path.contains('movie')) {
          final seg = uri.pathSegments.isNotEmpty
              ? uri.pathSegments.last
              : uri.path.replaceAll(RegExp(r'[^\d]'), '');
          movieId = int.tryParse(seg);
        }
      }
    }

    return (showId: showId, movieId: movieId);
  }

  Map<String, List<CleanNotificationItem>> _groupNotificationsByTimeline(
    List<CleanNotificationItem> items,
  ) {
    final Map<String, List<CleanNotificationItem>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final thisWeek = today.subtract(const Duration(days: 7));

    for (final item in items) {
      final itemDate = DateTime(
        item.timestamp.year,
        item.timestamp.month,
        item.timestamp.day,
      );

      String sectionKey;
      if (itemDate.isAtSameMomentAs(today)) {
        sectionKey = 'TODAY';
      } else if (itemDate.isAtSameMomentAs(yesterday)) {
        sectionKey = 'YESTERDAY';
      } else if (itemDate.isAfter(thisWeek)) {
        sectionKey = 'THIS WEEK';
      } else {
        sectionKey = 'EARLIER';
      }

      grouped.putIfAbsent(sectionKey, () => []).add(item);
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final isLight = context.isLight;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Navigator.canPop(context)
            ? const AppBackButton()
            : null,
        title: Text(
          'Notifications',
          style: AppTextStyles.xl.copyWith(
            color: context.textPrimary,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: false,
        actions: [
          if (_notifications.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: TextButton.icon(
                onPressed: _clearAllNotifications,
                icon: Icon(
                  Icons.delete_sweep_outlined,
                  size: 18,
                  color: context.primary,
                ),
                label: Text(
                  'Clear all',
                  style: AppTextStyles.smBold.copyWith(
                    color: context.primary,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: context.primary,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                ),
              ),
            ),
        ],
      ),
      body: _buildBody(isLight),
    );
  }

  Widget _buildBody(bool isLight) {
    if (_isLoading) {
      return Skeletonizer(
        enabled: true,
        child: ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          separatorBuilder: (_, _) => AppSpacing.gapH12,
          itemBuilder: (_, _) => Container(
            height: 72,
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator.adaptive(
      onRefresh: () => _fetchReceivedNotifications(isRefresh: true),
      color: context.primary,
      child: _errorMessage != null
          ? _buildErrorState()
          : _notifications.isEmpty
          ? _buildEmptyState()
          : _buildGroupedListView(_notifications, isLight),
    );
  }

  /// Asks for permission, or opens the phone's settings once it has refused.
  Future<void> _fixAlerts() async {
    final settings = context.read<SettingsCubit>();
    if (settings.state.notificationsBlocked) {
      await openPhoneNotificationSettings(context);
      return;
    }
    await turnOnAlerts(context);
    if (mounted && settings.state.alertsOn) {
      AppSnackbar.showSuccess(context, 'Notifications are on');
    }
  }

  Widget _buildGroupedListView(
    List<CleanNotificationItem> items,
    bool isLight,
  ) {
    final grouped = _groupNotificationsByTimeline(items);
    final settings = context.watch<SettingsCubit>().state;
    final bannerCount = settings.alertsOn ? 0 : 1;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.bottomTabPadding,
      ),
      itemCount: grouped.keys.length + bannerCount,
      itemBuilder: (context, index) {
        if (index < bannerCount) {
          return NotificationAlertsBanner(
            isBlocked: settings.notificationsBlocked,
            onPressed: _fixAlerts,
          );
        }
        final sectionIndex = index - bannerCount;
        final sectionKey = grouped.keys.elementAt(sectionIndex);
        final sectionItems = grouped[sectionKey]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Section Header
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xxs, top: AppSpacing.md, bottom: AppSpacing.xs),
              child: Text(
                sectionKey,
                style: AppTextStyles.xsMedium.copyWith(
                  color: context.palette.textMuted,
                  letterSpacing: 0.8,
                ),
              ),
            ),

            // Section Cards
            ...sectionItems.map(
              (item) => _buildNotificationCard(item, isLight),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotificationCard(CleanNotificationItem item, bool isLight) {
    final String? posterFullUrl =
        item.posterPath != null && item.posterPath!.isNotEmpty
            ? AppConstants.tmdbImageUrl(item.posterPath!, size: 'w342')
            : null;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onNotificationTap(item),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: !item.isRead
                    ? context.primary.withValues(alpha: 0.25)
                    : (isLight
                          ? AppColors.borderLight
                          : Colors.white.withValues(alpha: 0.04)),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isLight ? 0.02 : 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Compact Poster Thumbnail
                _buildPosterThumbnail(posterFullUrl, item.isMovie, isLight),
                const SizedBox(width: 12),

                // Notification Content: Title & Show Episode
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.smBold.copyWith(
                          color: context.textPrimary,
                        ),
                      ),

                      // Subtitle (episode & timing / movie alert) if present
                      if (item.episodeSubtitle != null &&
                          item.episodeSubtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          item.episodeSubtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.xs.copyWith(
                            color: context.textSecondary,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!item.isRead) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: context.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: context.primary,
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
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

  Widget _buildPosterThumbnail(String? posterUrl, bool isMovie, bool isLight) {
    const double width = 44;
    const double height = 54;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        width: width,
        height: height,
        color: context.palette.border,
        child: posterUrl != null
            ? CachedNetworkImage(
                imageUrl: posterUrl,
                fit: BoxFit.cover,
                memCacheWidth: 132,
                placeholder: (context, url) => Container(
                  color: context.palette.border,
                ),
                errorWidget: (context, url, error) =>
                    _buildPosterFallback(isMovie),
              )
            : _buildPosterFallback(isMovie),
      ),
    );
  }

  Widget _buildPosterFallback(bool isMovie) {
    return Center(
      child: Icon(
        isMovie ? Icons.movie_creation_outlined : Icons.live_tv_rounded,
        color: context.textTertiary,
        size: 20,
      ),
    );
  }

  Widget _buildEmptyState() {
    final settings = context.watch<SettingsCubit>().state;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        if (!settings.alertsOn)
          AppEmptyState(
            icon: Icons.notifications_off_outlined,
            title: settings.notificationsBlocked
                ? NotificationAlertsText.blockedTitle
                : NotificationAlertsText.offTitle,
            body: settings.notificationsBlocked
                ? 'Allow notifications for PopVerse in your phone settings to hear about new episodes and movies.'
                : 'Turn them on to hear about new episodes and movies before they come out.',
            primaryLabel: settings.notificationsBlocked
                ? NotificationAlertsText.openPhoneSettings
                : NotificationAlertsText.turnOn,
            onPrimary: _fixAlerts,
          )
        else
          AppEmptyState(
            icon: _emptyState.icon,
            title: _emptyState.title,
            body: _emptyState.subtitle,
            primaryLabel: widget.onBrowseExplore != null
                ? 'Explore titles'
                : null,
            onPrimary: widget.onBrowseExplore != null
                ? () {
                    AppHaptics.lightImpact();
                    widget.onBrowseExplore!();
                  }
                : null,
          ),
      ],
    );
  }

  Widget _buildErrorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 54.0,
                color: AppColors.error,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Could not load notifications',
                textAlign: TextAlign.center,
                style: AppTextStyles.lg.copyWith(
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTextStyles.xs.copyWith(
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: _fetchReceivedNotifications,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.primary,
                  foregroundColor: context.onPrimary,
                  elevation: 0,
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
          ),
        ),
      ],
    );
  }
}
