import 'package:flutter/material.dart';
import '../models/achievement.dart';

/// Evaluates all achievements from the user's movie and TV show data.
///
/// All computation is synchronous and derived directly from the in-memory
/// watchlist states — no additional network or Firestore calls required.
class AchievementsService {
  AchievementsService._();

  /// Evaluate every achievement against the provided user data.
  static List<Achievement> evaluate({
    required List<Map<String, dynamic>> movies,
    required List<Map<String, dynamic>> shows,
  }) {
    // Pre-compute shared stats.
    final watchedMovies = movies.where((m) => m['isWatched'] == true).toList();
    final watchedMoviesCount = watchedMovies.length;
    final totalEpisodes = shows.fold<int>(
      0,
      (sum, s) => sum + (Set<dynamic>.from(s['watchedEpisodes'] ?? [])).length,
    );
    final totalMovieMinutes = watchedMovies.fold<int>(0, (sum, m) {
      final runtime =
          (m['runtime'] as num?)?.toInt() ??
          int.tryParse(m['runtime']?.toString() ?? '') ??
          0;
      return sum + runtime;
    });
    // Rough average of 42 min per TV episode.
    final totalShowMinutes = totalEpisodes * 42;
    final totalMinutes = totalMovieMinutes + totalShowMinutes;
    final totalDays = totalMinutes / (24 * 60);

    final watchedShows = shows.where((s) {
      final eps = s['watchedEpisodes'];
      final isCompleted = s['category'] == 'COMPLETED';
      return (eps is Iterable && eps.isNotEmpty) || isCompleted;
    }).toList();

    // Genre helpers.
    final allGenres = _extractAllGenreCounts(watchedMovies, watchedShows);
    final uniqueGenreCount = allGenres.keys.length;

    // History-based helpers.
    final hasNightOwl = _hasTimeRange(watchedMovies, watchedShows, 1, 0, 4, 30);
    final hasEarlyBird = _hasTimeRange(
      watchedMovies,
      watchedShows,
      4,
      30,
      7,
      30,
    );
    final marathonDayEpisodes = _maxEpisodesInSingleDay(shows);
    final weekendStats = _weekendStats(watchedMovies, watchedShows);
    final completedSeriesCount = _completedSeriesCount(shows);
    final streakDays = _longestStreak(watchedMovies, watchedShows);
    final comebackDays = _longestInactivityGap(watchedMovies, watchedShows);
    final hasClassicMovie = _hasClassicMovie(watchedMovies);
    final doubleFeatureDay = _doubleFeatureDayCount(watchedMovies);

    return [
      // ── 1. WATCH VOLUME ──
      Achievement(
        id: 'first_step',
        title: 'First Step',
        description: 'Log your very first Movie or TV Episode',
        category: AchievementCategory.volume,
        icon: Icons.rocket_launch_rounded,
        assetPath: 'assets/awards/first_step.webp',
        currentValue: (watchedMoviesCount + totalEpisodes) >= 1 ? 1 : 0,
        targetValue: 1,
        isUnlocked: (watchedMoviesCount + totalEpisodes) >= 1,
      ),
      _multi(
        baseId: 'movie_buff',
        title: 'Movie Buff',
        description: 'Watch movies to earn higher tiers',
        category: AchievementCategory.volume,
        icon: Icons.movie_creation_rounded,
        assetPath: 'assets/awards/movie_buff.webp',
        current: watchedMoviesCount,
        tiers: const {
          AchievementTier.bronze: 25,
          AchievementTier.silver: 100,
          AchievementTier.gold: 250,
          AchievementTier.diamond: 500,
        },
      ),
      _multi(
        baseId: 'binge_master',
        title: 'Binge Master',
        description: 'Watch TV episodes to climb tiers',
        category: AchievementCategory.volume,
        icon: Icons.live_tv_rounded,
        assetPath: 'assets/awards/binge_master.webp',
        current: totalEpisodes,
        tiers: const {
          AchievementTier.bronze: 50,
          AchievementTier.silver: 250,
          AchievementTier.gold: 1000,
          AchievementTier.diamond: 2500,
        },
      ),
      _multi(
        baseId: 'time_lord',
        title: 'Time Lord',
        description: 'Accumulate total watch time',
        category: AchievementCategory.volume,
        icon: Icons.schedule_rounded,
        assetPath: 'assets/awards/time_lord.webp',
        current: totalDays.floor(),
        tiers: const {
          AchievementTier.bronze: 1, // 1 day
          AchievementTier.silver: 7,
          AchievementTier.gold: 30,
          AchievementTier.diamond: 100,
        },
      ),

      // ── 2. BINGEING & VIEWING HABITS ──
      _multi(
        baseId: 'series_finisher',
        title: 'Series Finisher',
        description: 'Complete all seasons of a TV series',
        category: AchievementCategory.habits,
        icon: Icons.check_circle_rounded,
        assetPath: 'assets/awards/series_finisher.webp',
        current: completedSeriesCount,
        tiers: const {
          AchievementTier.bronze: 1,
          AchievementTier.silver: 5,
          AchievementTier.gold: 20,
          AchievementTier.diamond: 50,
        },
      ),
      Achievement(
        id: 'weekend_warrior',
        title: 'Weekend Warrior',
        description: 'Watch 10+ episodes or 3+ movies in a single weekend',
        category: AchievementCategory.habits,
        icon: Icons.weekend_rounded,
        assetPath: 'assets/awards/weekend_warrior.webp',
        currentValue: weekendStats.clamp(0, 1),
        targetValue: 1,
        isUnlocked: weekendStats >= 1,
      ),
      Achievement(
        id: 'marathon_runner',
        title: 'Marathon Runner',
        description: 'Log 5+ episodes of the same show in a single day',
        category: AchievementCategory.habits,
        icon: Icons.directions_run_rounded,
        assetPath: 'assets/awards/marathon_runner.webp',
        currentValue: marathonDayEpisodes.clamp(0, 5),
        targetValue: 5,
        isUnlocked: marathonDayEpisodes >= 5,
      ),
      Achievement(
        id: 'night_owl',
        title: 'Night Owl',
        description: 'Log an item between 1:00 AM and 4:30 AM',
        category: AchievementCategory.habits,
        icon: Icons.nightlight_rounded,
        assetPath: 'assets/awards/night_owl.webp',
        currentValue: hasNightOwl ? 1 : 0,
        targetValue: 1,
        isUnlocked: hasNightOwl,
      ),
      Achievement(
        id: 'early_bird',
        title: 'Early Bird',
        description: 'Log an item before 7:30 AM',
        category: AchievementCategory.habits,
        icon: Icons.wb_sunny_rounded,
        assetPath: 'assets/awards/early_bird.webp',
        currentValue: hasEarlyBird ? 1 : 0,
        targetValue: 1,
        isUnlocked: hasEarlyBird,
      ),

      // ── 3. GENRE MASTERY ──
      _multi(
        baseId: 'scream_king',
        title: 'Scream King',
        description: 'Watch Horror titles',
        category: AchievementCategory.genres,
        icon: Icons.whatshot_rounded,
        assetPath: 'assets/awards/scream_king.webp',
        current: _getGenreCount(allGenres, const ['horror']),
        tiers: const {
          AchievementTier.bronze: 10,
          AchievementTier.silver: 25,
          AchievementTier.gold: 50,
        },
      ),
      _multi(
        baseId: 'space_explorer',
        title: 'Space Explorer',
        description: 'Watch Sci-Fi titles',
        category: AchievementCategory.genres,
        icon: Icons.rocket_rounded,
        assetPath: 'assets/awards/space_explorer.webp',
        current: _getGenreCount(allGenres, const ['science fiction', 'sci-fi']),
        tiers: const {
          AchievementTier.bronze: 10,
          AchievementTier.silver: 25,
          AchievementTier.gold: 50,
        },
      ),
      _multi(
        baseId: 'otaku',
        title: 'Otaku',
        description: 'Watch Animation / Anime titles',
        category: AchievementCategory.genres,
        icon: Icons.animation_rounded,
        assetPath: 'assets/awards/otaku.webp',
        current: _getGenreCount(allGenres, const ['animation', 'anime']),
        tiers: const {
          AchievementTier.bronze: 20,
          AchievementTier.silver: 100,
          AchievementTier.gold: 300,
        },
      ),
      _multi(
        baseId: 'true_detective',
        title: 'True Detective',
        description: 'Watch Crime & Mystery titles',
        category: AchievementCategory.genres,
        icon: Icons.search_rounded,
        assetPath: 'assets/awards/true_detective.webp',
        current: _getGenreCount(allGenres, const ['crime', 'mystery']),
        tiers: const {AchievementTier.bronze: 15, AchievementTier.silver: 40},
      ),
      Achievement(
        id: 'hopeless_romantic',
        title: 'Hopeless Romantic',
        description: 'Watch 15 Romance titles',
        category: AchievementCategory.genres,
        icon: Icons.favorite_rounded,
        assetPath: 'assets/awards/hopeless_romantic.webp',
        currentValue: _getGenreCount(allGenres, const [
          'romance',
          'romantic',
        ]).clamp(0, 15),
        targetValue: 15,
        isUnlocked:
            _getGenreCount(allGenres, const ['romance', 'romantic']) >= 15,
      ),
      Achievement(
        id: 'mind_bender',
        title: 'Mind Bender',
        description: 'Watch 10 Thriller titles',
        category: AchievementCategory.genres,
        icon: Icons.psychology_rounded,
        assetPath: 'assets/awards/mind_bender.webp',
        currentValue: _getGenreCount(allGenres, const [
          'thriller',
          'psychological',
        ]).clamp(0, 10),
        targetValue: 10,
        isUnlocked:
            _getGenreCount(allGenres, const ['thriller', 'psychological']) >=
            10,
      ),
      Achievement(
        id: 'genre_hopper',
        title: 'Genre Hopper',
        description: 'Watch titles across 8+ different genres',
        category: AchievementCategory.genres,
        icon: Icons.shuffle_rounded,
        assetPath: 'assets/awards/genre_hopper.webp',
        currentValue: uniqueGenreCount.clamp(0, 8),
        targetValue: 8,
        isUnlocked: uniqueGenreCount >= 8,
      ),

      // ── 4. CONSISTENCY & STREAKS ──
      _multi(
        baseId: 'streak_master',
        title: 'Streak Master',
        description: 'Maintain a daily logging streak',
        category: AchievementCategory.streaks,
        icon: Icons.local_fire_department_rounded,
        assetPath: 'assets/awards/streak_master.webp',
        current: streakDays,
        tiers: const {
          AchievementTier.bronze: 3,
          AchievementTier.silver: 7,
          AchievementTier.gold: 30,
          AchievementTier.diamond: 100,
        },
      ),
      Achievement(
        id: 'comeback_kid',
        title: 'Comeback Kid',
        description: 'Return and log after 14+ days of inactivity',
        category: AchievementCategory.streaks,
        icon: Icons.replay_rounded,
        assetPath: 'assets/awards/comeback_kid.webp',
        currentValue: comebackDays >= 14 ? 1 : 0,
        targetValue: 1,
        isUnlocked: comebackDays >= 14,
      ),

      // ── 5. SPECIAL & SECRET ──
      Achievement(
        id: 'classic_connoisseur',
        title: 'Classic Connoisseur',
        description: 'Watch a movie released before 1980',
        category: AchievementCategory.special,
        icon: Icons.auto_awesome_rounded,
        assetPath: 'assets/awards/classic_connoisseur.webp',
        currentValue: hasClassicMovie ? 1 : 0,
        targetValue: 1,
        isUnlocked: hasClassicMovie,
      ),
      Achievement(
        id: 'double_feature',
        title: 'Double Feature',
        description: 'Watch two 2.5h+ movies in a single day',
        category: AchievementCategory.special,
        icon: Icons.theaters_rounded,
        assetPath: 'assets/awards/double_feature.webp',
        currentValue: doubleFeatureDay.clamp(0, 1),
        targetValue: 1,
        isUnlocked: doubleFeatureDay >= 1,
      ),
    ];
  }

  // ── HELPER: create the best-tier achievement for a multi-tier badge ──
  static Achievement _multi({
    required String baseId,
    required String title,
    required String description,
    required AchievementCategory category,
    required IconData icon,
    required String assetPath,
    required int current,
    required Map<AchievementTier, int> tiers,
  }) {
    // Find the highest tier the user has reached.
    AchievementTier activeTier = AchievementTier.none;
    int activeTarget = tiers.values.first;
    bool hasReachedAnyTier = false;

    for (final entry in tiers.entries) {
      if (current >= entry.value) {
        activeTier = entry.key;
        hasReachedAnyTier = true;
      }
    }

    // The next target is the tier above the active one, or the highest tier
    // if the user has already maxed out.
    AchievementTier? nextTier;
    for (final entry in tiers.entries) {
      if (current < entry.value) {
        nextTier = entry.key;
        activeTarget = entry.value;
        break;
      }
    }

    // If all tiers are maxed, use the highest tier's target.
    if (nextTier == null) {
      activeTarget = tiers.values.last;
    }

    final isUnlocked = hasReachedAnyTier;

    return Achievement(
      id: baseId,
      title: title,
      description: description,
      category: category,
      tier: activeTier,
      icon: icon,
      assetPath: assetPath,
      currentValue: current,
      targetValue: activeTarget,
      isUnlocked: isUnlocked,
      tierTargets: tiers,
    );
  }

  // ── GENRE EXTRACTION ──

  static Map<String, int> _extractAllGenreCounts(
    List<Map<String, dynamic>> watchedMovies,
    List<Map<String, dynamic>> shows,
  ) {
    final Map<String, int> counts = {};

    void processItem(Map<String, dynamic> item) {
      final rawGenres = item['genres'];
      final Set<String> itemGenres = {};

      if (rawGenres is String) {
        for (final part in rawGenres.split(',')) {
          final trimmed = part.trim().toLowerCase();
          if (trimmed.isNotEmpty) {
            itemGenres.add(trimmed);
          }
        }
      } else if (rawGenres is List) {
        for (final g in rawGenres) {
          if (g is Map) {
            final name = (g['name'] as String?)?.trim().toLowerCase();
            if (name != null && name.isNotEmpty) {
              itemGenres.add(name);
            }
          } else if (g is String) {
            final trimmed = g.trim().toLowerCase();
            if (trimmed.isNotEmpty) {
              itemGenres.add(trimmed);
            }
          }
        }
      }

      // Check genre_ids / genreIds from raw TMDB payloads
      final rawGenreIds = item['genre_ids'] ?? item['genreIds'];
      if (rawGenreIds is List) {
        for (final id in rawGenreIds) {
          final name = _genreNameFromId((id as num?)?.toInt());
          if (name != null) {
            itemGenres.add(name.toLowerCase());
          }
        }
      }

      for (final genre in itemGenres) {
        counts[genre] = (counts[genre] ?? 0) + 1;
      }
    }

    for (final movie in watchedMovies) {
      processItem(movie);
    }
    for (final show in shows) {
      processItem(show);
    }

    return counts;
  }

  static int _getGenreCount(Map<String, int> counts, List<String> keywords) {
    int total = 0;
    for (final entry in counts.entries) {
      final key = entry.key.toLowerCase();
      if (keywords.any((kw) => key.contains(kw.toLowerCase()))) {
        total += entry.value;
      }
    }
    return total;
  }

  static String? _genreNameFromId(int? id) {
    if (id == null) return null;
    return switch (id) {
      28 => 'Action',
      12 => 'Adventure',
      16 => 'Animation',
      35 => 'Comedy',
      80 => 'Crime',
      99 => 'Documentary',
      18 => 'Drama',
      10751 => 'Family',
      14 => 'Fantasy',
      36 => 'History',
      27 => 'Horror',
      10402 => 'Music',
      9648 => 'Mystery',
      10749 => 'Romance',
      878 => 'Science Fiction',
      10770 => 'TV Movie',
      53 => 'Thriller',
      10752 => 'War',
      37 => 'Western',
      10759 => 'Action & Adventure',
      10762 => 'Kids',
      10763 => 'News',
      10764 => 'Reality',
      10765 => 'Sci-Fi & Fantasy',
      10766 => 'Soap',
      10767 => 'Talk',
      10768 => 'War & Politics',
      _ => null,
    };
  }

  // ── TIME-OF-DAY CHECKS ──

  static bool _hasTimeRange(
    List<Map<String, dynamic>> movies,
    List<Map<String, dynamic>> shows,
    int startHour,
    int startMin,
    int endHour,
    int endMin,
  ) {
    for (final m in movies) {
      final dt = _parseFirstDate([
        m['watchedAt'],
        m['updatedAt'],
        m['addedAt'],
      ]);
      if (dt != null &&
          _inTimeRange(dt, startHour, startMin, endHour, endMin)) {
        return true;
      }
    }
    for (final s in shows) {
      final datesMap = s['episodeWatchedDates'] as Map?;
      if (datesMap != null && datesMap.isNotEmpty) {
        for (final rawVal in datesMap.values) {
          final dt = _parseFirstDate([rawVal, s['updatedAt'], s['addedAt']]);
          if (dt != null &&
              _inTimeRange(dt, startHour, startMin, endHour, endMin)) {
            return true;
          }
        }
      } else {
        final episodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
        if (episodes.isNotEmpty) {
          final dt = _parseFirstDate([s['updatedAt'], s['addedAt']]);
          if (dt != null &&
              _inTimeRange(dt, startHour, startMin, endHour, endMin)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static bool _inTimeRange(DateTime dt, int sh, int sm, int eh, int em) {
    final mins = dt.hour * 60 + dt.minute;
    return mins >= sh * 60 + sm && mins <= eh * 60 + em;
  }

  // ── DAY-BASED COUNTERS ──

  static Map<String, int> _movieWatchDayCounts(
    List<Map<String, dynamic>> movies,
  ) {
    final Map<String, int> dayCounts = {};
    for (final m in movies) {
      final dt = _parseFirstDate([
        m['watchedAt'],
        m['updatedAt'],
        m['addedAt'],
      ]);
      if (dt != null) {
        final key = _dayKey(dt);
        dayCounts[key] = (dayCounts[key] ?? 0) + 1;
      }
    }
    return dayCounts;
  }

  static Map<String, int> _episodeWatchDayCounts(
    List<Map<String, dynamic>> shows,
  ) {
    final Map<String, int> dayCounts = {};
    for (final s in shows) {
      final datesMap = s['episodeWatchedDates'] as Map?;
      if (datesMap != null && datesMap.isNotEmpty) {
        for (final rawVal in datesMap.values) {
          final dt = _parseFirstDate([rawVal, s['updatedAt'], s['addedAt']]);
          if (dt != null) {
            final key = _dayKey(dt);
            dayCounts[key] = (dayCounts[key] ?? 0) + 1;
          }
        }
      } else {
        final episodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
        for (final _ in episodes) {
          final dt = _parseFirstDate([s['updatedAt'], s['addedAt']]);
          if (dt != null) {
            final key = _dayKey(dt);
            dayCounts[key] = (dayCounts[key] ?? 0) + 1;
          }
        }
      }
    }
    return dayCounts;
  }

  static int _maxEpisodesInSingleDay(List<Map<String, dynamic>> shows) {
    int maxEpisodes = 0;
    for (final s in shows) {
      final datesMap = s['episodeWatchedDates'] as Map?;
      final Map<String, int> showDayCounts = {};
      if (datesMap != null && datesMap.isNotEmpty) {
        for (final rawVal in datesMap.values) {
          final dt = _parseFirstDate([rawVal, s['updatedAt'], s['addedAt']]);
          if (dt != null) {
            final key = _dayKey(dt);
            showDayCounts[key] = (showDayCounts[key] ?? 0) + 1;
          }
        }
      } else {
        final episodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
        for (final _ in episodes) {
          final dt = _parseFirstDate([s['updatedAt'], s['addedAt']]);
          if (dt != null) {
            final key = _dayKey(dt);
            showDayCounts[key] = (showDayCounts[key] ?? 0) + 1;
          }
        }
      }
      for (final count in showDayCounts.values) {
        if (count > maxEpisodes) maxEpisodes = count;
      }
    }
    return maxEpisodes;
  }

  // ── WEEKEND STATS ──
  static int _weekendStats(
    List<Map<String, dynamic>> movies,
    List<Map<String, dynamic>> shows,
  ) {
    final movieDays = _movieWatchDayCounts(movies);
    final epDays = _episodeWatchDayCounts(shows);
    final allDays = <String>{...movieDays.keys, ...epDays.keys};

    final Map<String, int> weekendMovieCounts = {};
    final Map<String, int> weekendEpCounts = {};

    for (final dayKey in allDays) {
      final dt = DateTime.tryParse(dayKey);
      if (dt == null) continue;
      if (dt.weekday != DateTime.saturday && dt.weekday != DateTime.sunday) {
        continue;
      }

      // Group Saturday and Sunday into the same weekend (keyed by Saturday).
      final sat = dt.weekday == DateTime.saturday
          ? dt
          : DateTime(dt.year, dt.month, dt.day - 1);
      final weekendKey = _dayKey(sat);

      final movs = movieDays[dayKey] ?? 0;
      final eps = epDays[dayKey] ?? 0;

      weekendMovieCounts[weekendKey] =
          (weekendMovieCounts[weekendKey] ?? 0) + movs;
      weekendEpCounts[weekendKey] = (weekendEpCounts[weekendKey] ?? 0) + eps;
    }

    final allWeekendKeys = <String>{
      ...weekendMovieCounts.keys,
      ...weekendEpCounts.keys,
    };
    for (final weekendKey in allWeekendKeys) {
      final totalEps = weekendEpCounts[weekendKey] ?? 0;
      final totalMovs = weekendMovieCounts[weekendKey] ?? 0;
      if (totalEps >= 10 || totalMovs >= 3) {
        return 1;
      }
    }
    return 0;
  }

  // ── SERIES COMPLETION ──
  static int _completedSeriesCount(List<Map<String, dynamic>> shows) {
    int count = 0;
    for (final s in shows) {
      final watchedEpisodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
      if (watchedEpisodes.isEmpty) continue;
      final totalEpisodes =
          (s['totalEpisodes'] as num?)?.toInt() ??
          int.tryParse(s['totalEpisodes']?.toString() ?? '') ??
          0;
      final isMarkedCompleted = s['category'] == 'COMPLETED';
      final isFinished = s['category'] == 'FINISHED';

      final nextCode = s['nextEpisodeCode'] as String? ?? '';
      final bool hasNextCode = nextCode.isNotEmpty &&
          nextCode != 'Up to date' &&
          nextCode != 'TBA';

      final hasUpcoming = s['hasUpcoming'] as bool? ?? false;
      final upcomingCode = s['upcomingEpisodeCode'] as String? ?? '';
      int? upcomingDaysLeft;
      final String? upcomingAirDateStr = s['upcomingAirDate'] as String?;
      if (upcomingAirDateStr != null && upcomingAirDateStr.isNotEmpty) {
        try {
          final parsed = DateTime.parse(upcomingAirDateStr);
          final upcomingAirDate = parsed.toLocal();
          final now = DateTime.now();
          final today = DateTime.utc(now.year, now.month, now.day);
          final targetDate = DateTime.utc(
            upcomingAirDate.year,
            upcomingAirDate.month,
            upcomingAirDate.day,
          );
          upcomingDaysLeft = targetDate.difference(today).inDays;
        } catch (_) {}
      }

      final nextParsed = _parseSeasonEpisode(nextCode);
      final upcomingParsed = _parseSeasonEpisode(upcomingCode);
      final bool codesMatch = (nextParsed != null &&
              upcomingParsed != null &&
              nextParsed.$1 == upcomingParsed.$1 &&
              nextParsed.$2 == upcomingParsed.$2) ||
          (upcomingCode.isNotEmpty && upcomingCode == nextCode);

      final bool isNextUpcoming = hasUpcoming &&
          upcomingDaysLeft != null &&
          upcomingDaysLeft > 0 &&
          codesMatch;

      final bool hasAiredNextEpisode = hasNextCode && !isNextUpcoming;
      final bool isNextWatched = (nextParsed != null &&
              watchedEpisodes.contains('${nextParsed.$1}-${nextParsed.$2}')) ||
          watchedEpisodes.contains(nextCode);
      final bool hasAiredUnwatchedNext = hasAiredNextEpisode && !isNextWatched;

      final bool isComplete;
      if (totalEpisodes > 0) {
        final bool watchedCountMatches =
            (watchedEpisodes.length >= totalEpisodes) && !hasAiredUnwatchedNext;
        isComplete = watchedCountMatches || isMarkedCompleted;
      } else {
        isComplete = isFinished || isMarkedCompleted;
      }

      if (isComplete) {
        count++;
      }
    }
    return count;
  }

  // ── STREAKS ──
  static int _longestStreak(
    List<Map<String, dynamic>> movies,
    List<Map<String, dynamic>> shows,
  ) {
    final Set<String> activeDays = {};

    for (final m in movies) {
      final dt = _parseFirstDate([
        m['watchedAt'],
        m['updatedAt'],
        m['addedAt'],
      ]);
      if (dt != null) activeDays.add(_dayKey(dt));
    }
    for (final s in shows) {
      final datesMap = s['episodeWatchedDates'] as Map?;
      if (datesMap != null && datesMap.isNotEmpty) {
        for (final rawVal in datesMap.values) {
          final dt = _parseFirstDate([rawVal, s['updatedAt'], s['addedAt']]);
          if (dt != null) activeDays.add(_dayKey(dt));
        }
      } else {
        final episodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
        if (episodes.isNotEmpty) {
          final dt = _parseFirstDate([s['updatedAt'], s['addedAt']]);
          if (dt != null) activeDays.add(_dayKey(dt));
        }
      }
    }

    if (activeDays.isEmpty) return 0;

    final sorted = activeDays.map((d) => DateTime.parse(d)).toList()..sort();
    int maxStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < sorted.length; i++) {
      final prev = sorted[i - 1];
      final curr = sorted[i];
      final nextDay = DateTime(prev.year, prev.month, prev.day + 1);
      if (curr.year == nextDay.year &&
          curr.month == nextDay.month &&
          curr.day == nextDay.day) {
        currentStreak++;
        if (currentStreak > maxStreak) maxStreak = currentStreak;
      } else {
        currentStreak = 1;
      }
    }
    return maxStreak;
  }

  static int _longestInactivityGap(
    List<Map<String, dynamic>> movies,
    List<Map<String, dynamic>> shows,
  ) {
    final Set<String> activeDays = {};

    for (final m in movies) {
      final dt = _parseFirstDate([
        m['watchedAt'],
        m['updatedAt'],
        m['addedAt'],
      ]);
      if (dt != null) activeDays.add(_dayKey(dt));
    }
    for (final s in shows) {
      final datesMap = s['episodeWatchedDates'] as Map?;
      if (datesMap != null && datesMap.isNotEmpty) {
        for (final rawVal in datesMap.values) {
          final dt = _parseFirstDate([rawVal, s['updatedAt'], s['addedAt']]);
          if (dt != null) activeDays.add(_dayKey(dt));
        }
      } else {
        final episodes = Set<dynamic>.from(s['watchedEpisodes'] ?? []);
        if (episodes.isNotEmpty) {
          final dt = _parseFirstDate([s['updatedAt'], s['addedAt']]);
          if (dt != null) activeDays.add(_dayKey(dt));
        }
      }
    }

    if (activeDays.length < 2) return 0;

    final sorted = activeDays.map((d) => DateTime.parse(d)).toList()..sort();
    int maxGap = 0;

    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime(
        sorted[i - 1].year,
        sorted[i - 1].month,
        sorted[i - 1].day,
      );
      final curr = DateTime(sorted[i].year, sorted[i].month, sorted[i].day);
      final gap = curr.difference(prev).inDays;
      if (gap > maxGap) maxGap = gap;
    }
    return maxGap;
  }

  // ── SPECIAL BADGES ──
  static bool _hasClassicMovie(List<Map<String, dynamic>> movies) {
    for (final m in movies) {
      final releaseDateStr = m['releaseDate'] as String?;
      if (releaseDateStr != null && releaseDateStr.isNotEmpty) {
        final dt = DateTime.tryParse(releaseDateStr);
        if (dt != null && dt.year < 1980 && dt.year > 1850) return true;
        final yearOnly = int.tryParse(releaseDateStr.split('-').first.trim());
        if (yearOnly != null && yearOnly > 1850 && yearOnly < 1980) return true;
      }
    }
    return false;
  }

  static int _doubleFeatureDayCount(List<Map<String, dynamic>> movies) {
    // Group long movies (150+ min) by day, check if any day has 2+.
    final Map<String, int> dayCounts = {};
    for (final m in movies) {
      final runtime =
          (m['runtime'] as num?)?.toInt() ??
          int.tryParse(m['runtime']?.toString() ?? '') ??
          0;
      if (runtime < 150) continue;
      final dt = _parseFirstDate([
        m['watchedAt'],
        m['updatedAt'],
        m['addedAt'],
      ]);
      if (dt != null) {
        final key = _dayKey(dt);
        dayCounts[key] = (dayCounts[key] ?? 0) + 1;
      }
    }
    for (final count in dayCounts.values) {
      if (count >= 2) return 1;
    }
    return 0;
  }

  // ── UTILITIES ──
  static DateTime? _parseFirstDate(List<dynamic> candidates) {
    for (final candidate in candidates) {
      final dt = _parseDate(candidate);
      if (dt != null) return dt;
    }
    return null;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || trimmed == 'null') return null;
      final dt = DateTime.tryParse(trimmed);
      return dt?.toLocal();
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value).toLocal();
    }
    try {
      final dynamic dyn = value;
      if (dyn.toDate is Function) {
        return (dyn.toDate() as DateTime).toLocal();
      }
    } catch (_) {}
    return null;
  }

  static String _dayKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static (int, int)? _parseSeasonEpisode(String? code) {
    if (code == null || code.isEmpty) return null;
    final match = RegExp(
      r'S(\d+)\s*(?:\|\s*)?E?(\d+)',
      caseSensitive: false,
    ).firstMatch(code);
    if (match == null) return null;
    final s = int.tryParse(match.group(1) ?? '');
    final e = int.tryParse(match.group(2) ?? '');
    if (s == null || e == null) return null;
    return (s, e);
  }
}
