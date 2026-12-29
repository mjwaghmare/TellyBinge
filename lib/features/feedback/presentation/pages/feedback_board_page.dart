import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/widgets/auth_required_view.dart';
import '../../domain/models/feedback_item.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../../data/repositories/feedback_repository_impl.dart';
import '../cubit/feedback_cubit.dart';
import '../cubit/feedback_state.dart';
import '../widgets/feedback_card.dart';
import 'feedback_details_page.dart';
import 'submit_feedback_page.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/theme/app_radius.dart';

class FeedbackBoardPage extends StatefulWidget {
  final FeedbackRepository? feedbackRepository;

  /// Defaults to [FirebaseAuth.instance]; tests pass their own.
  final FirebaseAuth? auth;

  const FeedbackBoardPage({super.key, this.feedbackRepository, this.auth});

  @override
  State<FeedbackBoardPage> createState() => _FeedbackBoardPageState();
}

class _FeedbackBoardPageState extends State<FeedbackBoardPage> {
  late final FeedbackRepository _repository;
  late final FirebaseAuth _auth;
  late final FeedbackCubit _feedbackCubit;
  StreamSubscription<User?>? _authSubscription;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  String _currentUserId = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _repository = widget.feedbackRepository ?? FeedbackRepositoryImpl();
    _auth = widget.auth ?? FirebaseAuth.instance;
    _feedbackCubit = FeedbackCubit(feedbackRepository: _repository);
    _currentUserId = _auth.currentUser?.uid ?? '';

    if (_currentUserId.isNotEmpty) {
      _feedbackCubit.loadFeedbacks(currentUserId: _currentUserId);
    }

    _authSubscription = _auth.authStateChanges().listen((user) {
      if (!mounted) return;
      final newUid = user?.uid ?? '';
      if (newUid != _currentUserId) {
        setState(() => _currentUserId = newUid);
        if (newUid.isNotEmpty) {
          _feedbackCubit.loadFeedbacks(currentUserId: newUid);
        } else {
          _feedbackCubit.clear();
        }
      }
    });
  }

  void _retryLoading() {
    _feedbackCubit.loadFeedbacks(currentUserId: _currentUserId);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _feedbackCubit.close();
    _searchController.dispose();
    super.dispose();
  }

  List<FeedbackItem> _filterItems(List<FeedbackItem> source) {
    return source.where((item) {
        // Category filter
        final matchesFilter = switch (_selectedFilter) {
          'Bug' => item.category == FeedbackCategory.bug,
          'Feature' => item.category == FeedbackCategory.feature,
          'Improvement' => item.category == FeedbackCategory.improvement,
          _ => true,
        };

        // Search filter
        final matchesSearch =
            _searchQuery.isEmpty ||
            item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            item.description.toLowerCase().contains(_searchQuery.toLowerCase());

        return matchesFilter && matchesSearch;
      }).toList()
      ..sort((a, b) => b.votes.compareTo(a.votes)); // Sorted by top voted
  }

  Future<void> _handleUpvote(FeedbackItem item) async {
    if (_currentUserId.isEmpty) {
      AppSnackbar.showInfo(
        context,
        'Please sign in to vote on feedback.',
      );
      return;
    }

    if (item.userId == _currentUserId && item.isUpvoted) {
      unawaited(AppHaptics.lightImpact());
      AppSnackbar.showInfo(
        context,
        'You created this feedback — your upvote is permanent.',
      );
      return;
    }

    unawaited(AppHaptics.mediumImpact());
    try {
      await _feedbackCubit.toggleVote(item: item, userId: _currentUserId);
    } catch (_) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Failed to update your vote. Please try again.',
        );
      }
    }
  }

  void _openSubmitSheet(List<FeedbackItem> existingItems) {
    AppHaptics.lightImpact();
    if (_auth.currentUser == null) {
      AuthRequiredBottomSheet.show(
        context,
        title: 'Sign in to share feedback',
        subtitle: 'Use your account to submit ideas, bugs, and improvements.',
        icon: Icons.feedback_outlined,
      );
      return;
    }
    SubmitFeedbackPage.show(
      context,
      feedbackRepository: _repository,
      existingItems: existingItems,
      onSubmit: (newItem) {
        AppSnackbar.showSuccess(
          context,
          'Feedback submitted successfully!',
          duration: const Duration(seconds: 2),
        );
      },
    );
  }

  Future<void> _handleRefresh() async {
    unawaited(AppHaptics.lightImpact());
    final completer = Completer<void>();
    _feedbackCubit.loadFeedbacks(
      currentUserId: _currentUserId,
      refreshCompleter: completer,
    );

    await Future.any([
      completer.future,
      Future.delayed(const Duration(milliseconds: 1500)),
    ]);
  }

  @override
  Widget build(BuildContext context) {

    if (_currentUserId.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          leading: const AppBackButton(),
          titleSpacing: 0,
          title: Text(
            'Feedback',
            style: AppTextStyles.xl.copyWith(
              color: context.textPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          centerTitle: false,
        ),
        body: const AuthRequiredView(
          icon: Icons.rate_review_outlined,
          badge: 'Community',
          title: 'Community Feedback',
          subtitle:
              'Sign in to explore community suggestions, report bugs, and vote on what gets built next.',
          features: [
            'Vote on feature requests and ideas',
            'Submit bugs with screenshot attachments',
            'Join discussions with the community',
          ],
        ),
      );
    }

    return BlocBuilder<FeedbackCubit, FeedbackState>(
      bloc: _feedbackCubit,
      builder: (context, state) {
        final allItems = state is FeedbackLoaded
            ? state.items
            : const <FeedbackItem>[];
        final pendingVoteIds = state is FeedbackLoaded
            ? state.pendingVoteIds
            : const <String>{};
        final isLoading =
            state is FeedbackLoading || state is FeedbackInitial;
        final loadFailed = state is FeedbackError;
        final items = _filterItems(allItems);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            leading: const AppBackButton(),
            titleSpacing: 0,
            title: Text(
              'Feedback',
              style: AppTextStyles.xl.copyWith(
                color: context.textPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            centerTitle: false,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: IconButton(
                  tooltip: 'Submit feedback',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 40, height: 40),
                  onPressed: () => _openSubmitSheet(allItems),
                  icon: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: context.textPrimary,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: isLoading && allItems.isEmpty
                ? Skeletonizer(
                    enabled: true,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 5,
                      separatorBuilder: (_, _) => AppSpacing.gapH12,
                      itemBuilder: (_, _) => Container(
                        height: 84,
                        decoration: BoxDecoration(
                          color: context.palette.surface,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  )
                : loadFailed && allItems.isEmpty
                ? AppErrorView(
                    failure: const ServerFailure(
                      'Check your connection, then try again.',
                    ),
                    title: 'Couldn\'t load feedback',
                    onRetry: _retryLoading,
                  )
                : Column(
                    children: [
                      // Nothing to search or filter on an empty board.
                      if (allItems.isNotEmpty) ...[
                        // 1. Search Bar
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: context.palette.surface,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: context.palette.border,
                                width: 1.0,
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value;
                                });
                              },
                              style: AppTextStyles.sm.copyWith(
                                color: context.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Search ideas and bugs',
                                hintStyle: AppTextStyles.sm.copyWith(
                                  color: context.textTertiary,
                                ),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Clear search',
                                        icon: Icon(
                                          Icons.cancel_rounded,
                                          color: context.textTertiary,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            _searchQuery = '';
                                          });
                                        },
                                      )
                                    : null,
                                filled: false,
                                fillColor: Colors.transparent,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.sm,
                                ),
                              ),
                            ),
                          ),
                        ),

                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              _buildFilterChip('All'),
                              AppSpacing.gapW8,
                              _buildFilterChip('Bug', label: 'Bugs'),
                              AppSpacing.gapW8,
                              _buildFilterChip('Feature', label: 'Features'),
                              AppSpacing.gapW8,
                              _buildFilterChip(
                                'Improvement',
                                label: 'Improvements',
                              ),
                            ],
                          ),
                        ),

                        AppSpacing.gapH4,
                      ],

                      // 3. Feedback Feed List with Pull-to-Refresh
                      Expanded(
                        child: RefreshIndicator.adaptive(
                          onRefresh: _handleRefresh,
                          color: context.primary,
                          child: items.isEmpty
                              ? _buildEmptyState(allItems)
                              : ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  itemCount: items.length,
                                  itemBuilder: (context, index) {
                                    final item = items[index];
                                    return FeedbackCard(
                                      item: item,
                                      isVotePending: pendingVoteIds.contains(
                                        item.id,
                                      ),
                                      onUpvote: () => _handleUpvote(item),
                                      onTap: () async {
                                        unawaited(AppHaptics.lightImpact());
                                        final updated =
                                            await Navigator.push<FeedbackItem>(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    FeedbackDetailsPage(
                                                      item: item,
                                                      feedbackRepository:
                                                          _repository,
                                                    ),
                                              ),
                                            );
                                        if (updated != null) {
                                          _feedbackCubit.replaceItem(updated);
                                        }
                                      },
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  // --- SUB WIDGETS ---

  Widget _buildFilterChip(String filterKey, {String? label}) {
    final isSelected = _selectedFilter == filterKey;
    final displayLabel = label ?? filterKey;
    final textColor = isSelected ? context.palette.background : context.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          unawaited(AppHaptics.selectionClick());
          setState(() {
            _selectedFilter = filterKey;
          });
        },
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: isSelected ? context.textPrimary : context.palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: isSelected ? context.textPrimary : context.palette.border,
              width: 1.0,
            ),
          ),
          child: Text(
            displayLabel,
            style: (isSelected ? AppTextStyles.xsBold : AppTextStyles.xsMedium).copyWith(
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(List<FeedbackItem> allItems) {
    final isFiltering =
        allItems.isNotEmpty &&
        (_selectedFilter != 'All' || _searchQuery.isNotEmpty);

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: isFiltering
            ? AppEmptyState(
                icon: Icons.search_off_rounded,
                title: _searchQuery.isNotEmpty
                    ? 'No matching feedback'
                    : 'No ${_selectedFilter.toLowerCase()} feedback yet',
                body: _searchQuery.isNotEmpty
                    ? 'Try adjusting your search terms or filter.'
                    : 'There is no feedback in this category yet.',
                primaryLabel: 'Reset filters',
                onPrimary: () {
                  setState(() {
                    _selectedFilter = 'All';
                    _searchController.clear();
                    _searchQuery = '';
                  });
                },
                compact: true,
              )
            : AppEmptyState(
                icon: Icons.mark_chat_unread_outlined,
                title: 'No feedback yet',
                body:
                    'Be the first to share an idea, report an issue, or suggest improvements.',
                primaryLabel: 'Submit feedback',
                onPrimary: () => _openSubmitSheet(allItems),
                compact: true,
              ),
      ),
    );
  }
}
