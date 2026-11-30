import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_pocket/features/salary_period/domain/models/salary_period_model.dart';
import 'package:pixel_pocket/features/salary_period/presentation/controllers/salary_period_controller.dart';
import 'package:pixel_pocket/features/salary_period/presentation/screens/widgets/salary_period_form_sheet.dart';

class _RecordingController extends SalaryPeriodController {
  _RecordingController(super.ref);

  final saved = <double?>[];

  @override
  Future<void> create({
    required String name,
    required String startDate,
    required String endDate,
    double? salaryAmount,
  }) async {
    saved.add(salaryAmount);
  }

  @override
  Future<void> update({
    required int id,
    required String name,
    required String startDate,
    required String endDate,
    double? salaryAmount,
  }) async {
    saved.add(salaryAmount);
  }
}

void main() {
  late _RecordingController controller;

  Future<void> open(WidgetTester tester, {SalaryPeriodModel? existing}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          salaryPeriodControllerProvider.overrideWith((ref) {
            controller = _RecordingController(ref);
            return controller;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    SalaryPeriodFormSheet.show(context, existing: existing),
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

  Future<void> save(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('an empty salary amount saves without a salary',
      (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Juli');
    await save(tester, 'SAVE PERIOD');
    expect(controller.saved, [null]);
  });

  testWidgets('a typed salary amount is grouped and saved as a number',
      (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Juli');
    await tester.enterText(find.byType(TextFormField).at(1), '7500000');
    await tester.pump();
    expect(find.text('7.500.000'), findsOneWidget);
    await save(tester, 'SAVE PERIOD');
    expect(controller.saved, [7500000.0]);
  });

  testWidgets('an existing salary is prefilled with thousands dots',
      (tester) async {
    await open(
      tester,
      existing: const SalaryPeriodModel(
        id: 1,
        name: 'Juli',
        startDate: '2026-07-01',
        endDate: '2026-07-31',
        salaryAmount: 8000000,
      ),
    );
    expect(find.text('8.000.000'), findsOneWidget);
    await save(tester, 'SAVE CHANGES');
    expect(controller.saved, [8000000.0]);
  });
}
