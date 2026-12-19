import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/repositories/feedback_repository_impl.dart';
import '../../data/services/feedback_submission_guard.dart';
import '../../domain/models/feedback_item.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../../domain/services/feedback_duplicate_detector.dart';
import '../widgets/feedback_image_viewer.dart';

/// Full-screen form for submitting bugs, feature ideas, and improvements.
class SubmitFeedbackPage extends StatefulWidget {
  const SubmitFeedbackPage({
    super.key,
    this.onSubmit,
    this.feedbackRepository,
    this.existingItems = const [],
  });

  final ValueChanged<FeedbackItem>? onSubmit;
  final FeedbackRepository? feedbackRepository;
  final List<FeedbackItem> existingItems;

  static Future<FeedbackItem?> show(
    BuildContext context, {
    ValueChanged<FeedbackItem>? onSubmit,
    FeedbackRepository? feedbackRepository,
    List<FeedbackItem> existingItems = const [],
  }) {
    return Navigator.of(context).push<FeedbackItem>(
      MaterialPageRoute<FeedbackItem>(
        builder: (_) => SubmitFeedbackPage(
          onSubmit: onSubmit,
          feedbackRepository: feedbackRepository,
          existingItems: existingItems,
        ),
      ),
    );
  }

  @override
  State<SubmitFeedbackPage> createState() => _SubmitFeedbackPageState();
}

class _SubmitFeedbackPageState extends State<SubmitFeedbackPage> {
  late final FeedbackRepository _repository;
  final FeedbackSubmissionGuard _submissionGuard = FeedbackSubmissionGuard();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _attachedMedia = [];

  FeedbackCategory _selectedCategory = FeedbackCategory.bug;
  String _selectedSeverity = 'Minor';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.feedbackRepository ?? FeedbackRepositoryImpl();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _pickGalleryMedia() async {
    if (_isSubmitting) return;
    if (_attachedMedia.length >= 5) {
      AppSnackbar.showInfo(context, 'You can attach up to 5 images.');
      return;
    }
    unawaited(AppHaptics.lightImpact());
    final remainingSlots = 5 - _attachedMedia.length;
    try {
      final images = await _picker.pickMultiImage(
        limit: remainingSlots,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (images.isNotEmpty && mounted) {
        setState(() {
          _attachedMedia.addAll(images.take(remainingSlots));
        });
        return;
      }
    } catch (_) {
      try {
        final image = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
        );
        if (image != null && mounted) {
          setState(() {
            _attachedMedia.add(image);
          });
        }
      } catch (_) {
        if (mounted) {
          AppSnackbar.showError(
            context,
            'Failed to attach image from gallery. Please check storage permissions.',
          );
        }
      }
    }
  }

  void _removeMedia(int index) {
    if (_isSubmitting) return;
    unawaited(AppHaptics.lightImpact());
    setState(() {
      _attachedMedia.removeAt(index);
    });
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    if (title.isEmpty) {
      AppSnackbar.showInfo(context, 'Please enter a title');
      return;
    }

    if (message.isEmpty) {
      AppSnackbar.showInfo(context, 'Please enter a description');
      return;
    }

    unawaited(AppHaptics.mediumImpact());
    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final userId = user?.uid ?? '';
      final userName =
          user?.displayName ??
          (user?.email != null && user!.email!.contains('@')
              ? user.email!.split('@').first
              : 'PopVerse User');
      final userAvatar = user?.photoURL ?? '';

      final duplicate = FeedbackDuplicateDetector.findDuplicate(
        existingItems: widget.existingItems,
        title: title,
        description: message,
        category: _selectedCategory,
      );
      if (duplicate != null) {
        if (mounted) setState(() => _isSubmitting = false);
        AppSnackbar.showInfo(
          context,
          'A matching feedback item already exists. Add an upvote or comment instead.',
        );
        return;
      }

      final remainingCooldown = await _submissionGuard.remainingCooldown(userId);
      if (!mounted) return;
      if (remainingCooldown != null) {
        setState(() => _isSubmitting = false);
        AppSnackbar.showInfo(
          context,
          'Please wait ${remainingCooldown.inSeconds + 1}s before submitting again.',
        );
        return;
      }

      String appVersion = 'v1.0.0';
      try {
        final info = await PackageInfo.fromPlatform();
        appVersion = 'v${info.version}+${info.buildNumber}';
      } catch (_) {}

      final newItem = await _repository.submitFeedback(
        title: title,
        description: message,
        category: _selectedCategory,
        severity: _selectedCategory == FeedbackCategory.bug ? _selectedSeverity : null,
        localMediaPaths: _attachedMedia.map((f) => f.path).toList(),
        userId: userId,
        userName: userName,
        userAvatar: userAvatar,
        appVersion: appVersion,
      );

      await _submissionGuard.recordSubmission(userId);
      if (mounted) {
        widget.onSubmit?.call(newItem);
        Navigator.of(context).pop(newItem);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        debugPrint('SubmitFeedbackPage: submit failed: $e');
        final error = e.toString().toLowerCase();
        final errorMessage =
            error.contains('cloudinary') || error.contains('failed to upload image')
            ? 'Couldn\'t upload your images. Try again, or send without them.'
            : 'Couldn\'t send your feedback. Please try again.';
        AppSnackbar.showError(context, errorMessage);
      }
    }
  }

  InputDecoration _fieldDecoration(BuildContext context, {required String hintText}) {
    final borderColor = context.palette.border;
    final primaryColor = context.primary;
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppTextStyles.sm.copyWith(color: context.textTertiary),
      filled: true,
      fillColor: context.palette.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: primaryColor, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = context.palette.border;

    return PopScope(
      canPop: !_isSubmitting,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            leading: AppBackButton(
              onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            ),
            titleSpacing: 0,
            title: Text(
              'Send feedback',
              style: AppTextStyles.xl.copyWith(
                color: context.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Category segmented control
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xxs),
                          decoration: BoxDecoration(
                            color: context.palette.surfaceInset,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(
                              color: borderColor.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            children: [
                              _buildCategoryTab(FeedbackCategory.bug, 'Bug'),
                              _buildCategoryTab(FeedbackCategory.feature, 'Feature'),
                              _buildCategoryTab(FeedbackCategory.improvement, 'Improvement'),
                            ],
                          ),
                        ),
                        AppSpacing.gapH16,

                        // Severity pills (Bug only)
                        if (_selectedCategory == FeedbackCategory.bug) ...[
                          Text(
                            'Severity',
                            style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                          ),
                          AppSpacing.gapH8,
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final severity in const ['Minor', 'Major', 'Crash'])
                                _buildSeverityPill(severity),
                            ],
                          ),
                          AppSpacing.gapH16,
                        ],

                        // Title input
                        Text(
                          'Title',
                          style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                        ),
                        AppSpacing.gapH8,
                        TextField(
                          controller: _titleController,
                          maxLength: 80,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          buildCounter: (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          style: AppTextStyles.sm.copyWith(color: context.textPrimary),
                          decoration: _fieldDecoration(
                            context,
                            hintText: _getTitlePlaceholder(),
                          ),
                        ),
                        AppSpacing.gapH16,

                        // Description input
                        Text(
                          'Description',
                          style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
                        ),
                        AppSpacing.gapH8,
                        TextField(
                          controller: _messageController,
                          maxLength: 500,
                          minLines: 4,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          buildCounter: (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                          style: AppTextStyles.sm.copyWith(
                            color: context.textPrimary,
                            height: 1.45,
                          ),
                          decoration: _fieldDecoration(
                            context,
                            hintText: _getMessagePlaceholder(),
                          ),
                        ),
                        AppSpacing.gapH16,

                        // Add media button
                        Material(
                          color: Colors.transparent,
                          child: Ink(
                            decoration: BoxDecoration(
                              color: context.palette.surface,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: borderColor),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              onTap: _isSubmitting ? null : _pickGalleryMedia,
                              child: SizedBox(
                                height: 48,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                      color: _attachedMedia.length >= 5
                                          ? context.textTertiary
                                          : context.textPrimary,
                                    ),
                                    AppSpacing.gapW8,
                                    Text(
                                      'Add media (up to 5)',
                                      style: AppTextStyles.smBold.copyWith(
                                        color: _attachedMedia.length >= 5
                                            ? context.textTertiary
                                            : context.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Attached media thumbnails
                        if (_attachedMedia.isNotEmpty) ...[
                          AppSpacing.gapH12,
                          SizedBox(
                            height: 76,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _attachedMedia.length,
                              separatorBuilder: (_, _) => AppSpacing.gapW8,
                              itemBuilder: (context, index) {
                                final file = _attachedMedia[index];
                                return Stack(
                                  children: [
                                    GestureDetector(
                                      onTap: () => FeedbackImageViewer.show(
                                        context,
                                        mediaItems: _attachedMedia
                                            .map((f) => FeedbackMedia(path: f.path, isLocal: true))
                                            .toList(),
                                        initialIndex: index,
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(AppRadius.sm),
                                        child: Container(
                                          width: 76,
                                          height: 76,
                                          decoration: BoxDecoration(
                                            color: context.palette.surfaceElevated,
                                            border: Border.all(color: borderColor),
                                          ),
                                          child: kIsWeb
                                              ? Image.network(
                                                  file.path,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => const Icon(
                                                    Icons.broken_image_outlined,
                                                    color: AppColors.textTertiary,
                                                    size: 22,
                                                  ),
                                                )
                                              : Image.file(
                                                  File(file.path),
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) => const Icon(
                                                    Icons.broken_image_outlined,
                                                    color: AppColors.textTertiary,
                                                    size: 22,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: () => _removeMedia(index),
                                        child: Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: AppColors.error,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            color: AppColors.textOnPrimary,
                                            size: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Pinned submit button
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.primary,
                        foregroundColor: context.onPrimary,
                        disabledBackgroundColor: context.primary.withValues(alpha: 0.6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      child: _isSubmitting
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator.adaptive(
                                valueColor: AlwaysStoppedAnimation<Color>(context.onPrimary),
                                strokeWidth: 2.2,
                              ),
                            )
                          : Text(
                              _getSubmitButtonText(),
                              style: AppTextStyles.smBold.copyWith(letterSpacing: 0.2),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryTab(FeedbackCategory category, String label) {
    final isSelected = _selectedCategory == category;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          unawaited(AppHaptics.selectionClick());
          setState(() => _selectedCategory = category);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 36,
          decoration: BoxDecoration(
            color: isSelected ? context.palette.surfaceOverlay : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: (isSelected ? AppTextStyles.smBold : AppTextStyles.smMedium).copyWith(
              color: isSelected
                  ? context.textPrimary
                  : context.textPrimary.withValues(alpha: 0.72),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSeverityPill(String label) {
    final isSelected = _selectedSeverity == label;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? context.textPrimary : context.palette.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: isSelected ? context.textPrimary : context.palette.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            unawaited(AppHaptics.selectionClick());
            setState(() => _selectedSeverity = label);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              label,
              style: (isSelected ? AppTextStyles.xsBold : AppTextStyles.xsMedium).copyWith(
                color: isSelected ? context.palette.background : context.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getTitlePlaceholder() {
    switch (_selectedCategory) {
      case FeedbackCategory.bug:
        return 'e.g. Episode alert not arriving';
      case FeedbackCategory.feature:
        return 'e.g. Filter Explore by streaming service';
      case FeedbackCategory.improvement:
        return 'e.g. Sort lists by release date';
    }
  }

  String _getMessagePlaceholder() {
    switch (_selectedCategory) {
      case FeedbackCategory.bug:
        return 'What happened, and what did you expect?';
      case FeedbackCategory.feature:
        return 'Describe how this feature should work...';
      case FeedbackCategory.improvement:
        return 'Tell us what can be improved and how...';
    }
  }

  String _getSubmitButtonText() {
    switch (_selectedCategory) {
      case FeedbackCategory.bug:
        return 'Submit bug report';
      case FeedbackCategory.feature:
        return 'Submit feature idea';
      case FeedbackCategory.improvement:
        return 'Submit improvement';
    }
  }
}
