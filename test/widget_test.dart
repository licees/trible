import 'package:flutter_test/flutter_test.dart';

import 'package:rssi_tracker_new/data/fake_tag_repository.dart';
import 'package:rssi_tracker_new/main.dart';
import 'package:rssi_tracker_new/state/tag_store.dart';

void main() {
  testWidgets('tag list renders the seeded tags', (WidgetTester tester) async {
    final store = TagStore(FakeTagRepository());

    await tester.pumpWidget(RssiTrackerApp(store: store));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tags'), findsOneWidget);
    expect(find.text('Toolbox Tag'), findsOneWidget);
  });
}
