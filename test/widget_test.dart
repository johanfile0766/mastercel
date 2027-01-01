import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/features/scientific/scientific_screen.dart';
import 'package:omni_calc_offline/main.dart';

void main() {
  testWidgets('OmniCalcOfflineApp renders shell and global memory chip',
      (WidgetTester tester) async {
    await tester.pumpWidget(const OmniCalcOfflineApp());
    await tester.pumpAndSettle();

    expect(find.text('M: 0'), findsOneWidget);
    expect(find.text('เครื่องคิดเลขพื้นฐาน'), findsWidgets);

    // Open top-right Settings sheet
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('การตั้งค่า'), findsOneWidget);
    expect(find.text('สีหลักของแอป (Accent Color)'), findsOneWidget);
  });

  testWidgets(
      'ScientificScreen renders Casio 991 & Modern Dark without overflow on compact 360x640 phone with AppBar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.2),
          ),
          child: Scaffold(
            appBar: AppBar(title: const Text('วิทยาศาสตร์')),
            body: ScientificScreen(
              memoryValue: '0',
              onSendToMemory: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Casio 991 layout — verify zero duplicates & reciprocal trig
    expect(find.text('SHIFT'), findsOneWidget);
    expect(find.text('S⇔D'), findsOneWidget);
    expect(find.text('Casio 991'), findsOneWidget);
    expect(find.text('Ans'), findsOneWidget);
    expect(find.text('10ˣ'), findsOneWidget);
    expect(find.text('x!'), findsOneWidget);
    expect(find.text('sec'), findsOneWidget);
    expect(find.text('cosec'), findsOneWidget);
    expect(find.text('cot'), findsOneWidget);

    // Switch to Modern Dark layout
    await tester.tap(find.text('Casio 991'));
    await tester.pumpAndSettle();
    expect(find.text('Modern Dark'), findsOneWidget);
    expect(find.text('Inv'), findsOneWidget);
  });
}
