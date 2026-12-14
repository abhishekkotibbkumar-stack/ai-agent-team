import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_agent_team/main.dart';

void main() {
  testWidgets('AI Agent Team App smoke test & tabs verification', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AIAgentTeamApp());

    // Verify initial chat tab title
    expect(find.text('AI Agent Chat'), findsOneWidget);

    // Verify chat elements are present
    expect(find.byType(TextField), findsOneWidget);

    // Tap on Agents bottom navigation destination
    await tester.tap(find.text('Agents'));
    await tester.pumpAndSettle();

    // Verify Agents dashboard title and agent cards
    expect(find.text('Agent Team Dashboard'), findsOneWidget);
    expect(find.text('Team Leader'), findsOneWidget);
    expect(find.text('Researcher'), findsOneWidget);
    expect(find.text('Coder'), findsOneWidget);
    expect(find.text('Designer'), findsOneWidget);

    // Scroll down to reveal Tester card
    await tester.scrollUntilVisible(
      find.text('Tester'),
      100.0,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Tester'), findsOneWidget);

    // Tap on Settings bottom navigation destination
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // Verify Settings title
    expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
    expect(find.text('Backend Configuration'), findsOneWidget);
  });
}
