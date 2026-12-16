/// Corner radius scale. Use these instead of raw numbers.
class AppRadius {
  AppRadius._();

  /// Badges and tags, calendar cells.
  static const double xs = 4.0;

  /// Posters in lists, thumbnails, icon tiles, small buttons, swipeable rows.
  static const double sm = 8.0;

  /// The default: cards, buttons, inputs and bottom sheet corners.
  static const double md = 12.0;

  /// Large cards and hero artwork.
  static const double lg = 16.0;

  /// Dialogs and other large floating surfaces.
  static const double xl = 24.0;

  /// Fully round ends: pills, filter chips, count bubbles, progress bars,
  /// drag handles.
  static const double full = 999.0;
}
