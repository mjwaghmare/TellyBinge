import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formats.dart';
import '../../../../core/utils/username_helper.dart';
import '../../../../core/widgets/app_action_sheet.dart';
import '../../../../core/widgets/app_confirm_sheet.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/widgets/rolling_digit_text.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_cubit.dart';
import '../../../dashboard/presentation/cubit/tv_show_watchlist_state.dart';
import '../../../movies/presentation/cubit/movie_watchlist_cubit.dart';
import '../../../movies/presentation/cubit/movie_watchlist_state.dart';
import '../../domain/services/achievements_service.dart';
import '../cubit/achievements_cubit.dart';
import '../cubit/achievements_state.dart';
import '../cubit/profile_heatmap_cubit.dart';
import '../cubit/profile_heatmap_state.dart';
import '../utils/profile_stats.dart';
import '../widgets/profile_expiration_indicator.dart';
import '../widgets/profile_stats_widgets.dart';
import 'achievements_page.dart';
import 'notifications_page.dart';
import 'settings_page.dart';

/// Your stats, watch activity and achievements, opened from the Library
/// header. Notifications, settings and sign out live here too.
class ProfileOverviewPage extends StatefulWidget {
  const ProfileOverviewPage({super.key, this.onBrowseExplore});

  /// Takes the user to Explore, from an empty notifications list.
  final VoidCallback? onBrowseExplore;

  /// Carries the shell's [ProfileHeatmapCubit] onto the new route.
  static Route<void> route(BuildContext context, {VoidCallback? onBrowseExplore}) {
    final heatmap = context.read<ProfileHeatmapCubit>();
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ProfileHeatmapCubit>.value(
        value: heatmap,
        child: ProfileOverviewPage(onBrowseExplore: onBrowseExplore),
      ),
    );
  }

  @override
  State<ProfileOverviewPage> createState() => _ProfileOverviewPageState();
}

class _ProfileOverviewPageState extends State<ProfileOverviewPage> {
  DateTime _heatmapMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  int _heatmapPageIndex = 0;
  bool _isLocalLoading = false;
  Timer? _shimmerTimer;

  /// Replays the stat count-up animation; the page is fresh on every visit.
  static const int _profileVisitCount = 1;

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthCubit>().state;
    final user = authState is Authenticated ? authState.user : null;
    if (user != null) {
      context.read<ProfileHeatmapCubit>().loadMonthActivity(user.uid, _heatmapMonth);
    }
  }

  @override
  void dispose() {
    _shimmerTimer?.cancel();
    super.dispose();
  }

  void _browseExplore() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onBrowseExplore?.call();
  }

  void _showSettingsMenu() {
    AppHaptics.lightImpact();
    AppActionSheet.show(
      context,
      actions: [
        AppActionSheetAction(
          label: 'Settings',
          subtitle: 'Preferences, appearance and account',
          icon: Icons.settings_rounded,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage()));
          },
        ),
        AppActionSheetAction(
          label: 'Sign out',
          subtitle: 'Sign out of your PopVerse account',
          icon: Icons.logout_rounded,
          isDestructive: true,
          onTap: () => _showSignOutSheet(context),
        ),
      ],
    );
  }

  void _showSignOutSheet(BuildContext context) {
    AppHaptics.mediumImpact();
    AppConfirmSheet.show(
      context,
      icon: Icons.logout_rounded,
      title: 'Sign out?',
      message: 'Are you sure you want to sign out from your PopVerse account?',
      confirmLabel: 'Sign out',
    ).then((confirmed) async {
      if (confirmed && context.mounted) {
        final authCubit = context.read<AuthCubit>();
        await authCubit.signOut();
        if (context.mounted && authCubit.state is Unauthenticated) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is Authenticated ? authState.user : null;
    final displayName = (user?.displayName.isNotEmpty == true) ? user!.displayName : 'User';
    final username = generateUsername(displayName);

    final movieWatchlistState = context.watch<MovieWatchlistCubit>().state;
    final showWatchlistState = context.watch<TvShowWatchlistCubit>().state;
    final stats = computeProfileStats(movieWatchlistState, showWatchlistState);
    final rawMovies = movieWatchlistState is MovieWatchlistSuccess
        ? movieWatchlistState.movies
        : const <Map<String, dynamic>>[];
    final rawShows = showWatchlistState is TvShowWatchlistSuccess
        ? showWatchlistState.shows
        : const <Map<String, dynamic>>[];
    final watchedMoviesCount = rawMovies.where((m) => m['isWatched'] as bool? ?? false).length;
    final profileTag = _calculateProfileTag(
      watchedMoviesCount: stats.watchedMoviesCount,
      watchedShowsCount: stats.watchedShowsCount,
      totalEpisodesCount: stats.totalEpisodesCount,
      totalMovieMinutes: stats.totalMovieMinutes,
      totalShowMinutes: stats.totalShowMinutes,
      rawMovies: rawMovies,
      rawShows: rawShows,
    );

    AchievementsState? achievementsState;
    try {
      achievementsState = context.watch<AchievementsCubit>().state;
    } catch (_) {
      achievementsState = null;
    }
    final achievements = achievementsState is AchievementsLoaded
        ? achievementsState.achievements
        : AchievementsService.evaluate(movies: rawMovies, shows: rawShows);
    final unlockedAchievements = achievements.where((a) => a.isUnlocked).length;
    final totalAchievements = achievements.length;

    final totalMinutes = stats.totalShowMinutes + stats.totalMovieMinutes;
    final totalWatchHeadline = _formatHeroDuration(totalMinutes);
    final watchBreakdown =
        '${_formatShortDuration(stats.totalShowMinutes)} of shows · ${_formatShortDuration(stats.totalMovieMinutes)} of movies';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        leading: const AppBackButton(),
        titleSpacing: AppSpacing.xs,
        title: Text(
          'Profile',
          style: AppTextStyles.xl.copyWith(
            color: context.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          if (defaultTargetPlatform == TargetPlatform.iOS && (user?.isAdmin ?? false))
            const ProfileExpirationIndicator(),
          ValueListenableBuilder<bool>(
            valueListenable: NotificationService().hasUnreadNotifier,
            builder: (context, hasUnread, _) {
              return _CircleHeaderButton(
                tooltip: hasUnread ? 'Notifications, unread' : 'Notifications',
                icon: Icons.notifications_outlined,
                showDot: hasUnread,
                onPressed: () async {
                  unawaited(AppHaptics.lightImpact());
                  await NotificationService().markNotificationsAsRead();
                  if (context.mounted) {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationsPage(onBrowseExplore: _browseExplore),
                      ),
                    );
                  }
                },
              );
            },
          ),
          AppSpacing.gapW8,
          _CircleHeaderButton(
            tooltip: 'Menu',
            icon: Icons.more_horiz_rounded,
            onPressed: _showSettingsMenu,
          ),
          const SizedBox(width: AppSpacing.md),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xxl),
        children: [
          // Username & Rank row
          Row(
            children: [
              Expanded(
                child: Text(
                  username,
                  style: AppTextStyles.mdBold.copyWith(
                    color: context.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppSpacing.gapW8,
              Icon(profileTag.icon, size: 16, color: context.primary),
              const SizedBox(width: 6),
              Text(
                profileTag.label,
                style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
              ),
            ],
          ),
          AppSpacing.gapH16,

          // Hero "Time watched" card
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: context.palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Time watched',
                  style: AppTextStyles.smMedium.copyWith(color: context.textSecondary),
                ),
                AppSpacing.gapH4,
                Text(
                  totalWatchHeadline,
                  style: AppTextStyles.display.copyWith(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.0,
                    height: 1.1,
                    color: context.textPrimary,
                  ),
                ),
                AppSpacing.gapH4,
                Text(
                  watchBreakdown,
                  style: AppTextStyles.sm.copyWith(color: context.textSecondary),
                ),
              ],
            ),
          ),
          AppSpacing.gapH12,

          // 3-column stat cards row
          Row(
            children: [
              Expanded(
                child: _ProfileStatCard(
                  value: '${stats.totalEpisodesCount}',
                  label: 'Episodes',
                  sublabel: 'watched',
                  isSelected: _heatmapPageIndex == 0,
                  animationTrigger: _profileVisitCount,
                  onTap: () => _selectHeatmapPage(0),
                ),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: _ProfileStatCard(
                  value: '$watchedMoviesCount',
                  label: 'Movies',
                  sublabel: 'watched',
                  isSelected: _heatmapPageIndex == 1,
                  animationTrigger: _profileVisitCount,
                  onTap: () => _selectHeatmapPage(1),
                ),
              ),
              AppSpacing.gapW12,
              Expanded(
                child: _ProfileStatCard(
                  value: '$unlockedAchievements',
                  suffix: '/$totalAchievements',
                  label: 'Badges',
                  sublabel: 'unlocked',
                  animationTrigger: _profileVisitCount,
                  onTap: () {
                    AppHaptics.lightImpact();
                    Navigator.push(context, AchievementsPage.route());
                  },
                ),
              ),
            ],
          ),
          AppSpacing.gapH24,

          // Watch activity calendar (always visible)
          _buildHeatmapSection(
            context,
            user?.uid ?? '',
            username: username,
            rankTitle: profileTag.label,
          ),
        ],
      ),
    );
  }

  String _formatHeroDuration(int minutes) {
    if (minutes <= 0) return '0m';
    if (minutes >= 24 * 60) {
      final days = (minutes / (24 * 60)).round();
      return '$days ${days == 1 ? 'day' : 'days'}';
    }
    if (minutes >= 60) {
      final hours = (minutes / 60).round();
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    return '${minutes}m';
  }

  String _formatShortDuration(int minutes) {
    if (minutes <= 0) return '0m';
    final d = minutes ~/ (24 * 60);
    final h = (minutes % (24 * 60)) ~/ 60;
    final m = minutes % 60;
    if (d > 0) return h > 0 ? '${d}d ${h}h' : '${d}d';
    if (h > 0) return m > 0 ? '${h}h ${m}m' : '${h}h';
    return '${m}m';
  }

  ProfileTag _calculateProfileTag({
    required int watchedMoviesCount,
    required int watchedShowsCount,
    required int totalEpisodesCount,
    required int totalMovieMinutes,
    required int totalShowMinutes,
    required List<Map<String, dynamic>> rawMovies,
    required List<Map<String, dynamic>> rawShows,
  }) {
    // 1. On a Streak overrides other tags when user has an active qualifying streak (>= 3 days)
    final streak = _calculateViewingStreak(rawMovies, rawShows);
    if (streak >= 3) {
      return ProfileTag.onAStreak;
    }

    final totalTitles = watchedMoviesCount + watchedShowsCount;
    final totalMinutes = totalMovieMinutes + totalShowMinutes;

    // 4. Fresh Watcher used for new or low-activity users
    if (totalTitles < 5 && totalEpisodesCount < 10 && totalMinutes < 300) {
      return ProfileTag.freshWatcher;
    }

    // 2. Screen Veteran applies to highly experienced users
    if (totalTitles >= 60 || totalEpisodesCount >= 150 || totalMinutes >= 20 * 24 * 60) {
      return ProfileTag.screenVeteran;
    }

    // 3. Viewing balance between movies and TV shows
    final effectiveMovieWeight = watchedMoviesCount * 1.5 + (totalMovieMinutes / 60);
    final effectiveShowWeight = watchedShowsCount * 1.5 + totalEpisodesCount + (totalShowMinutes / 60);

    if (effectiveMovieWeight >= 2.0 * (effectiveShowWeight == 0 ? 1 : effectiveShowWeight)) {
      return ProfileTag.movieBuff;
    } else if (effectiveShowWeight >= 2.0 * (effectiveMovieWeight == 0 ? 1 : effectiveMovieWeight)) {
      return ProfileTag.seriesExplorer;
    } else {
      return ProfileTag.screenExplorer;
    }
  }

  int _calculateViewingStreak(List<Map<String, dynamic>> rawMovies, List<Map<String, dynamic>> rawShows) {
    final activeDates = <DateTime>{};

    for (final movie in rawMovies) {
      final isWatched = movie['isWatched'] as bool? ?? false;
      if (!isWatched) continue;
      final dateStr = movie['watchedAt'] as String? ?? movie['addedAt'] as String?;
      if (dateStr != null && dateStr.isNotEmpty) {
        final dt = DateTime.tryParse(dateStr);
        if (dt != null) {
          activeDates.add(DateTime(dt.year, dt.month, dt.day));
        }
      }
    }

    for (final show in rawShows) {
      final watchedEps = show['watchedEpisodes'] as List?;
      if (watchedEps == null || watchedEps.isEmpty) continue;
      final dateStr = show['watchedAt'] as String? ?? show['addedAt'] as String?;
      if (dateStr != null && dateStr.isNotEmpty) {
        final dt = DateTime.tryParse(dateStr);
        if (dt != null) {
          activeDates.add(DateTime(dt.year, dt.month, dt.day));
        }
      }
    }

    if (activeDates.isEmpty) return 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    DateTime checkDate;
    if (activeDates.contains(today)) {
      checkDate = today;
    } else if (activeDates.contains(yesterday)) {
      checkDate = yesterday;
    } else {
      return 0;
    }

    int streak = 0;
    while (activeDates.contains(checkDate)) {
      streak++;
      checkDate = DateTime(checkDate.year, checkDate.month, checkDate.day - 1);
    }

    return streak;
  }

  Widget _buildHeatmapSection(
    BuildContext context,
    String uid, {
    required String username,
    required String rankTitle,
  }) {
    return BlocBuilder<ProfileHeatmapCubit, ProfileHeatmapState>(
      builder: (context, state) {
        if (state is ProfileHeatmapError) {
          return AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Couldn\'t load activity',
            body: 'Your watch history heatmap didn\'t come through.',
            primaryLabel: 'Try again',
            onPrimary: () => context.read<ProfileHeatmapCubit>().loadMonthActivity(uid, _heatmapMonth),
            compact: true,
          );
        }

        DateTime currentMonth = _heatmapMonth;
        Map<DateTime, int> tvCounts = const {};
        Map<DateTime, int> movieCounts = const {};
        bool isLoading = state is ProfileHeatmapLoading;

        if (state is ProfileHeatmapLoaded) {
          currentMonth = state.selectedMonth;
          tvCounts = state.tvCounts;
          movieCounts = state.movieCounts;
        }

        final int totalSlots = HeatmapMonthPage.totalSlots(currentMonth);
        final showShimmer = isLoading || _isLocalLoading;
        final hasPrevious = !_isSignUpMonthOrPast(currentMonth);
        final hasNext = !_isCurrentMonthOrFuture(currentMonth);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Watch activity',
                    style: AppTextStyles.lg.copyWith(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (hasPrevious)
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: isLoading ? null : () => _showHeatmapMonth(uid, currentMonth, -1),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: context.textPrimary,
                    ),
                  ),
                AppSpacing.gapW4,
                Text(
                  DateFormats.monthYear(currentMonth),
                  style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                ),
                if (hasNext) ...[
                  AppSpacing.gapW4,
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: isLoading ? null : () => _showHeatmapMonth(uid, currentMonth, 1),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: context.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
            AppSpacing.gapH12,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _heatmapPageIndex != 0 ? 'MOVIES WATCHED' : 'EPISODES WATCHED',
                  style: AppTextStyles.xxs.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.palette.textMuted,
                    letterSpacing: 0.8,
                  ),
                ),
                const HeatmapLegend(),
              ],
            ),
            AppSpacing.gapH8,
            HeatmapMonthPage(
              month: currentMonth,
              counts: _heatmapPageIndex == 0 ? tvCounts : movieCounts,
              isMovies: _heatmapPageIndex != 0,
              showCaption: false,
              loading: showShimmer ? _RippleShimmerGrid(totalSlots: totalSlots) : null,
            ),
          ],
        );
      },
    );
  }

  /// Moves the calendar [step] months from [from].
  void _showHeatmapMonth(String uid, DateTime from, int step) {
    AppHaptics.lightImpact();
    final month = DateTime(from.year, from.month + step);
    setState(() => _heatmapMonth = month);
    context.read<ProfileHeatmapCubit>().loadMonthActivity(uid, month);
  }

  bool _isCurrentMonthOrFuture(DateTime month) {
    final now = DateTime.now();
    final limit = DateTime(now.year, now.month, 1);
    return month.isAtSameMomentAs(limit) || month.isAfter(limit);
  }

  bool _isSignUpMonthOrPast(DateTime month) {
    final user = FirebaseAuth.instance.currentUser;
    final creationTime = user?.metadata.creationTime;
    if (creationTime == null) return true;

    final limit = DateTime(creationTime.year, creationTime.month, 1);
    return month.isAtSameMomentAs(limit) || month.isBefore(limit);
  }

  void _selectHeatmapPage(int targetPage) {
    if (_heatmapPageIndex == targetPage) return;
    setState(() {
      _heatmapPageIndex = targetPage;
      _isLocalLoading = true;
    });
    _shimmerTimer?.cancel();
    _shimmerTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isLocalLoading = false;
        });
      }
    });
    AppHaptics.selectionClick();
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.showDot = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool showDot;

  static const double _size = 40;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: _size, height: _size),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: _size,
            height: _size,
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
              child: Semantics(
                label: 'Unread',
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 1.5),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileStatCard extends StatelessWidget {
  const _ProfileStatCard({
    required this.value,
    required this.label,
    required this.sublabel,
    required this.onTap,
    this.suffix,
    this.isSelected = false,
    this.animationTrigger = 0,
  });

  final String value;
  final String? suffix;
  final String label;
  final String sublabel;
  final VoidCallback onTap;
  final bool isSelected;
  final int animationTrigger;

  @override
  Widget build(BuildContext context) {
    final parsed = int.tryParse(value);
    final valueStyle = AppTextStyles.xl.withTabularFigures().copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: context.textPrimary,
    );
    final displayText = suffix == null ? value : '$value$suffix';

    return Material(
      color: context.palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: isSelected ? context.textPrimary : context.palette.border,
          width: isSelected ? 1.4 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: parsed != null && animationTrigger > 0
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          RollingDigitText(
                            value: parsed,
                            animationTrigger: animationTrigger,
                            animateInitial: true,
                            style: valueStyle,
                          ),
                          if (suffix != null) Text(suffix!, style: valueStyle),
                        ],
                      )
                    : Text(displayText, style: valueStyle),
              ),
              AppSpacing.gapH4,
              Text(
                label,
                style: AppTextStyles.xsBold.copyWith(color: context.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: AppTextStyles.xs.copyWith(color: context.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RippleShimmerGrid extends StatefulWidget {
  final int totalSlots;
  const _RippleShimmerGrid({required this.totalSlots});

  @override
  State<_RippleShimmerGrid> createState() => _RippleShimmerGridState();
}

class _RippleShimmerGridState extends State<_RippleShimmerGrid> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1.85,
      ),
      itemCount: widget.totalSlots,
      itemBuilder: (context, index) {
        final row = index ~/ 7;
        final col = index % 7;
        final distance = (row + col) / 12.0;

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final progress = _controller.value;
            final phase = (progress - distance) * 2 * pi;
            final wave = (cos(phase) + 1.0) / 2.0;

            final scale = 1.0 + (0.08 * wave);
            final translateY = -2.0 * wave;

            final transform = Matrix4.translationValues(0.0, translateY, 0.0)
              ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0));

            final Color cellColor = isLight
                ? Color.lerp(AppColors.heatmapEmptyLight, AppColors.borderLight, wave)!
                : Color.lerp(AppColors.heatmapEmptyDark, AppColors.borderDark, wave)!;

            return Transform(
              transform: transform,
              alignment: Alignment.center,
              child: Container(
                decoration: BoxDecoration(
                  color: cellColor,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  boxShadow: wave > 0.15
                      ? [
                          BoxShadow(
                            color: isLight
                                ? Colors.black.withValues(alpha: 0.05 * wave)
                                : Colors.black.withValues(alpha: 0.35 * wave),
                            blurRadius: 3.0 * wave,
                            offset: Offset(0, 1.5 * wave),
                          ),
                        ]
                      : null,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

enum ProfileTag {
  freshWatcher(icon: Icons.eco_rounded, label: 'Fresh Watcher'),
  movieBuff(icon: Icons.movie_outlined, label: 'Movie Buff'),
  seriesExplorer(icon: Icons.tv_rounded, label: 'Series Explorer'),
  screenExplorer(icon: Icons.local_movies_outlined, label: 'Screen Explorer'),
  onAStreak(icon: Icons.local_fire_department_rounded, label: 'On a Streak'),
  screenVeteran(icon: Icons.emoji_events_outlined, label: 'Screen Veteran');

  final IconData icon;
  final String label;

  const ProfileTag({required this.icon, required this.label});
}
