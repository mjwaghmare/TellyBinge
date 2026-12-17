import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/lazy_indexed_stack.dart';

class _Tab extends StatefulWidget {
  const _Tab(this.name, this.built);
  final String name;
  final List<String> built;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  @override
  void initState() {
    super.initState();
    widget.built.add(widget.name);
  }

  @override
  Widget build(BuildContext context) => Text(widget.name);
}

void main() {
  late List<String> built;
  setUp(() => built = []);

  Widget stack(int index, {Set<int> eager = const {}}) => MaterialApp(
    home: LazyIndexedStack(
      index: index,
      eager: eager,
      children: [for (final n in ['a', 'b', 'c']) _Tab(n, built)],
    ),
  );

  testWidgets('builds a tab when first opened and keeps it', (tester) async {
    await tester.pumpWidget(stack(0));
    expect(built, ['a']);

    await tester.pumpWidget(stack(2));
    expect(built, ['a', 'c']);
    expect(find.text('c'), findsOneWidget);

    // Going back neither rebuilds the first tab from scratch nor drops it.
    await tester.pumpWidget(stack(0));
    await tester.pumpWidget(stack(2));
    expect(built, ['a', 'c']);
  });

  testWidgets('eager tabs are built while hidden', (tester) async {
    await tester.pumpWidget(stack(2, eager: {0}));
    expect(built, unorderedEquals(['a', 'c']));
    expect(find.text('a'), findsNothing);
  });
}
