import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popverse/core/services/watch_region.dart';
import 'package:popverse/core/widgets/watch_providers_section.dart';

Map<String, dynamic> _service(String name) => {
  'flatrate': [
    {'provider_id': 9000, 'provider_name': name},
  ],
};

void main() {
  setUp(() => WatchRegion.setTimeZoneForTest('Asia/Kolkata'));
  tearDown(() => WatchRegion.setTimeZoneForTest(null));

  Future<void> pump(WidgetTester tester, Map<String, dynamic> results) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WatchProvidersSection(
              watchProvidersData: <String, dynamic>{'results': results},
            ),
          ),
        ),
      );

  testWidgets('shows the home country, not the phone language country', (
    tester,
  ) async {
    await pump(tester, {
      'US': _service('US service'),
      'GB': _service('UK service'),
      'IN': _service('Indian service'),
    });
    expect(find.text('In India'), findsOneWidget);
    expect(find.text('Indian service'), findsOneWidget);
    expect(find.text('US service'), findsNothing);
  });

  testWidgets('says so when it falls back to the United States', (
    tester,
  ) async {
    await pump(tester, {
      'GB': _service('UK service'),
      'US': _service('US service'),
    });
    expect(
      find.text('Not listed in India. Showing the United States.'),
      findsOneWidget,
    );
    expect(find.text('US service'), findsOneWidget);
  });

  testWidgets('never shows some other country', (tester) async {
    await pump(tester, {'GB': _service('UK service')});
    expect(find.text('Not listed in India yet.'), findsOneWidget);
    expect(find.text('UK service'), findsNothing);
  });

  testWidgets('shows nothing when no country has a service', (tester) async {
    await pump(tester, {'IN': <String, dynamic>{'link': 'x'}});
    expect(find.text('Where to watch'), findsNothing);
    expect(
      WatchProvidersSection.hasProviders(<String, dynamic>{
        'results': {'IN': <String, dynamic>{'link': 'x'}},
      }),
      isFalse,
    );
  });
}
