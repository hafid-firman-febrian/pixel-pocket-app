import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/core/theme/app_color.dart';
import 'package:pixel_pocket/core/widgets/pixel_select_chip.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_model.dart';
import 'package:pixel_pocket/features/budgets/domain/models/budget_pace.dart';
import 'package:pixel_pocket/features/budgets/domain/models/daily_allowance.dart';
import 'package:pixel_pocket/features/budgets/presentation/controllers/budget_controller.dart';
import 'package:pixel_pocket/features/budgets/presentation/screens/widgets/budget_form_sheet.dart';
import 'package:pixel_pocket/features/budgets/presentation/states/budget_state.dart';
import 'package:pixel_pocket/features/categories/domain/models/category_model.dart';
import 'package:pixel_pocket/features/categories/presentation/states/category_state.dart';
import 'package:pixel_pocket/features/dashboard/presentation/states/dashboard_state.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixelarticons/pixel.dart';

const _december = SalaryPeriodModel(
  id: 7,
  name: 'December',
  startDate: '2026-12-25',
  endDate: '2027-01-24',
);

class _RecordingController extends BudgetController {
  _RecordingController(super.ref);

  final saved = <(int, Map<int, double>)>[];
  final savedPaces = <Map<int, BudgetPace>>[];
  final savedTargets = <double?>[];

  @override
  Future<void> saveForPeriod(
    int periodId,
    Map<int, double> amountsByCategory, {
    Map<int, BudgetPace> paces = const {},
    double? savingsTarget,
  }) async {
    saved.add((periodId, amountsByCategory));
    savedPaces.add(paces);
    savedTargets.add(savingsTarget);
  }
}

void main() {
  _RecordingController? created;
  _RecordingController controller() => created!;

  setUp(() => created = null);

  Future<void> open(
    WidgetTester tester, {
    double basis = 6000000,
    bool hidden = false,
    double width = 400,
    double savingsTarget = 0,
    double savedNet = 0,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          balanceHiddenProvider.overrideWith((ref) => hidden),
          dailyAllowanceProvider.overrideWith(
            (ref) async => DailyAllowance(
              mode: AllowanceMode.current,
              basis: basis,
              savedNet: savedNet,
            ),
          ),
          savingsTargetProvider.overrideWith(
            (ref, periodId) async => periodId == 7 ? savingsTarget : 0,
          ),
          categoriesProvider.overrideWith(
            (ref) async => const [
              CategoryModel(id: 1, name: 'Transport', type: 'expense'),
              CategoryModel(id: 2, name: 'Meal', type: 'expense'),
              CategoryModel(id: 3, name: 'Salary', type: 'income'),
              CategoryModel(id: 4, name: 'Coffee', type: 'expense'),
            ],
          ),
          budgetsForPeriodProvider.overrideWith(
            (ref, periodId) async => periodId == 7
                ? const [
                    BudgetModel(periodId: 7, categoryId: 2, amount: 900000),
                    BudgetModel(
                      periodId: 7,
                      categoryId: 4,
                      amount: 300000,
                      pace: BudgetPace.weekly,
                    ),
                  ]
                : const [],
          ),
          budgetControllerProvider.overrideWith(
            (ref) => created = _RecordingController(ref),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    BudgetFormSheet.show(context, period: _december),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder field(int categoryId) => find.descendant(
    of: find.byKey(ValueKey('budget-field-$categoryId')),
    matching: find.byType(TextFormField),
  );

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('SAVE BUDGET'));
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('lists expense categories with budgeted ones first', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('BUDGET · DECEMBER'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);
    expect(top(tester, 'Meal'), lessThan(top(tester, 'NO BUDGET')));
    expect(top(tester, 'Coffee'), lessThan(top(tester, 'NO BUDGET')));
    expect(top(tester, 'NO BUDGET'), lessThan(top(tester, 'Transport')));
    expect(find.text('900.000'), findsOneWidget);
    expect(find.text('300.000'), findsOneWidget);
  });

  testWidgets('saves filled amounts for the picked period only', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(field(1), '250000');
    await tester.enterText(field(4), '');
    await save(tester);

    final (periodId, amounts) = controller().saved.single;
    expect(periodId, 7);
    expect(amounts, {2: 900000, 1: 250000});
    expect(find.byType(BudgetFormSheet), findsNothing);
  });

  testWidgets('a zero amount removes the budget', (tester) async {
    await open(tester);

    await tester.enterText(field(2), '0');
    await save(tester);

    expect(controller().saved.single.$2, {4: 300000});
  });

  Finder chips(int categoryId) => find.descendant(
    of: find.byKey(ValueKey('budget-field-$categoryId')),
    matching: find.byType(PixelSelectChip),
  );

  String? selectedPace(WidgetTester tester, int categoryId) => tester
      .widgetList<PixelSelectChip>(chips(categoryId))
      .where((c) => c.selected)
      .map((c) => c.label)
      .singleOrNull;

  Future<void> pick(WidgetTester tester, int categoryId, String label) async {
    final chip = find.descendant(
      of: find.byKey(ValueKey('budget-field-$categoryId')),
      matching: find.text(label),
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pump();
  }

  testWidgets('pace choices only show for rows with an amount', (tester) async {
    await open(tester);

    expect(chips(2), findsNWidgets(3));
    expect(chips(1), findsNothing);

    await tester.ensureVisible(field(1));
    await tester.enterText(field(1), '250000');
    await tester.pump();

    expect(chips(1), findsNWidgets(3));
    expect(selectedPace(tester, 1), 'NONE');

    await tester.enterText(field(1), '0');
    await tester.pump();

    expect(chips(1), findsNothing);
  });

  testWidgets('stored paces are prefilled', (tester) async {
    await open(tester);

    expect(selectedPace(tester, 2), 'NONE');
    expect(selectedPace(tester, 4), 'WEEKLY');
  });

  testWidgets('saves the chosen pace of each budget', (tester) async {
    await open(tester);

    await pick(tester, 2, 'DAILY');
    expect(selectedPace(tester, 2), 'DAILY');
    await save(tester);

    expect(controller().savedPaces.single, {
      2: BudgetPace.daily,
      4: BudgetPace.weekly,
    });
  });

  testWidgets('a cleared budget is saved without its pace', (tester) async {
    await open(tester);

    await tester.enterText(field(4), '');
    await tester.pump();
    await save(tester);

    expect(controller().saved.single.$2.keys, [2]);
    expect(controller().savedPaces.single.keys, [2]);
  });

  testWidgets('retyping an amount keeps the pace that was picked', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(field(4), '');
    await tester.pump();
    await tester.enterText(field(4), '350000');
    await tester.pump();

    expect(selectedPace(tester, 4), 'WEEKLY');
  });

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  Future<void> type(WidgetTester tester, int categoryId, String amount) async {
    await tester.ensureVisible(field(categoryId));
    await tester.enterText(field(categoryId), amount);
    await tester.pump();
  }

  testWidgets('shows the total and how it compares with the period money', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('TOTAL BUDGET'), findsOneWidget);
    expect(find.text('Rp 1.200.000'), findsOneWidget);
    expect(
      find.text('of Rp 6.000.000 · Rp 4.800.000 unbudgeted'),
      findsOneWidget,
    );
  });

  testWidgets('the total follows what is typed', (tester) async {
    await open(tester);

    await type(tester, 1, '250000');

    expect(find.text('Rp 1.450.000'), findsOneWidget);
    expect(
      find.text('of Rp 6.000.000 · Rp 4.550.000 unbudgeted'),
      findsOneWidget,
    );

    await type(tester, 2, '');

    expect(find.text('Rp 550.000'), findsOneWidget);
  });

  testWidgets('budgeting all of the money is not over', (tester) async {
    await open(tester, basis: 1200000);

    const line = 'of Rp 1.200.000 · Rp 0 unbudgeted';
    expect(find.text(line), findsOneWidget);
    expect(colorOf(tester, 'Rp 1.200.000'), isNot(AppColors.expense));
  });

  testWidgets('going past the period money warns but can still be saved', (
    tester,
  ) async {
    await open(tester);

    await type(tester, 1, '6000000');

    const warning = "Over this period's money by Rp 1.200.000";
    expect(find.text(warning), findsOneWidget);
    expect(colorOf(tester, warning), AppColors.expense);
    expect(colorOf(tester, 'Rp 7.200.000'), AppColors.expense);
    expect(find.textContaining('unbudgeted'), findsNothing);

    await save(tester);

    expect(controller().saved.single.$2[1], 6000000);
  });

  testWidgets('hidden balances mask the comparison but not the total', (
    tester,
  ) async {
    await open(tester, hidden: true);

    expect(find.text('Rp 1.200.000'), findsOneWidget);
    expect(find.text('of Rp ****** · Rp ****** unbudgeted'), findsOneWidget);
    expect(find.textContaining('6.000.000'), findsNothing);

    await type(tester, 1, '6000000');

    const warning = "Over this period's money by Rp ******";
    expect(find.text(warning), findsOneWidget);
    expect(colorOf(tester, warning), AppColors.expense);
  });

  testWidgets('without period money only the total is shown', (tester) async {
    await open(tester, basis: 0);

    expect(find.text('Rp 1.200.000'), findsOneWidget);
    expect(find.textContaining('unbudgeted'), findsNothing);
    expect(find.textContaining("period's money"), findsNothing);
  });

  testWidgets('the total stays put while the list scrolls', (tester) async {
    await open(tester);
    tester.view.physicalSize = const Size(400, 500);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('TOTAL BUDGET'));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('TOTAL BUDGET')), before);
    expect(before.dy, lessThan(tester.getTopLeft(find.text('SAVE BUDGET')).dy));
  });

  Finder closeButton() => find.descendant(
    of: find
        .ancestor(
          of: find.text('BUDGET · DECEMBER'),
          matching: find.byType(Row),
        )
        .first,
    matching: find.byIcon(Pixel.close),
  );

  final closers = <String, Future<void> Function(WidgetTester)>{
    'the x button': (tester) => tester.tap(closeButton()),
    'a tap beside it on a wide screen': (tester) =>
        tester.tapAt(const Offset(10, 600)),
    'the back button': (tester) async {
      await tester.binding.handlePopRoute();
    },
  };

  Future<void> close(WidgetTester tester, [String by = 'the x button']) async {
    await closers[by]!(tester);
    await tester.pumpAndSettle();
  }

  final sheet = find.byType(BudgetFormSheet);
  final prompt = find.text('Discard changes?');

  double widthFor(String by) => by.contains('wide') ? 800 : 400;

  for (final by in closers.keys) {
    testWidgets('closing an untouched sheet with $by does not ask', (
      tester,
    ) async {
      await open(tester, width: widthFor(by));

      await close(tester, by);

      expect(prompt, findsNothing);
      expect(sheet, findsNothing);
    });

    testWidgets('closing a changed sheet with $by asks first', (tester) async {
      await open(tester, width: widthFor(by));
      await type(tester, 1, '250000');

      await close(tester, by);

      expect(prompt, findsOneWidget);
      expect(sheet, findsOneWidget);
    });
  }

  testWidgets('keep editing returns to the sheet with the changes', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 1, '250000');
    await close(tester);

    await tester.tap(find.text('KEEP EDITING'));
    await tester.pumpAndSettle();

    expect(prompt, findsNothing);
    expect(sheet, findsOneWidget);
    expect(find.text('250.000'), findsOneWidget);
  });

  testWidgets('dismissing the question keeps editing', (tester) async {
    await open(tester);
    await type(tester, 1, '250000');
    await close(tester);

    await tester.tapAt(const Offset(200, 5));
    await tester.pumpAndSettle();

    expect(prompt, findsNothing);
    expect(sheet, findsOneWidget);
  });

  testWidgets('discard closes the sheet without saving', (tester) async {
    await open(tester);
    await type(tester, 1, '250000');
    await close(tester);

    await tester.tap(find.text('DISCARD'));
    await tester.pumpAndSettle();

    expect(prompt, findsNothing);
    expect(sheet, findsNothing);
    expect(created, isNull);
  });

  testWidgets('changing only a pace counts as a change', (tester) async {
    await open(tester);
    await pick(tester, 2, 'DAILY');

    await close(tester);

    expect(prompt, findsOneWidget);
  });

  testWidgets('emptying a stored budget counts as a change', (tester) async {
    await open(tester);
    await type(tester, 2, '');

    await close(tester);

    expect(prompt, findsOneWidget);
  });

  testWidgets('going back to the stored values does not ask', (tester) async {
    await open(tester);
    await type(tester, 2, '500000');
    await pick(tester, 2, 'DAILY');
    await type(tester, 2, '900000');
    await pick(tester, 2, 'NONE');

    await close(tester);

    expect(prompt, findsNothing);
    expect(sheet, findsNothing);
  });

  testWidgets('a row that would not be saved is not a change', (tester) async {
    await open(tester);
    await type(tester, 1, '250000');
    await pick(tester, 1, 'DAILY');
    await type(tester, 1, '0');

    await close(tester);

    expect(prompt, findsNothing);
    expect(sheet, findsNothing);
  });

  testWidgets('saving changes does not ask', (tester) async {
    await open(tester);
    await type(tester, 1, '250000');

    await save(tester);

    expect(prompt, findsNothing);
    expect(sheet, findsNothing);
  });

  testWidgets('dragging the header down does not close the sheet', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 1, '250000');

    await tester.drag(find.text('BUDGET · DECEMBER'), const Offset(0, 600));
    await tester.pumpAndSettle();

    expect(sheet, findsOneWidget);
    expect(find.text('250.000'), findsOneWidget);
  });

  group('savings', () {
    Finder savingsField() => find.descendant(
      of: find.byKey(const ValueKey('savings-field')),
      matching: find.byType(TextFormField),
    );

    Future<void> typeSavings(WidgetTester tester, String text) async {
      await tester.enterText(savingsField(), text);
      await tester.pump();
    }

    testWidgets('the savings field sits above the categories', (
      tester,
    ) async {
      await open(tester);

      expect(find.text('SAVINGS'), findsOneWidget);
      expect(top(tester, 'SAVINGS'), lessThan(top(tester, 'Meal')));
    });

    testWidgets('a stored target is prefilled', (tester) async {
      await open(tester, savingsTarget: 1000000);

      expect(find.text('1.000.000'), findsOneWidget);
    });

    testWidgets('saves the typed target with the budgets', (tester) async {
      await open(tester);

      await typeSavings(tester, '1000000');
      await save(tester);

      expect(controller().saved.single.$1, 7);
      expect(controller().savedTargets.single, 1000000);
    });

    testWidgets('an emptied target is saved as none', (tester) async {
      await open(tester, savingsTarget: 1000000);

      await typeSavings(tester, '');
      await save(tester);

      expect(controller().savedTargets.single, 0);
    });

    testWidgets('changing the target asks before closing', (tester) async {
      await open(tester);
      await typeSavings(tester, '500000');

      await close(tester);

      expect(prompt, findsOneWidget);
      expect(sheet, findsOneWidget);
    });

    testWidgets('savings come out before the budgets', (tester) async {
      await open(tester, basis: 8500000);
      await type(tester, 1, '2100000');

      await typeSavings(tester, '1000000');

      expect(find.text('Rp 3.300.000'), findsOneWidget);
      expect(
        find.text(
          'of Rp 8.500.000 · Rp 1.000.000 savings · Rp 4.200.000 unbudgeted',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a transfer above the target is what is set aside', (
      tester,
    ) async {
      await open(tester, basis: 8500000, savedNet: 1500000);

      await typeSavings(tester, '1000000');

      expect(
        find.text(
          'of Rp 8.500.000 · Rp 1.500.000 savings · Rp 5.800.000 unbudgeted',
        ),
        findsOneWidget,
      );
    });

    testWidgets('savings and budgets using all the money are not over', (
      tester,
    ) async {
      await open(tester, basis: 2200000, savingsTarget: 1000000);

      expect(
        find.text('of Rp 2.200.000 · Rp 1.000.000 savings · Rp 0 unbudgeted'),
        findsOneWidget,
      );
      expect(colorOf(tester, 'Rp 1.200.000'), isNot(AppColors.expense));
    });

    testWidgets('going past the money after savings warns but saves', (
      tester,
    ) async {
      await open(tester, savingsTarget: 1000000);
      await type(tester, 1, '5000000');

      const warning = "Over this period's money by Rp 1.200.000";
      expect(find.text(warning), findsOneWidget);
      expect(colorOf(tester, warning), AppColors.expense);

      await save(tester);

      expect(controller().saved.single.$2[1], 5000000);
    });

    testWidgets('hidden balances mask the savings too', (tester) async {
      await open(tester, hidden: true, savingsTarget: 1000000);

      expect(
        find.text('of Rp ****** · Rp ****** savings · Rp ****** unbudgeted'),
        findsOneWidget,
      );
    });

    testWidgets('without period money only the total is shown', (
      tester,
    ) async {
      await open(tester, basis: 0, savingsTarget: 1000000);

      expect(find.textContaining('savings'), findsNothing);
      expect(find.textContaining('unbudgeted'), findsNothing);
    });
  });
}
