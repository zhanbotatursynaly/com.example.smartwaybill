class UserModel {
  final String id;
  final String uid;
  final String name;
  final String email;
  final String? avatar;
  final String? phoneNumber;
  final bool emailVerified;
  final Map<String, dynamic> additionalData;
  final String? role; // driver, broker, admin
  final DateTime createdAt;

  const UserModel({
    required this.id,
    String? uid,
    required this.name,
    required this.email,
    this.avatar,
    this.phoneNumber,
    this.emailVerified = false,
    this.additionalData = const {},
    this.role,
    required this.createdAt,
  }) : uid = uid ?? id;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final uid = (json['uid'] ?? json['id'] ?? '').toString();
    return UserModel(
      id: uid,
      uid: uid,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      avatar: json['avatar'],
      phoneNumber: (json['phone'] ?? json['phone_number'])?.toString(),
      emailVerified: json['email_verified'] == true,
      additionalData: Map<String, dynamic>.from(
        (json['additional_data'] as Map?) ?? const <String, dynamic>{},
      ),
      role: json['role'],
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'uid': uid,
    'name': name,
    'email': email,
    'avatar': avatar,
    'phone': phoneNumber,
    'email_verified': emailVerified,
    'additional_data': additionalData,
    'role': role,
    'created_at': createdAt.toIso8601String(),
  };

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return 'U';
  }

  UserModel copyWith({
    String? name,
    String? avatar,
    String? phoneNumber,
    bool? emailVerified,
    Map<String, dynamic>? additionalData,
    String? role,
  }) {
    return UserModel(
      id: id,
      uid: uid,
      name: name ?? this.name,
      email: email,
      avatar: avatar ?? this.avatar,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emailVerified: emailVerified ?? this.emailVerified,
      additionalData: additionalData ?? this.additionalData,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }
}

class AuthResponse {
  final String token;
  final UserModel user;

  const AuthResponse({required this.token, required this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: json['token'] ?? json['access_token'] ?? '',
      user: UserModel.fromJson(json['user']),
    );
  }
}
