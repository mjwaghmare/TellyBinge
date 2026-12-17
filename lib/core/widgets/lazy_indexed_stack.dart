import 'package:flutter/material.dart';

/// An [IndexedStack] that builds each child the first time it is shown, then
/// keeps it alive. Nothing in an unopened tab runs, loads or downloads.
class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.eager = const {},
  });

  final int index;
  final List<Widget> children;

  /// Children to build straight away, because they also do background work
  /// the rest of the app relies on.
  final Set<int> eager;

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final Set<int> _opened = {};

  @override
  Widget build(BuildContext context) {
    _opened
      ..add(widget.index)
      ..addAll(widget.eager);
    return IndexedStack(
      index: widget.index,
      children: [
        for (final (i, child) in widget.children.indexed)
          _opened.contains(i) ? child : const SizedBox.shrink(),
      ],
    );
  }
}
