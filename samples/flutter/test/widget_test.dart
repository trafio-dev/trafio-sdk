import 'package:flutter_test/flutter_test.dart';
import 'package:trafio_flutter_sample/demo_scenarios.dart';
import 'package:trafio_flutter_sample/main.dart';

void main() {
  testWidgets('sample home renders scenario list and run all', (tester) async {
    await tester.pumpWidget(const TrafioSampleApp());
    expect(find.text('Trafio SDK demo'), findsOneWidget);
    expect(find.text('Run all'), findsOneWidget);
    expect(find.text('${DemoScenarios.all.first.id} ${DemoScenarios.all.first.label}'), findsOneWidget);
    expect(DemoScenarios.all.length, 14);
  });
}
