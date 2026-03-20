import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/string_matcher.dart';

class CargoData {
  final String cargoName;
  final double weight;
  final String weightUnit;
  final int quantity;
  final String quantityUnit;
  final String? hsCode;
  final String? senderName;
  final String? receiverName;
  final String? origin;
  final String? destination;
  final String? vehicleNumber;
  final String? driverName;

  const CargoData({
    required this.cargoName,
    required this.weight,
    this.weightUnit = 'kg',
    required this.quantity,
    this.quantityUnit = 'pcs',
    this.hsCode,
    this.senderName,
    this.receiverName,
    this.origin,
    this.destination,
    this.vehicleNumber,
    this.driverName,
  });

  factory CargoData.fromJson(Map<String, dynamic> json) => CargoData(
    cargoName: json['cargo_name'] ?? json['cargoName'] ?? '',
    weight: (json['weight'] ?? 0).toDouble(),
    weightUnit: json['weight_unit'] ?? json['weightUnit'] ?? 'kg',
    quantity: (json['quantity'] ?? 0).toInt(),
    quantityUnit: json['quantity_unit'] ?? json['quantityUnit'] ?? 'pcs',
    hsCode: json['hs_code'] ?? json['hsCode'],
    senderName: json['sender_name'] ?? json['senderName'],
    receiverName: json['receiver_name'] ?? json['receiverName'],
    origin: json['origin'],
    destination: json['destination'],
    vehicleNumber: json['vehicle_number'] ?? json['vehicleNumber'],
    driverName: json['driver_name'] ?? json['driverName'],
  );

  Map<String, dynamic> toJson() => {
    'cargo_name': cargoName,
    'weight': weight,
    'weight_unit': weightUnit,
    'quantity': quantity,
    'quantity_unit': quantityUnit,
    'hs_code': hsCode,
    'sender_name': senderName,
    'receiver_name': receiverName,
    'origin': origin,
    'destination': destination,
    'vehicle_number': vehicleNumber,
    'driver_name': driverName,
  };

  CargoData copyWith({
    String? cargoName, double? weight, String? weightUnit,
    int? quantity, String? quantityUnit, String? hsCode,
    String? senderName, String? receiverName, String? origin,
    String? destination, String? vehicleNumber, String? driverName,
  }) => CargoData(
    cargoName: cargoName ?? this.cargoName,
    weight: weight ?? this.weight,
    weightUnit: weightUnit ?? this.weightUnit,
    quantity: quantity ?? this.quantity,
    quantityUnit: quantityUnit ?? this.quantityUnit,
    hsCode: hsCode ?? this.hsCode,
    senderName: senderName ?? this.senderName,
    receiverName: receiverName ?? this.receiverName,
    origin: origin ?? this.origin,
    destination: destination ?? this.destination,
    vehicleNumber: vehicleNumber ?? this.vehicleNumber,
    driverName: driverName ?? this.driverName,
  );
}

class MismatchItem {
  final String field;
  final String paperValue;
  final String electronicValue;
  final MismatchSeverity severity;
  final String description;
  final String suggestion;

  const MismatchItem({
    required this.field,
    required this.paperValue,
    required this.electronicValue,
    required this.severity,
    required this.description,
    this.suggestion = '',
  });

  Map<String, dynamic> toJson() => {
    'field': field,
    'paper_value': paperValue,
    'electronic_value': electronicValue,
    'severity': severity.name,
    'description': description,
    'suggestion': suggestion,
  };

  factory MismatchItem.fromJson(Map<String, dynamic> json) => MismatchItem(
    field: json['field'] ?? '',
    paperValue: json['paper_value'] ?? '',
    electronicValue: json['electronic_value'] ?? '',
    severity: MismatchSeverity.values.firstWhere(
      (s) => s.name == json['severity'], orElse: () => MismatchSeverity.medium),
    description: json['description'] ?? '',
    suggestion: json['suggestion'] ?? '',
  );
}

enum MismatchSeverity { low, medium, warning, info, high, critical }

class WaybillModel {
  final String id;
  final String userId;
  final String title;
  final String? documentNumber;
  final String status;
  final CargoData? paperData;
  final CargoData? electronicData;
  final CargoData? fixedData;
  final List<MismatchItem> mismatches;
  final String? imageUrl;
  final String? documentType; // CMR, TTN, e-TTN
  final DateTime createdAt;
  final DateTime updatedAt;

  const WaybillModel({
    required this.id,
    required this.userId,
    required this.title,
    this.documentNumber,
    required this.status,
    this.paperData,
    this.electronicData,
    this.fixedData,
    this.mismatches = const [],
    this.imageUrl,
    this.documentType,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WaybillModel.fromJson(Map<String, dynamic> json) => WaybillModel(
    id: json['id'] ?? '',
    userId: json['user_id'] ?? '',
    title: json['title'] ?? 'Untitled',
    documentNumber: json['document_number'] ?? json['documentNumber'],
    status: json['status'] ?? WaybillStatus.draft,
    paperData: json['paper_data'] != null ? CargoData.fromJson(json['paper_data']) : null,
    electronicData: json['electronic_data'] != null ? CargoData.fromJson(json['electronic_data']) : null,
    fixedData: json['fixed_data'] != null ? CargoData.fromJson(json['fixed_data']) : null,
    mismatches: (json['mismatches'] as List<dynamic>? ?? [])
        .map((m) => MismatchItem.fromJson(m)).toList(),
    imageUrl: json['image_url'],
    documentType: json['document_type'],
    createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'status': status,
    'paper_data': paperData?.toJson(),
    'electronic_data': electronicData?.toJson(),
    'fixed_data': fixedData?.toJson(),
    'mismatches': mismatches.map((m) => m.toJson()).toList(),
    'document_number': documentNumber,
    'image_url': imageUrl,
    'document_type': documentType,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  bool get hasErrors => mismatches.any((m) => m.severity == MismatchSeverity.high || m.severity == MismatchSeverity.critical);
  bool get isReady => status == WaybillStatus.ready;
  int get mismatchCount => mismatches.length;
  int get openMismatchCount => mismatches.where((m) => m.severity == MismatchSeverity.high || m.severity == MismatchSeverity.critical).length;
  CargoData? get extractedData => paperData;

  WaybillModel copyWith({
    String? title, String? documentNumber, String? status, CargoData? paperData, CargoData? electronicData,
    CargoData? fixedData, List<MismatchItem>? mismatches, String? imageUrl,
  }) => WaybillModel(
    id: id, userId: userId,
    title: title ?? this.title,
    documentNumber: documentNumber ?? this.documentNumber,
    status: status ?? this.status,
    paperData: paperData ?? this.paperData, electronicData: electronicData ?? this.electronicData,
    fixedData: fixedData ?? this.fixedData, mismatches: mismatches ?? this.mismatches,
    imageUrl: imageUrl ?? this.imageUrl, documentType: documentType,
    createdAt: createdAt, updatedAt: DateTime.now(),
  );
}

/// Core comparison engine — runs entirely offline
class WaybillComparer {
  static List<MismatchItem> compare(CargoData paper, CargoData electronic) {
    final List<MismatchItem> mismatches = [];

    // 1. Cargo name
    if (!StringMatcher.cargoNamesMatch(paper.cargoName, electronic.cargoName)) {
      final sim = StringMatcher.similarity(paper.cargoName, electronic.cargoName);
      mismatches.add(MismatchItem(
        field: 'Cargo Name',
        paperValue: paper.cargoName,
        electronicValue: electronic.cargoName,
        severity: sim < 50 ? MismatchSeverity.critical : MismatchSeverity.high,
        description: 'Cargo names do not match (${sim.toStringAsFixed(0)}% similarity)',
      ));
    }

    // 2. Weight
    if (!StringMatcher.weightsMatch(paper.weight, paper.weightUnit, electronic.weight, electronic.weightUnit)) {
      final kg1 = StringMatcher.normalizeToKg(paper.weight, paper.weightUnit);
      final kg2 = StringMatcher.normalizeToKg(electronic.weight, electronic.weightUnit);
      final diffPct = ((kg1 - kg2).abs() / (kg1 > kg2 ? kg1 : kg2) * 100);
      mismatches.add(MismatchItem(
        field: 'Weight',
        paperValue: '${paper.weight} ${paper.weightUnit}',
        electronicValue: '${electronic.weight} ${electronic.weightUnit}',
        severity: diffPct > 10 ? MismatchSeverity.critical : MismatchSeverity.medium,
        description: 'Weight differs by ${diffPct.toStringAsFixed(1)}%',
      ));
    }

    // 3. Quantity
    if (paper.quantity != electronic.quantity && paper.quantity > 0 && electronic.quantity > 0) {
      mismatches.add(MismatchItem(
        field: 'Quantity',
        paperValue: '${paper.quantity} ${paper.quantityUnit}',
        electronicValue: '${electronic.quantity} ${electronic.quantityUnit}',
        severity: MismatchSeverity.high,
        description: 'Quantity mismatch: ${paper.quantity} vs ${electronic.quantity}',
      ));
    }

    // 4. HS Code
    if (paper.hsCode != null && electronic.hsCode != null &&
        paper.hsCode!.isNotEmpty && electronic.hsCode!.isNotEmpty &&
        paper.hsCode != electronic.hsCode) {
      mismatches.add(MismatchItem(
        field: 'HS Code',
        paperValue: paper.hsCode!,
        electronicValue: electronic.hsCode!,
        severity: MismatchSeverity.critical,
        description: 'HS/commodity codes differ — customs will reject',
      ));
    }

    // 5. Route validation
    if (paper.origin != null && electronic.origin != null) {
      if (!StringMatcher.cargoNamesMatch(paper.origin!, electronic.origin!)) {
        mismatches.add(MismatchItem(
          field: 'Origin',
          paperValue: paper.origin!,
          electronicValue: electronic.origin!,
          severity: MismatchSeverity.medium,
          description: 'Origin cities may differ',
        ));
      }
    }

    return mismatches;
  }

  static String suggestStatus(List<MismatchItem> mismatches) {
    if (mismatches.isEmpty) return WaybillStatus.ready;
    if (mismatches.any((m) => m.severity == MismatchSeverity.critical)) return WaybillStatus.mismatch;
    if (mismatches.any((m) => m.severity == MismatchSeverity.high)) return WaybillStatus.mismatch;
    return WaybillStatus.fixed;
  }
}
