import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_nav_buttons.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../cubit/custom_lists_cubit.dart';

/// Full-screen form to create a new custom list or edit an existing one.
class CreateListPage extends StatefulWidget {
  const CreateListPage({
    super.key,
    this.listId,
    this.initialName,
    this.initialDescription,
  });

  final String? listId;
  final String? initialName;
  final String? initialDescription;

  static Future<String?> show(
    BuildContext context, {
    String? listId,
    String? initialName,
    String? initialDescription,
  }) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => CreateListPage(
          listId: listId,
          initialName: initialName,
          initialDescription: initialDescription,
        ),
      ),
    );
  }

  @override
  State<CreateListPage> createState() => _CreateListPageState();
}

class _CreateListPageState extends State<CreateListPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  bool _isLoading = false;

  bool get isEditing => widget.listId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _descriptionController = TextEditingController(text: widget.initialDescription ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      AppSnackbar.showInfo(context, 'Please enter a list name');
      return;
    }

    final authState = context.read<AuthCubit>().state;
    if (authState is! Authenticated) {
      AppSnackbar.showError(context, 'You must be logged in');
      return;
    }

    setState(() => _isLoading = true);
    unawaited(AppHaptics.mediumImpact());

    final customListsCubit = context.read<CustomListsCubit>();
    if (isEditing) {
      final success = await customListsCubit.updateList(
        uid: authState.user.uid,
        listId: widget.listId!,
        name: name,
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (success) {
        AppSnackbar.showSuccess(context, 'List updated');
        Navigator.of(context).pop(widget.listId);
      }
      // Errors are surfaced once by ShellNavigationPage via CustomListsCubit.failureStream.
    } else {
      final newListId = await customListsCubit.createList(
        uid: authState.user.uid,
        name: name,
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (newListId != null) {
        AppSnackbar.showSuccess(context, 'List created');
        Navigator.of(context).pop(newListId);
      }
      // Errors are surfaced once by ShellNavigationPage via CustomListsCubit.failureStream.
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
    final primaryColor = context.primary;
    final borderColor = context.palette.border;

    return PopScope(
      canPop: !_isLoading,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: AppBackButton(
            onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          ),
          titleSpacing: 0,
        title: Text(
          isEditing ? 'Edit list' : 'New list',
          style: AppTextStyles.xl.copyWith(
            color: context.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'List name',
                style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
              ),
              AppSpacing.gapH8,
              TextField(
                controller: _nameController,
                autofocus: true,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                style: AppTextStyles.md.copyWith(color: context.textPrimary),
                decoration: _fieldDecoration(context, hintText: 'e.g. Weekend marathon'),
              ),
              AppSpacing.gapH20,
              Text(
                'Description (optional)',
                style: AppTextStyles.smBold.copyWith(color: context.textPrimary),
              ),
              AppSpacing.gapH8,
              TextField(
                controller: _descriptionController,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                minLines: 4,
                maxLines: 5,
                style: AppTextStyles.md.copyWith(color: context.textPrimary),
                decoration: _fieldDecoration(context, hintText: 'What is this list about?'),
              ),
              AppSpacing.gapH24,
              // Disabled until a name is entered. The disabled state uses a
              // neutral fill + secondary-text label so it reads as inactive.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _nameController,
                builder: (context, value, _) {
                  final hasName = value.text.trim().isNotEmpty;
                  final onPrimary = context.onPrimary;
                  return SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: (_isLoading || !hasName) ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: onPrimary,
                        disabledBackgroundColor: _isLoading ? primaryColor : borderColor,
                        disabledForegroundColor: _isLoading ? onPrimary : context.textSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator.adaptive(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(onPrimary),
                              ),
                            )
                          : Text(
                              isEditing ? 'Save changes' : 'Create list',
                              style: AppTextStyles.smBold.copyWith(letterSpacing: 0.3),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
