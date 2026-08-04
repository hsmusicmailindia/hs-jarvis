import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hs_music_ai/app.dart';

void main() {
  testWidgets('HS MUSIC AI launches the main dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const HsMusicApp());
    await tester.pumpAndSettle();

    expect(find.text('HS MUSIC'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Smart inbox'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reminder settings'), 300);
    expect(find.text('Reminder settings'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Student account'));
    await tester.pumpAndSettle();

    expect(find.text('Student Login'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Learning dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Learning dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('My Learning Plan'), findsOneWidget);
    expect(find.text('Today’s learning plan'), findsOneWidget);
    expect(find.byTooltip('Edit learning plan'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();

    expect(find.text('Your Personal Coach'), findsOneWidget);

    await tester.tap(find.text('Artist'));
    await tester.pumpAndSettle();

    expect(find.text('HS Artist Score AI'), findsOneWidget);
    expect(find.text('Voice DNA Pro'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    for (var index = 0; index < 6; index++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('HS MUSIC Learning'));
    await tester.pumpAndSettle();

    expect(find.text('Complete course library'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Assignments'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('HS MUSIC Community'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HS MUSIC Community'));
    await tester.pumpAndSettle();

    expect(find.text('Community Leaderboard'), findsOneWidget);
    expect(find.text('Challenges'), findsOneWidget);
    expect(find.text('BlueMoon'), findsOneWidget);
    expect(find.text('Competitions'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('HS MUSIC Business'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HS MUSIC Business'));
    await tester.pumpAndSettle();

    expect(find.text('Student ERP'), findsWidgets);
    expect(find.text('Teachers'), findsOneWidget);
    expect(find.text('Parents'), findsOneWidget);
    expect(find.text('Certificates'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('HS MUSIC Cloud AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HS MUSIC Cloud AI'));
    await tester.pumpAndSettle();

    expect(find.text('Cloud AI'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);

    await tester.tap(find.text('Devices'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rename device'));
    await tester.pumpAndSettle();
    expect(find.text('Name this device'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'My test phone');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('My test phone'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Studios'));
    await tester.pumpAndSettle();

    expect(find.text('Open AI Creator'), findsOneWidget);
    await tester.tap(find.text('Open AI Creator'));
    await tester.pumpAndSettle();

    expect(find.text('AI Music Studio'), findsOneWidget);
    expect(find.text('Original Idea'), findsOneWidget);
    expect(find.text('Generate playable music'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    for (var index = 0; index < 4; index++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Tanpura Studio'));
    await tester.pumpAndSettle();

    expect(find.text('Smart Tanpura'), findsOneWidget);
    expect(find.text('Choose your Sa'), findsOneWidget);
    expect(find.text('Start Tanpura'), findsOneWidget);
  });
}
