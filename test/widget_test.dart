import 'package:flutter_test/flutter_test.dart';
import 'package:iq_arena/app.dart';

void main() {
  testWidgets('IQ Crown app builds without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const IQArenaApp());
    expect(find.text('IQ Crown'), findsOneWidget);
  });
}
