import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_constants.dart';
import '../constants/app_storage_keys.dart';
import '../constants/firestore_collections.dart';
import '../models/app_version_info.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/app_update_dialog.dart';

/// Outcome of reading the remote version document.
enum VersionFetchStatus {
  /// Version info was read.
  found,

  /// The read succeeded but no version document is configured.
  notConfigured,

  /// The read failed (offline, timeout, permission, bad data).
  failed,
}

class VersionFetchResult {
  final VersionFetchStatus status;
  final AppVersionInfo? info;

  const VersionFetchResult._(this.status, [this.info]);
  const VersionFetchResult.found(AppVersionInfo info)
    : this._(VersionFetchStatus.found, info);
  const VersionFetchResult.notConfigured()
    : this._(VersionFetchStatus.notConfigured);
  const VersionFetchResult.failed() : this._(VersionFetchStatus.failed);
}

/// What a manual "Check for Updates" tap ended in.
enum ManualUpdateCheckOutcome { busy, failed, upToDate, updateShown }

class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const String prefSnoozedAt = AppStorageKeys.updateSnoozedAt;
  static const String prefSnoozedVersion = AppStorageKeys.updateSnoozedVersion;
  static const int snoozeDurationDays = 7;
  static const Duration resumeThrottleDuration = Duration(hours: 1);

  DateTime? _lastResumeCheckTime;
  bool _isDialogShowing = false;
  bool _isChecking = false;

  /// Fetches remote version metadata from Firestore, telling a failed read
  /// apart from "nothing configured".
  /// First checks `app_config/version_info`, and falls back to `system_configs/version`.
  Future<VersionFetchResult> fetchVersionResult({
    FirebaseFirestore? firestore,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      Future<DocumentSnapshot<Map<String, dynamic>>> read(
        DocumentReference<Map<String, dynamic>> ref,
      ) async {
        try {
          // Normal get (served from cache first if fresh).
          return await ref.get().timeout(timeout);
        } catch (_) {
          return await ref
              .get(const GetOptions(source: Source.server))
              .timeout(const Duration(seconds: 4));
        }
      }

      final primary = await read(
        db.collection(FirestoreCollections.appConfig).doc('version_info'),
      );
      if (primary.exists && primary.data() != null) {
        return VersionFetchResult.found(AppVersionInfo.fromMap(primary.data()!));
      }

      // Fallback collection if app_config is empty
      final fallback = await read(
        db.collection(FirestoreCollections.systemConfigs).doc('version'),
      );
      if (fallback.exists && fallback.data() != null) {
        return VersionFetchResult.found(AppVersionInfo.fromMap(fallback.data()!));
      }
      return const VersionFetchResult.notConfigured();
    } catch (e) {
      debugPrint('AppUpdateService: Failed to fetch version info: $e');
      return const VersionFetchResult.failed();
    }
  }

  /// Version info, or null when it is not configured or could not be read.
  /// Used by the silent automatic check, where both cases mean "do nothing".
  Future<AppVersionInfo?> fetchVersionInfo({
    FirebaseFirestore? firestore,
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      (await fetchVersionResult(firestore: firestore, timeout: timeout)).info;

  /// Checks if an optional update is currently snoozed for the given [latestVersion].
  Future<bool> isUpdateSnoozed(
    String latestVersion, {
    SharedPreferences? prefs,
  }) async {
    try {
      final preferences = prefs ?? await SharedPreferences.getInstance();
      final snoozedAtStr = preferences.getString(prefSnoozedAt);
      final snoozedVersion = preferences.getString(prefSnoozedVersion);

      if (snoozedAtStr == null) return false;

      final snoozedAt = DateTime.tryParse(snoozedAtStr);
      if (snoozedAt == null) return false;

      final difference = DateTime.now().toUtc().difference(snoozedAt.toUtc());

      // If less than 7 days have passed AND the user snoozed this same (or higher) version
      if (difference.inDays < snoozeDurationDays) {
        if (snoozedVersion != null &&
            AppVersionInfo.compareVersions(snoozedVersion, latestVersion) >=
                0) {
          return true;
        }
      }
      return false;
    } catch (e) {
      debugPrint('AppUpdateService: Error reading snooze state: $e');
      return false;
    }
  }

  /// Records a 7-day snooze for the specified [version].
  Future<void> snoozeUpdate(String version, {SharedPreferences? prefs}) async {
    try {
      final preferences = prefs ?? await SharedPreferences.getInstance();
      await preferences.setString(
        prefSnoozedAt,
        DateTime.now().toUtc().toIso8601String(),
      );
      await preferences.setString(prefSnoozedVersion, version);
    } catch (e) {
      debugPrint('AppUpdateService: Failed to save snooze state: $e');
    }
  }

  /// Clears any active snooze.
  Future<void> clearSnooze({SharedPreferences? prefs}) async {
    try {
      final preferences = prefs ?? await SharedPreferences.getInstance();
      await preferences.remove(prefSnoozedAt);
      await preferences.remove(prefSnoozedVersion);
    } catch (e) {
      debugPrint('AppUpdateService: Failed to clear snooze: $e');
    }
  }

  /// Performs the full update check and presents the appropriate dialog if required.
  Future<void> checkAndShowUpdate(
    BuildContext context, {
    FirebaseFirestore? firestore,
    SharedPreferences? prefs,
    GlobalKey<NavigatorState>? navKey,
    bool isResume = false,
    bool bypassSnooze = false,
  }) async {
    if (isResume) {
      final now = DateTime.now();
      if (_lastResumeCheckTime != null &&
          now.difference(_lastResumeCheckTime!) < resumeThrottleDuration) {
        return;
      }
      _lastResumeCheckTime = now;
    }

    if (_isDialogShowing || _isChecking) return;
    _isChecking = true;
    // Only the caller that opened a dialog may clear the flag, so a manual
    // check's dialog isn't marked closed while it is still up.
    var ownsDialog = false;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final installedVersion = packageInfo.version;

      final versionInfo = await fetchVersionInfo(firestore: firestore);
      if (versionInfo == null || !versionInfo.isUpdateEnabled) {
        _isChecking = false;
        return;
      }

      final updateType = versionInfo.getUpdateType(installedVersion);
      if (updateType == AppUpdateType.none) {
        _isChecking = false;
        return;
      }

      final isForceUpdate = (updateType == AppUpdateType.force);

      // If it's an optional update and not bypassing snooze, check if it's currently snoozed
      if (!isForceUpdate && !bypassSnooze) {
        final snoozed = await isUpdateSnoozed(
          versionInfo.latestVersion,
          prefs: prefs,
        );
        if (snoozed) {
          _isChecking = false;
          return;
        }
      }

      final targetContext =
          navKey?.currentContext ?? (context.mounted ? context : null);
      if (targetContext == null || !targetContext.mounted) {
        _isChecking = false;
        return;
      }

      // A manual check may have opened its dialog while this one was
      // fetching: one update dialog at a time.
      if (_isDialogShowing || !targetContext.mounted) return;
      _isDialogShowing = true;
      ownsDialog = true;

      await AppUpdateDialog.show(
        targetContext,
        versionInfo: versionInfo,
        installedVersion: installedVersion,
        isForceUpdate: isForceUpdate,
        onUpdate: () async {
          await openStore(versionInfo, packageInfo.packageName);
        },
        onLater: isForceUpdate
            ? null
            : () async {
                await snoozeUpdate(versionInfo.latestVersion, prefs: prefs);
              },
      );
    } catch (e) {
      debugPrint('AppUpdateService: Error in checkAndShowUpdate: $e');
    } finally {
      if (ownsDialog) _isDialogShowing = false;
      _isChecking = false;
    }
  }

  /// True while a manual check runs; Settings shows a spinner on the row.
  final ValueNotifier<bool> manualCheckInProgress = ValueNotifier(false);

  /// Triggered manually from Settings -> Check for Updates.
  ///
  /// Always ends in visible feedback: the update dialog, "You're on the latest
  /// version", or "Couldn't check" with Retry. Taps while a check is running
  /// are ignored. [fetch] and [installedVersion] are injectable for tests.
  Future<ManualUpdateCheckOutcome> checkForUpdatesManual(
    BuildContext context, {
    Future<VersionFetchResult> Function()? fetch,
    Future<PackageInfo> Function()? packageInfo,
    SharedPreferences? prefs,
  }) async {
    if (manualCheckInProgress.value || _isDialogShowing) {
      return ManualUpdateCheckOutcome.busy;
    }
    manualCheckInProgress.value = true;
    try {
      final info = await (packageInfo ?? PackageInfo.fromPlatform)();
      final installedVersion = info.version;
      final result = await (fetch ?? fetchVersionResult)();
      if (!context.mounted) return ManualUpdateCheckOutcome.failed;

      if (result.status == VersionFetchStatus.failed) {
        AppSnackbar.showError(
          context,
          "Couldn't check for updates. Check your connection and try again.",
          duration: AppSnackbar.actionDuration,
          actionLabel: 'Try again',
          onAction: () {
            if (context.mounted) checkForUpdatesManual(context, fetch: fetch, packageInfo: packageInfo, prefs: prefs);
          },
        );
        return ManualUpdateCheckOutcome.failed;
      }

      final versionInfo = result.info;
      final updateType = versionInfo == null
          ? AppUpdateType.none
          : versionInfo.getUpdateType(installedVersion);
      if (updateType == AppUpdateType.none) {
        AppSnackbar.showInfo(
          context,
          "You're on the latest version (v$installedVersion)",
        );
        return ManualUpdateCheckOutcome.upToDate;
      }

      // Show the dialog from the info already fetched (no second read, and not
      // blocked by an automatic check that is still fetching). If the
      // automatic check already opened its dialog, that one is the answer.
      if (_isDialogShowing) return ManualUpdateCheckOutcome.busy;
      manualCheckInProgress.value = false;
      _isDialogShowing = true;
      try {
        final isForceUpdate = updateType == AppUpdateType.force;
        await AppUpdateDialog.show(
          context,
          versionInfo: versionInfo!,
          installedVersion: installedVersion,
          isForceUpdate: isForceUpdate,
          onUpdate: () async {
            await openStore(versionInfo, info.packageName);
          },
          onLater: isForceUpdate
              ? null
              : () async {
                  await snoozeUpdate(versionInfo.latestVersion, prefs: prefs);
                },
        );
      } finally {
        _isDialogShowing = false;
      }
      return ManualUpdateCheckOutcome.updateShown;
    } catch (e) {
      debugPrint('AppUpdateService: Manual update check failed: $e');
      if (context.mounted) {
        AppSnackbar.showError(
          context,
          "Couldn't check for updates. Check your connection and try again.",
        );
      }
      return ManualUpdateCheckOutcome.failed;
    } finally {
      manualCheckInProgress.value = false;
    }
  }

  /// Resolves the store URL and launches it externally.
  Future<void> openStore(AppVersionInfo versionInfo, String packageName) async {
    // Try platform-specific deep links first
    if (defaultTargetPlatform == TargetPlatform.android) {
      final marketUri = Uri.tryParse('market://details?id=$packageName');
      if (marketUri != null) {
        try {
          final launched = await launchUrl(
            marketUri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        } catch (_) {}
      }
    } else if (defaultTargetPlatform == TargetPlatform.iOS &&
        versionInfo.iosUrl.isNotEmpty) {
      final itmsUrl = versionInfo.iosUrl.replaceFirst(
        'https://',
        'itms-apps://',
      );
      final itmsUri = Uri.tryParse(itmsUrl);
      if (itmsUri != null) {
        try {
          final launched = await launchUrl(
            itmsUri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return;
        } catch (_) {}
      }
    }

    String url = '';
    if (defaultTargetPlatform == TargetPlatform.android) {
      url = versionInfo.androidUrl.isNotEmpty
          ? versionInfo.androidUrl
          : '${AppConstants.playStoreBaseUrl}$packageName';
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      url = versionInfo.iosUrl.isNotEmpty
          ? versionInfo.iosUrl
          : '${AppConstants.appStoreBaseUrl}$packageName';
    } else {
      url = versionInfo.androidUrl.isNotEmpty
          ? versionInfo.androidUrl
          : versionInfo.iosUrl;
    }

    if (url.isEmpty) return;

    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('AppUpdateService: Could not launch $url: $e');
      }
    }
  }
}
