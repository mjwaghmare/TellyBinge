import 'package:equatable/equatable.dart';
import '../../../../core/models/app_icon_option.dart';

class AppIconState extends Equatable {
  final AppIconOption currentIcon;
  final bool isApplying;
  final bool isSupported;
  final String? errorMessage;

  const AppIconState({
    this.currentIcon = AppIconOption.defaultIcon,
    this.isApplying = false,
    this.isSupported = true,
    this.errorMessage,
  });

  AppIconState copyWith({
    AppIconOption? currentIcon,
    bool? isApplying,
    bool? isSupported,
    String? errorMessage,
  }) {
    return AppIconState(
      currentIcon: currentIcon ?? this.currentIcon,
      isApplying: isApplying ?? this.isApplying,
      isSupported: isSupported ?? this.isSupported,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        currentIcon,
        isApplying,
        isSupported,
        errorMessage,
      ];
}
