import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

enum ShipmentStatus { delivered, unsuccessful, cancelled, inTransit, pickedUp }

class Shipment {
  final String id;
  final String shipmentNumber;
  final String receiverName;
  final String receiverPhone;
  final String receiverAddress;
  final double deliveryFee;
  final ShipmentStatus status;
  final DateTime createdAt;
  final List<ShipmentTimelineEntry> timeline;

  const Shipment({
    required this.id,
    required this.shipmentNumber,
    required this.receiverName,
    required this.receiverPhone,
    required this.receiverAddress,
    required this.deliveryFee,
    required this.status,
    required this.createdAt,
    required this.timeline,
  });

  Shipment copyWith({
    String? id,
    String? shipmentNumber,
    String? receiverName,
    String? receiverPhone,
    String? receiverAddress,
    double? deliveryFee,
    ShipmentStatus? status,
    DateTime? createdAt,
    List<ShipmentTimelineEntry>? timeline,
  }) {
    return Shipment(
      id: id ?? this.id,
      shipmentNumber: shipmentNumber ?? this.shipmentNumber,
      receiverName: receiverName ?? this.receiverName,
      receiverPhone: receiverPhone ?? this.receiverPhone,
      receiverAddress: receiverAddress ?? this.receiverAddress,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      timeline: timeline ?? this.timeline,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shipment_number': shipmentNumber,
      'receiver_name': receiverName,
      'receiver_phone': receiverPhone,
      'receiver_address': receiverAddress,
      'delivery_fee': deliveryFee,
      'status': status.name,
      'created_at': Timestamp.fromDate(createdAt),
      'timeline': timeline.map((entry) => entry.toJson()).toList(),
    };
  }

  factory Shipment.fromJson(Map<String, dynamic> json) {
    return Shipment(
      id: (json['id'] ?? '').toString(),
      shipmentNumber: (json['shipment_number'] ?? '').toString(),
      receiverName: (json['receiver_name'] ?? '').toString(),
      receiverPhone: (json['receiver_phone'] ?? '').toString(),
      receiverAddress: (json['receiver_address'] ?? '').toString(),
      deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0,
      status: _statusFromString((json['status'] ?? '').toString()),
      createdAt: _parseDate(json['created_at']),
      timeline: (json['timeline'] as List?)
              ?.map((entry) => ShipmentTimelineEntry.fromJson(Map<String, dynamic>.from(entry as Map)))
              .toList() ??
          const [],
    );
  }

  static DateTime _parseDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    return DateTime.now();
  }

  static ShipmentStatus _statusFromString(String raw) {
    return ShipmentStatus.values.firstWhere(
      (status) => status.name.toLowerCase() == raw.toLowerCase(),
      orElse: () => ShipmentStatus.inTransit,
    );
  }

  static List<Shipment> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Shipment.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  static String encodeList(List<Shipment> shipments) {
    return jsonEncode(
      shipments.map((shipment) {
        return {
          'id': shipment.id,
          'shipment_number': shipment.shipmentNumber,
          'receiver_name': shipment.receiverName,
          'receiver_phone': shipment.receiverPhone,
          'receiver_address': shipment.receiverAddress,
          'delivery_fee': shipment.deliveryFee,
          'status': shipment.status.name,
          'created_at': shipment.createdAt.toIso8601String(),
          'timeline': shipment.timeline
              .map(
                (entry) => {
                  'title': entry.title,
                  'details': entry.details,
                  'timestamp': entry.timestamp.toIso8601String(),
                  'status': entry.status.name,
                },
              )
              .toList(),
        };
      }).toList(),
    );
  }
}

class ShipmentTimelineEntry {
  final String title;
  final String details;
  final DateTime timestamp;
  final ShipmentStatus status;

  const ShipmentTimelineEntry({
    required this.title,
    required this.details,
    required this.timestamp,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'details': details,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status.name,
    };
  }

  factory ShipmentTimelineEntry.fromJson(Map<String, dynamic> json) {
    final rawTs = json['timestamp'];
    DateTime timestamp;
    if (rawTs is Timestamp) {
      timestamp = rawTs.toDate();
    } else if (rawTs is DateTime) {
      timestamp = rawTs;
    } else {
      timestamp = DateTime.tryParse((rawTs ?? '').toString()) ?? DateTime.now();
    }

    return ShipmentTimelineEntry(
      title: (json['title'] ?? '').toString(),
      details: (json['details'] ?? '').toString(),
      timestamp: timestamp,
      status: ShipmentStatus.values.firstWhere(
        (status) => status.name == (json['status'] ?? '').toString(),
        orElse: () => ShipmentStatus.inTransit,
      ),
    );
  }
}
