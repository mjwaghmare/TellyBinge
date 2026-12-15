import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/widgets/no_storage_bucket.dart';

/// A tile the screen can take out and put back, as scrolling does, with
/// its open state owned by the screen (`initiallyExpanded`). Like the show
/// details page, it sits under a scroll view keyed `PageStorageKey
/// ('episodes_tab')`; page storage only saves under such a key, and every
/// season tile there shares that one slot.
class _Host extends StatefulWidget {
  const _Host({required this.bucket});

  final PageStorageBucket bucket;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool showTile = true;
  bool screenSaysOpen = false;

  void update({bool? show, bool? open}) => setState(() {
        showTile = show ?? showTile;
        screenSaysOpen = open ?? screenSaysOpen;
      });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: PageStorage(
          bucket: widget.bucket,
          child: ListView(
            key: const PageStorageKey('episodes_tab'),
            children: [
              if (showTile)
                ExpansionTile(
                  key: const ValueKey('season_1'),
                  initiallyExpanded: screenSaysOpen,
                  title: const Text('Season 1'),
                  children: const [Text('Episode 1')],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openThenRebuildClosed(WidgetTester tester) async {
  await tester.tap(find.text('Season 1'));
  await tester.pumpAndSettle();
  expect(find.text('Episode 1'), findsOneWidget);

  // The screen collapses it, the tile leaves and comes back.
  final state = tester.state<_HostState>(find.byType(_Host));
  state.update(open: false, show: false);
  await tester.pump();
  state.update(show: true);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a normal bucket brings back the stale open state', (tester) async {
    await tester.pumpWidget(_Host(bucket: PageStorageBucket()));
    await openThenRebuildClosed(tester);

    expect(find.text('Episode 1'), findsOneWidget, reason: 'the bug this bucket avoids');
  });

  testWidgets('NoStorageBucket lets the screen decide', (tester) async {
    await tester.pumpWidget(_Host(bucket: NoStorageBucket.instance));
    await openThenRebuildClosed(tester);

    expect(find.text('Episode 1'), findsNothing);
  });

  testWidgets('one shared instance that never returns saved data', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      KeyedSubtree(
        key: const PageStorageKey('k'),
        child: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        }),
      ),
    );
    final bucket = NoStorageBucket.instance;
    bucket.writeState(ctx, true);
    expect(bucket.readState(ctx), isNull);
    expect(identical(bucket, NoStorageBucket.instance), isTrue);
  });
}
