import 'package:flutter_test/flutter_test.dart';
import 'package:shortcore/data/models/short_report.dart';

void main() {
  group('weight shortage calculations', () {
    test('calculates shortage and percentage in grams', () {
      final result = calculateWeightDifference(
        expected: 500,
        measured: 425,
        unit: 'g',
      );

      expect(result.shortageGrams, 75);
      expect(result.percentage, 15);
      expect(result.isShort, isTrue);
      expect(result.isValid, isTrue);
    });

    test('converts kilograms to grams', () {
      final result = calculateWeightDifference(
        expected: 1,
        measured: 0.9,
        unit: 'kg',
      );

      expect(result.expectedGrams, 1000);
      expect(result.measuredGrams, 900);
      expect(result.shortageGrams, closeTo(100, 0.0001));
      expect(result.percentage, closeTo(10, 0.0001));
    });

    test('does not calculate a shortage when weight is equal or greater', () {
      for (final measured in [500.0, 550.0]) {
        final result = calculateWeightDifference(
          expected: 500,
          measured: measured,
          unit: 'g',
        );
        expect(result.shortageGrams, 0);
        expect(result.percentage, 0);
        expect(result.isShort, isFalse);
      }
    });

    test('rejects a zero expected weight', () {
      final result = calculateWeightDifference(
        expected: 0,
        measured: 10,
        unit: 'g',
      );

      expect(result.isValid, isFalse);
      expect(result.percentage, 0);
    });
  });

  test('report data round-trips and remains editable', () {
    final created = DateTime(2026, 12, 29);
    final report = ShortReport(
      id: 'report-1',
      shopName: 'Corner Shop',
      address: '1 Market Road',
      area: 'Central',
      city: 'Pune',
      purchaseDate: created,
      receiptNumber: 'R-4',
      productName: 'Rice',
      expectedWeight: 1,
      measuredWeight: 0.95,
      unit: 'kg',
      notes: 'Measured twice.',
      summary: 'Suspected shortage for review.',
      status: ReportStatus.draft,
      evidencePaths: const [],
      createdAt: created,
      updatedAt: created,
    );

    final restored = ShortReport.fromJson(report.toJson());
    final edited = restored.copyWith(status: ReportStatus.readyToShare);

    expect(restored.toJson(), report.toJson());
    expect(edited.status, ReportStatus.readyToShare);
    expect(edited.shopName, report.shopName);
    expect(edited.calculation.shortageGrams, closeTo(50, 0.0001));
  });
}
