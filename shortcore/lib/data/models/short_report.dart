import 'dart:math' as math;

enum ReportStatus { draft, readyToShare, shared }

extension ReportStatusLabel on ReportStatus {
  String get label => switch (this) {
    ReportStatus.draft => 'Draft',
    ReportStatus.readyToShare => 'Ready to share',
    ReportStatus.shared => 'Shared',
  };

  static ReportStatus parse(String value) => switch (value) {
    'readyToShare' => ReportStatus.readyToShare,
    'shared' => ReportStatus.shared,
    _ => ReportStatus.draft,
  };
}

class WeightCalculation {
  const WeightCalculation({
    required this.expectedGrams,
    required this.measuredGrams,
    required this.shortageGrams,
    required this.percentage,
  });

  final double expectedGrams;
  final double measuredGrams;
  final double shortageGrams;
  final double percentage;

  bool get isShort => shortageGrams > 0;
  bool get isValid => expectedGrams > 0 && measuredGrams >= 0;
}

WeightCalculation calculateWeightDifference({
  required double expected,
  required double measured,
  required String unit,
}) {
  final multiplier = unit == 'kg' ? 1000.0 : 1.0;
  final expectedGrams = expected * multiplier;
  final measuredGrams = measured * multiplier;
  final shortageGrams = math.max(0.0, expectedGrams - measuredGrams);
  return WeightCalculation(
    expectedGrams: expectedGrams,
    measuredGrams: measuredGrams,
    shortageGrams: shortageGrams,
    percentage: expectedGrams > 0 ? shortageGrams / expectedGrams * 100 : 0,
  );
}

class ShortReport {
  const ShortReport({
    required this.id,
    required this.shopName,
    required this.address,
    required this.area,
    required this.city,
    required this.purchaseDate,
    required this.receiptNumber,
    required this.productName,
    required this.expectedWeight,
    required this.measuredWeight,
    required this.unit,
    required this.notes,
    required this.summary,
    required this.status,
    required this.evidencePaths,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String shopName;
  final String address;
  final String area;
  final String city;
  final DateTime purchaseDate;
  final String receiptNumber;
  final String productName;
  final double expectedWeight;
  final double measuredWeight;
  final String unit;
  final String notes;
  final String summary;
  final ReportStatus status;
  final List<String> evidencePaths;
  final DateTime createdAt;
  final DateTime updatedAt;

  WeightCalculation get calculation => calculateWeightDifference(
    expected: expectedWeight,
    measured: measuredWeight,
    unit: unit,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopName': shopName,
    'address': address,
    'area': area,
    'city': city,
    'purchaseDate': purchaseDate.toIso8601String(),
    'receiptNumber': receiptNumber,
    'productName': productName,
    'expectedWeight': expectedWeight,
    'measuredWeight': measuredWeight,
    'unit': unit,
    'notes': notes,
    'summary': summary,
    'status': status.name,
    'evidencePaths': evidencePaths,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ShortReport.fromJson(Map<String, dynamic> json) {
    final id = _requiredString(json, 'id');
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(id)) {
      throw const FormatException('Invalid report ID.');
    }
    final unit = _requiredString(json, 'unit');
    if (unit != 'g' && unit != 'kg') {
      throw const FormatException('Invalid measurement unit.');
    }
    final statusValue = _requiredString(json, 'status');
    if (!ReportStatus.values.any((status) => status.name == statusValue)) {
      throw const FormatException('Invalid report status.');
    }
    return ShortReport(
      id: id,
      shopName: _requiredString(json, 'shopName'),
      address: _stringValue(json, 'address'),
      area: _stringValue(json, 'area'),
      city: _stringValue(json, 'city'),
      purchaseDate: DateTime.parse(_requiredString(json, 'purchaseDate')),
      receiptNumber: _stringValue(json, 'receiptNumber'),
      productName: _requiredString(json, 'productName'),
      expectedWeight: _numberValue(json, 'expectedWeight'),
      measuredWeight: _numberValue(json, 'measuredWeight'),
      unit: unit,
      notes: _stringValue(json, 'notes'),
      summary: _stringValue(json, 'summary'),
      status: ReportStatusLabel.parse(statusValue),
      evidencePaths: (json['evidencePaths'] as List<dynamic>? ?? const [])
          .map((path) => path as String)
          .toList(),
      createdAt: DateTime.parse(_requiredString(json, 'createdAt')),
      updatedAt: DateTime.parse(_requiredString(json, 'updatedAt')),
    );
  }

  ShortReport copyWith({
    String? shopName,
    String? address,
    String? area,
    String? city,
    DateTime? purchaseDate,
    String? receiptNumber,
    String? productName,
    double? expectedWeight,
    double? measuredWeight,
    String? unit,
    String? notes,
    String? summary,
    ReportStatus? status,
    List<String>? evidencePaths,
    DateTime? updatedAt,
  }) => ShortReport(
    id: id,
    shopName: shopName ?? this.shopName,
    address: address ?? this.address,
    area: area ?? this.area,
    city: city ?? this.city,
    purchaseDate: purchaseDate ?? this.purchaseDate,
    receiptNumber: receiptNumber ?? this.receiptNumber,
    productName: productName ?? this.productName,
    expectedWeight: expectedWeight ?? this.expectedWeight,
    measuredWeight: measuredWeight ?? this.measuredWeight,
    unit: unit ?? this.unit,
    notes: notes ?? this.notes,
    summary: summary ?? this.summary,
    status: status ?? this.status,
    evidencePaths: evidencePaths ?? this.evidencePaths,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or invalid "$key".');
  }
  return value;
}

String _stringValue(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return '';
  if (value is! String) throw FormatException('Invalid "$key".');
  return value;
}

double _numberValue(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  throw FormatException('Missing or invalid "$key".');
}
