import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/budgets/presentation/screens/widgets/allowance_hero_card.dart';
import 'package:pixelarticons/pixel.dart';
import 'package:skeletonizer/skeletonizer.dart';

const _current = DailyAllowance(
  mode: AllowanceMode.current,
  basis: 6000000,
  income: 6000000,
  spent: 4830000,
  remaining: 1170000,
  daysLeft: 9,
  totalDays: 30,
  dayIndex: 22,
  perDay: 130000,
);

Future<void> _pump(WidgetTester tester, DailyAllowance allowance) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            Scaffold(body: AllowanceHeroCard(allowance: allowance)),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const Scaffold(body: Text('SETTINGS PAGE')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(child: MaterialApp.router(routerConfig: router)),
  );
  await tester.pump();
}

Future<void> _reveal(WidgetTester tester) async {
  await tester.tap(find.byIcon(Pixel.eyeclosed));
  await tester.pump();
}

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('starts masked but always shows the per day figure', (
    tester,
  ) async {
    await _pump(tester, _current);

    expect(find.text('Rp 130.000 / day'), findsOneWidget);
    expect(find.text('9 days left · Rp ****** left'), findsOneWidget);
    expect(find.text('Day 22 of 30'), findsOneWidget);
    expect(find.text('Rp ******'), findsNWidgets(2));
    expect(find.textContaining('1.170.000'), findsNothing);
    expect(find.textContaining('6.000.000'), findsNothing);
    expect(find.textContaining('4.830.000'), findsNothing);
  });

  testWidgets('the eye reveals the other amounts', (tester) async {
    await _pump(tester, _current);

    await _reveal(tester);

    expect(find.text('9 days left · Rp 1.170.000 left'), findsOneWidget);
    expect(find.text('Rp 6.000.000'), findsOneWidget);
    expect(find.text('Rp 4.830.000'), findsOneWidget);
    expect(find.text('Rp 130.000 / day'), findsOneWidget);
  });

  testWidgets('one day left is singular', (tester) async {
    await _pump(
      tester,
      const DailyAllowance(
        mode: AllowanceMode.current,
        remaining: 80000,
        daysLeft: 1,
        totalDays: 30,
        dayIndex: 30,
        perDay: 80000,
      ),
    );

    expect(find.text('Rp 80.000 / day'), findsOneWidget);
    expect(find.textContaining('1 day left'), findsOneWidget);
  });

  testWidgets('overspending warns instead of showing a negative per day', (
    tester,
  ) async {
    await _pump(
      tester,
      const DailyAllowance(
        mode: AllowanceMode.current,
        basis: 6000000,
        spent: 6250000,
        remaining: -250000,
        daysLeft: 9,
        totalDays: 30,
        dayIndex: 22,
      ),
    );

    expect(find.text('Over by Rp 250.000'), findsOneWidget);
    expect(_colorOf(tester, 'Over by Rp 250.000'), AppColors.expense);
    expect(find.textContaining('/ day'), findsNothing);
    expect(find.text('9 days left'), findsOneWidget);
  });

  testWidgets('a finished period shows the daily average', (tester) async {
    await _pump(
      tester,
      const DailyAllowance(
        mode: AllowanceMode.past,
        basis: 4000000,
        spent: 4500000,
        remaining: -500000,
        totalDays: 30,
        dayIndex: 30,
        perDay: 150000,
      ),
    );

    expect(find.text('AVERAGE SPENDING'), findsOneWidget);
    expect(find.text('Rp 150.000 / day'), findsOneWidget);
    expect(find.text('30 days · Rp ****** left'), findsOneWidget);

    await _reveal(tester);

    const over = '30 days · over by Rp 500.000';
    expect(find.text(over), findsOneWidget);
    expect(_colorOf(tester, over), AppColors.expense);
  });

  testWidgets('an upcoming period shows the allowance over every day', (
    tester,
  ) async {
    await _pump(
      tester,
      const DailyAllowance(
        mode: AllowanceMode.upcoming,
        basis: 6000000,
        remaining: 6000000,
        daysLeft: 30,
        totalDays: 30,
        perDay: 200000,
      ),
    );

    expect(find.text('DAILY ALLOWANCE'), findsOneWidget);
    expect(find.text('Rp 200.000 / day'), findsOneWidget);
    expect(find.text('30 days · Rp ****** left'), findsOneWidget);
    expect(find.text('Day 0 of 30'), findsNothing);
  });

  testWidgets('without a period it invites to set one up in Settings', (
    tester,
  ) async {
    await _pump(
      tester,
      const DailyAllowance(mode: AllowanceMode.noPeriod, income: 100),
    );

    expect(find.textContaining('/ day'), findsNothing);
    expect(find.textContaining('No salary period'), findsOneWidget);

    await tester.tap(find.text('SET UP PERIOD'));
    await tester.pumpAndSettle();

    expect(find.text('SETTINGS PAGE'), findsOneWidget);
  });

  testWidgets('all periods shows a masked balance and no per day figure', (
    tester,
  ) async {
    await _pump(
      tester,
      const DailyAllowance(
        mode: AllowanceMode.allPeriods,
        income: 100000,
        spent: 140000,
        remaining: -40000,
      ),
    );

    expect(find.text('BALANCE · ALL PERIODS'), findsOneWidget);
    expect(find.textContaining('/ day'), findsNothing);
    expect(find.text('Rp ******'), findsNWidgets(3));

    await _reveal(tester);

    expect(find.text('-Rp 40.000'), findsOneWidget);
    expect(find.text('Rp 100.000'), findsOneWidget);
    expect(find.text('Rp 140.000'), findsOneWidget);
  });

  testWidgets('the loading state renders a skeleton', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: AllowanceHeroSkeleton())),
      ),
    );

    final skeleton = tester.widget<Skeletonizer>(
      find.byWidgetPredicate((w) => w is Skeletonizer),
    );
    expect(skeleton.enabled, isTrue);
    expect(find.byType(AllowanceHeroCard), findsOneWidget);
  });
}
