import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  AppNotification copyWith({
    String? id,
    String? title,
    String? body,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'is_read': isRead,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawDate = json['created_at'];
    DateTime createdAt;
    if (rawDate is Timestamp) {
      createdAt = rawDate.toDate();
    } else if (rawDate is DateTime) {
      createdAt = rawDate;
    } else {
      createdAt = DateTime.tryParse((rawDate ?? '').toString()) ?? DateTime.now();
    }

    return AppNotification(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: createdAt,
    );
  }

  static List<AppNotification> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  static String encodeList(List<AppNotification> notifications) {
    return jsonEncode(
      notifications
          .map(
            (notification) => {
              'id': notification.id,
              'title': notification.title,
              'body': notification.body,
              'is_read': notification.isRead,
              'created_at': notification.createdAt.toIso8601String(),
            },
          )
          .toList(),
    );
  }
}
