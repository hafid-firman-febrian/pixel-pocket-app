import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/widgets/pixel_expandable.dart';

Future<void> _pump(WidgetTester tester, {required bool expanded}) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PixelExpandable(
                expanded: expanded,
                child: const SizedBox(height: 100, child: Text('inside')),
              ),
              const Text('below'),
            ],
          ),
        ),
      ),
    );

double _belowTop(WidgetTester tester) =>
    tester.getTopLeft(find.text('below')).dy;

Future<void> _halfway(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

void main() {
  testWidgets('closed content takes no room and is not built', (tester) async {
    await _pump(tester, expanded: false);

    expect(find.text('inside'), findsNothing);
    expect(_belowTop(tester), 0);
  });

  testWidgets('content that starts open does not animate in', (tester) async {
    await _pump(tester, expanded: true);

    expect(_belowTop(tester), 100);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('opening grows the room step by step', (tester) async {
    await _pump(tester, expanded: false);

    await _pump(tester, expanded: true);
    await _halfway(tester);

    expect(find.text('inside'), findsOneWidget);
    expect(_belowTop(tester), inExclusiveRange(0, 100));

    await tester.pumpAndSettle();
    expect(_belowTop(tester), 100);
  });

  testWidgets('closing keeps the content until it has folded away', (
    tester,
  ) async {
    await _pump(tester, expanded: true);

    await _pump(tester, expanded: false);
    await _halfway(tester);

    expect(find.text('inside'), findsOneWidget);
    expect(_belowTop(tester), inExclusiveRange(0, 100));

    await tester.pumpAndSettle();
    expect(find.text('inside'), findsNothing);
    expect(_belowTop(tester), 0);
  });

  testWidgets('reversing midway carries on from where it is', (tester) async {
    await _pump(tester, expanded: false);
    await _pump(tester, expanded: true);
    await _halfway(tester);
    final midway = _belowTop(tester);

    await _pump(tester, expanded: false);
    await tester.pump();

    expect(_belowTop(tester), closeTo(midway, 1));
    await tester.pumpAndSettle();
    expect(_belowTop(tester), 0);
  });
}
