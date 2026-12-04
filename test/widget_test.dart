import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slapcards/main.dart';

void main() {
  testWidgets('home opens interactive tutorial and setup', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp(enableAudio:false));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-play')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-play')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tutorial-action')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tutorial-action')));
    await tester.pumpAndSettle();
    expect(find.text('Continue'),findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Choose difficulty'),findsOneWidget);
    await tester.scrollUntilVisible(find.text('Start match'),200);
    await tester.tap(find.text('Start match'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('play-0')),findsOneWidget);
    expect(find.byKey(const ValueKey('slap-0')),findsOneWidget);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Resume'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
