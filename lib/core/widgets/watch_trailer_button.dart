import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import 'app_bottom_sheet.dart';
import 'app_snackbar.dart';
import '../utils/date_formats.dart';
import 'app_nav_buttons.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

class WatchTrailerButton extends StatelessWidget {
  final Map<String, dynamic> trailer;
  final List<dynamic>? allTrailers;

  const WatchTrailerButton({
    super.key,
    required this.trailer,
    this.allTrailers,
  });

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormats.full(date);
    } catch (e) {
      return '';
    }
  }

  void _showTrailerBottomSheet(
    BuildContext context,
    Map<String, dynamic> trailer,
  ) {
    final trailersList = (allTrailers != null && allTrailers!.isNotEmpty)
        ? allTrailers!
        : [trailer];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TrailerBottomSheet(
        initialTrailer: trailer,
        allTrailers: trailersList,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        if (trailer['site'] == 'YouTube') {
          _showTrailerBottomSheet(context, trailer);
        } else {
          String urlStr = '';
          if (trailer['site'] == 'Vimeo') {
            urlStr = '${AppConstants.vimeoBaseUrl}${trailer['key']}';
          }
          if (urlStr.isNotEmpty) {
            final url = Uri.tryParse(urlStr);
            if (url != null && await canLaunchUrl(url)) {
              await launchUrl(url, mode: LaunchMode.inAppWebView);
            } else if (context.mounted) {
              AppSnackbar.showError(context, 'Could not play trailer.');
            }
          }
        }
      },
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: CachedNetworkImage(
                    imageUrl:
                        '${AppConstants.youtubeThumbnailBaseUrl}${trailer['key']}/0.jpg',
                    width: 120,
                    height: 68,
                    fit: BoxFit.cover,
                    memCacheWidth: 360,
                    errorWidget: (context, url, error) => Container(
                      width: 120,
                      height: 68,
                      color: Colors.grey[900],
                      child: const Icon(
                        Icons.videocam_off,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Watch trailer',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSize.md,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    trailer['name'] as String? ??
                        trailer['site'] as String? ??
                        'Trailer',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSize.xs,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (trailer['published_at'] != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(trailer['published_at'] as String),
                      style: TextStyle(
                        color: context.textTertiary,
                        fontSize: AppFontSize.xxs,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailerBottomSheet extends StatefulWidget {
  final Map<String, dynamic> initialTrailer;
  final List<dynamic> allTrailers;

  const _TrailerBottomSheet({
    required this.initialTrailer,
    required this.allTrailers,
  });

  @override
  State<_TrailerBottomSheet> createState() => _TrailerBottomSheetState();
}

class _TrailerBottomSheetState extends State<_TrailerBottomSheet> {
  late YoutubePlayerController _controller;
  late DraggableScrollableController _dragController;
  StreamSubscription<YoutubePlayerValue>? _streamSubscription;
  final Set<int> _attemptedIndices = {};
  double? _minExtent;
  bool _isClosing = false;
  bool _dragStartedAtMin = true;
  bool _isVideoPlaying = true; // Auto-play is enabled by default
  bool _hasError = false;
  int _currentTrailerIndex = 0;
  static const double _maxExtent = 0.9;

  /// True while the sheet sits in its tall, rotated "full screen" layout.
  bool _isExpanded = false;

  /// Covers the player until playback actually starts, hiding the YouTube
  /// iframe's stretched placeholder icon. A notifier because the cover lives
  /// in the player's own overlay (see [_buildLoadingCover]).
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  Timer? _loadingFallbackTimer;

  @override
  void initState() {
    super.initState();
    _dragController = DraggableScrollableController();
    _dragController.addListener(_onDragChanged);

    int idx = widget.allTrailers.indexOf(widget.initialTrailer);
    _currentTrailerIndex = idx >= 0 ? idx : 0;

    _initPlayerForCurrentIndex();
  }

  void _initPlayerForCurrentIndex() {
    _attemptedIndices.add(_currentTrailerIndex);
    final currentTrailer =
        widget.allTrailers[_currentTrailerIndex] as Map<String, dynamic>;
    final videoKey = currentTrailer['key'] as String;

    _isLoading.value = true;
    _loadingFallbackTimer?.cancel();
    // If autoplay is blocked the player never reports "playing"; uncover it
    // after a while so its own play button is reachable.
    _loadingFallbackTimer = Timer(const Duration(seconds: 8), _markLoaded);

    _controller = YoutubePlayerController.fromVideoId(
      videoId: videoKey,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: false,
        mute: false,
      ),
    );

    _streamSubscription = _controller.stream.listen((value) {
      // "cued" fires as soon as the video loads, while YouTube still shows
      // its stretched placeholder; only real playback uncovers the player.
      if (_isLoading.value &&
          (value.playerState == PlayerState.playing ||
              value.playerState == PlayerState.ended)) {
        _markLoaded();
      }
      if (value.error != YoutubeError.none && !_hasError) {
        if (!mounted) return;

        // Check if there are other unattempted trailers
        int nextUnattemptedIndex = -1;
        for (int i = 0; i < widget.allTrailers.length; i++) {
          if (!_attemptedIndices.contains(i)) {
            nextUnattemptedIndex = i;
            break;
          }
        }

        if (nextUnattemptedIndex != -1) {
          // Auto-failover to next available trailer
          _streamSubscription?.cancel();
          _controller.close();
          setState(() {
            _currentTrailerIndex = nextUnattemptedIndex;
            _initPlayerForCurrentIndex();
          });
        } else {
          // All trailers attempted & failed
          setState(() {
            _hasError = true;
          });
        }
      }
    });
  }

  void _markLoaded() {
    _loadingFallbackTimer?.cancel();
    _isLoading.value = false;
  }

  /// Drawn through [YoutubePlayer.controlsBuilder]: on mobile the player
  /// renders its web view in an app-level overlay, so only widgets in that
  /// overlay can sit on top of it. Ignores touches so the player stays usable.
  Widget _buildLoadingCover(BuildContext context, bool isFullscreen) {
    return IgnorePointer(
      child: ValueListenableBuilder<bool>(
        valueListenable: _isLoading,
        builder: (context, loading, _) => AnimatedOpacity(
          opacity: loading ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          child: Semantics(
            label: loading ? 'Loading trailer' : null,
            child: ColoredBox(
              color: Colors.black,
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white70,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  /// Animates between the compact sheet and the tall rotated layout, the
  /// same states the sheet reaches by dragging.
  void _toggleExpanded() {
    final minExtent = _minExtent;
    if (minExtent == null || !_dragController.isAttached) return;
    final target = _isExpanded ? minExtent : _maxExtent;
    if (MediaQuery.of(context).disableAnimations) {
      _dragController.jumpTo(target);
    } else {
      _dragController.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _tryNextTrailer() {
    if (widget.allTrailers.length <= 1) return;
    _streamSubscription?.cancel();
    _controller.close();
    setState(() {
      _hasError = false;
      _currentTrailerIndex =
          (_currentTrailerIndex + 1) % widget.allTrailers.length;
      _initPlayerForCurrentIndex();
    });
  }

  Future<void> _launchYouTubeApp() async {
    final currentTrailer =
        widget.allTrailers[_currentTrailerIndex] as Map<String, dynamic>;
    final videoKey = currentTrailer['key'] as String?;
    if (videoKey == null || videoKey.isEmpty) return;

    final appUri = Uri.parse('youtube://www.youtube.com/watch?v=$videoKey');
    final webUri = Uri.parse('${AppConstants.youtubeWatchUrl}$videoKey');

    try {
      if (await canLaunchUrl(appUri)) {
        await launchUrl(appUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        AppSnackbar.showError(context, 'Could not open YouTube.');
      }
    } catch (_) {
      if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _onDragChanged() {
    if (!_dragController.isAttached || _isClosing || _minExtent == null) return;

    final size = _dragController.size;
    final minExtent = _minExtent!;

    // Dismiss the sheet when dragged below minExtent - 0.05, but only if the drag started from minExtent
    if (_dragStartedAtMin && size < minExtent - 0.05) {
      _isClosing = true;
      Navigator.of(context).pop();
      return;
    }

    final bool expanded = size > (minExtent + _maxExtent) / 2;
    if (expanded != _isExpanded) {
      setState(() => _isExpanded = expanded);
    }

    // Check if the sheet is stable (close to minExtent or _maxExtent)
    final bool isNearMin = (size - minExtent).abs() < 0.005;
    final bool isNearMax = (size - _maxExtent).abs() < 0.005;

    if (isNearMin || isNearMax) {
      if (!_isVideoPlaying) {
        _isVideoPlaying = true;
        _controller.playVideo();
      }
    } else {
      if (_isVideoPlaying) {
        _isVideoPlaying = false;
        _controller.pauseVideo();
      }
    }
  }

  @override
  void dispose() {
    _loadingFallbackTimer?.cancel();
    _isLoading.dispose();
    _streamSubscription?.cancel();
    _dragController.removeListener(_onDragChanged);
    _dragController.dispose();
    _controller.close();
    super.dispose();
  }

  Widget _buildHeader() {
    final currentTrailer =
        widget.allTrailers[_currentTrailerIndex] as Map<String, dynamic>;
    final title = currentTrailer['name'] as String? ?? 'Trailer';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Container(
            height: 4,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.white30,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
          ),
        ),
        SizedBox(
          height: kMinInteractiveDimension,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppFontSize.md,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: _isExpanded ? 'Exit full screen' : 'Full screen',
                icon: Icon(
                  _isExpanded
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  color: Colors.white70,
                ),
                onPressed: _hasError ? null : _toggleExpanded,
              ),
              // Explicit close: dragging the sheet down is the only other
              // way out, which screen-reader and switch users can't do.
              AppCloseButton.onImage(
                tooltip: 'Close trailer',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenW = screenSize.width;
    final screenH = screenSize.height;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // Drag handle (16 top + 4 + 8 bottom) plus a 48 dp row holding the
    // trailer title, full screen toggle and close button.
    const double handleHeight = 28.0 + kMinInteractiveDimension;
    const double topMargin = 8.0; // Margin between header and video player
    const double bottomPaddingValue = 24.0; // Same as top handle padding
    final double playerH = screenW * 9 / 16;
    final double initialHeight =
        handleHeight + topMargin + playerH + bottomPaddingValue + bottomPadding;

    _minExtent ??= (initialHeight / screenH).clamp(0.15, 0.85);
    final double minExtent = _minExtent!;
    // Allow dragging down below minExtent to trigger the dismissal listener
    final double minChildSize = (minExtent - 0.1).clamp(0.05, 0.85);

    return Listener(
      onPointerDown: (event) {
        if (_dragController.isAttached) {
          _dragStartedAtMin = (_dragController.size - minExtent).abs() < 0.05;
        }
      },
      child: DraggableScrollableSheet(
        controller: _dragController,
        initialChildSize: minExtent,
        minChildSize: minChildSize,
        maxChildSize: _maxExtent,
        expand: false,
        snap: true,
        snapSizes: [minExtent, _maxExtent],
        builder: (context, scrollController) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final double currentSheetHeight = constraints.maxHeight;
              final double extent = currentSheetHeight / screenH;

              final double t = ((extent - minExtent) / (_maxExtent - minExtent))
                  .clamp(0.0, 1.0);

              // Determine target dimensions and rotation based on physical device orientation
              final bool isLandscape =
                  MediaQuery.of(context).orientation == Orientation.landscape;

              final double angle = isLandscape ? 0.0 : t * (math.pi / 2);

              final double playerW0 = screenW;
              final double playerH0 = screenW * 9 / 16;

              final double playerW1;
              final double playerH1;

              if (isLandscape) {
                // In physical landscape mode, fit to screen width and height cleanly without rotation
                playerW1 = math.min(
                  screenW - 32.0,
                  (screenH -
                          handleHeight -
                          topMargin -
                          bottomPaddingValue -
                          bottomPadding) *
                      16 /
                      9,
                );
                playerH1 = playerW1 * 9 / 16;
              } else {
                // In portrait mode, rotate to landscape on drag up
                playerW1 = math.min(
                  screenH * _maxExtent -
                      (handleHeight + topMargin + bottomPaddingValue),
                  screenW * 16 / 9,
                );
                playerH1 = playerW1 * 9 / 16;
              }

              // Interpolate current layout width and height
              final double currentLayoutW =
                  playerW0 + t * (playerW1 - playerW0);
              final double currentLayoutH =
                  playerH0 + t * (playerH1 - playerH0);

              // Interpolate position relative to sheet top
              final double currentCenterSheet;
              if (isLandscape) {
                // Centered below the handle in landscape mode
                currentCenterSheet =
                    handleHeight + topMargin + currentLayoutH / 2;
              } else {
                // Anchored position below the handle: keep top at handleHeight + topMargin in portrait mode
                currentCenterSheet =
                    handleHeight +
                    topMargin +
                    (playerH0 + t * (playerW1 - playerH0)) / 2;
              }

              return Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  borderRadius: AppBottomSheet.borderRadius,
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  clipBehavior: Clip
                      .none, // Allow rotated player to render outside scroll viewport without clipping during transition
                  child: SizedBox(
                    height: currentSheetHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            child: const SizedBox.expand(),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: _buildHeader(),
                        ),
                        Positioned(
                          left: screenW / 2 - currentLayoutW / 2,
                          top: currentCenterSheet - currentLayoutH / 2,
                          width: currentLayoutW,
                          height: currentLayoutH,
                          child: Transform.rotate(
                            angle: angle,
                            alignment: Alignment.center,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: _hasError
                                  ? Container(
                                      color: Colors.grey[900],
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.video_library_outlined,
                                            color: Colors.white54,
                                            size: 40,
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Video Unavailable in App',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: AppFontSize.sm,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Embedding restricted by owner.',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.6,
                                              ),
                                              fontSize: AppFontSize.xs,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            alignment: WrapAlignment.center,
                                            children: [
                                              if (widget.allTrailers.length > 1)
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        Colors.white,
                                                    side: const BorderSide(
                                                      color: Colors.white38,
                                                    ),
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20,
                                                          ),
                                                    ),
                                                  ),
                                                  onPressed: _tryNextTrailer,
                                                  icon: const Icon(
                                                    Icons.skip_next_rounded,
                                                    size: 16,
                                                  ),
                                                  label: const Text(
                                                    'Try Next Trailer',
                                                    style: TextStyle(
                                                      fontSize: AppFontSize.xs,
                                                    ),
                                                  ),
                                                ),
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      Colors.red[700],
                                                  foregroundColor: Colors.white,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                ),
                                                onPressed: _launchYouTubeApp,
                                                icon: const Icon(
                                                  Icons.open_in_new,
                                                  size: 16,
                                                ),
                                                label: const Text(
                                                  'Watch on YouTube',
                                                  style: TextStyle(
                                                    fontSize: AppFontSize.xs,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    )
                                  : YoutubePlayer(
                                      controller: _controller,
                                      aspectRatio:
                                          currentLayoutW / currentLayoutH,
                                      controlsBuilder: _buildLoadingCover,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
