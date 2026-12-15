import 'package:flutter/widgets.dart';

/// A [PageStorageBucket] that remembers nothing.
///
/// Widgets such as [ExpansionTile] save their own state (open or closed) in
/// the nearest bucket and read it back whenever they are rebuilt from
/// scratch, for example after scrolling away and back. When the screen
/// already keeps that state itself, the saved copy goes stale and wins:
/// a tile collapsed by the screen comes back open. Wrapping those widgets
/// in `PageStorage(bucket: NoStorageBucket.instance, ...)` makes them
/// always start from what the screen tells them (`initiallyExpanded`).
class NoStorageBucket extends PageStorageBucket {
  NoStorageBucket._();

  /// Holds no data, so one instance serves every caller.
  static final NoStorageBucket instance = NoStorageBucket._();

  @override
  void writeState(BuildContext context, dynamic data, {Object? identifier}) {}

  @override
  dynamic readState(BuildContext context, {Object? identifier}) => null;
}
