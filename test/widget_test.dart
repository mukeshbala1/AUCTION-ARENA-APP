import 'package:flutter_test/flutter_test.dart';
import 'package:auction_arena/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AuctionArenaApp());
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.byType(AuctionArenaApp), findsOneWidget);
  });
}
