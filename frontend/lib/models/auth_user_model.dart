import 'package:equatable/equatable.dart';

/// Authenticated user profile returned inside login, sign-up, and `/auth/me`
/// responses.
class AuthUserModel extends Equatable {
  /// Backend user identifier (`id` or `_id`).
  final String id;

  /// Full display name of the resident.
  final String name;

  /// Normalized email address.
  final String email;

  /// Assigned role (for example, `citizen` or `officer`).
  final String role;

  /// Account verification / assurance tier (for example, `demo` or `verified`).
  final String assuranceTier;

  /// Account lifecycle status (for example, `active`).
  final String status;

  /// Account creation timestamp from the backend, if provided.
  final DateTime? createdAt;

  /// Creates an [AuthUserModel].
  const AuthUserModel({
    this.id = '',
    required this.name,
    required this.email,
    this.role = '',
    this.assuranceTier = '',
    this.status = '',
    this.createdAt,
  });

  /// Parses an [AuthUserModel] from a backend user JSON map.
  factory AuthUserModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackEmail = '',
  }) {
    final rawId = json['id'] ?? json['_id'];
    final rawName = json['name'] ?? json['fullName'] ?? json['full_name'];
    final rawEmail = json['email'];
    final rawRole = json['role'];
    final rawTier = json['assuranceTier'] ?? json['assurance_tier'];
    final rawStatus = json['status'];
    final rawCreatedAt = json['createdAt'] ?? json['created_at'];

    DateTime? parsedCreatedAt;
    if (rawCreatedAt is String && rawCreatedAt.trim().isNotEmpty) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt.trim());
    }

    return AuthUserModel(
      id: rawId is String ? rawId.trim() : (rawId?.toString() ?? ''),
      name: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : 'Resident',
      email: rawEmail is String && rawEmail.trim().isNotEmpty
          ? rawEmail.trim().toLowerCase()
          : fallbackEmail.trim().toLowerCase(),
      role: rawRole is String ? rawRole.trim() : '',
      assuranceTier: rawTier is String ? rawTier.trim() : '',
      status: rawStatus is String ? rawStatus.trim() : '',
      createdAt: parsedCreatedAt,
    );
  }

  /// Serializes all user fields into JSON for local persistence.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email.trim().toLowerCase(),
      'role': role,
      'assuranceTier': assuranceTier,
      'status': status,
      if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
    };
  }

  /// Returns a copy of this model with overridden fields.
  AuthUserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? assuranceTier,
    String? status,
    DateTime? createdAt,
  }) {
    return AuthUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      assuranceTier: assuranceTier ?? this.assuranceTier,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    role,
    assuranceTier,
    status,
    createdAt,
  ];
}
