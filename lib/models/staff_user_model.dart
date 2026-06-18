import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class StaffUserModel {
  const StaffUserModel({
    required this.id,
    required this.companyId,
    required this.name,
    required this.pin,
    this.role,
    this.permissions = const {},
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String name;
  final String pin;
  final String? role;
  final Map<String, bool> permissions;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  StaffUserModel copyWith({
    String? id,
    String? companyId,
    String? name,
    String? pin,
    String? role,
    Map<String, bool>? permissions,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StaffUserModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      pin: pin ?? this.pin,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory StaffUserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return StaffUserModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory StaffUserModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    return StaffUserModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      name: readString(json['name']) ?? 'Staff',
      pin: readString(json['pin']) ?? '',
      role: readString(json['role']),
      permissions: _readPermissions(json['permissions']),
      active: json['active'] as bool? ?? true,
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'name': name,
      'pin': pin,
      'role': role,
      'permissions': permissions,
      'active': active,
    };
    if (createdAt != null) {
      data['createdAt'] = createdAt;
    }
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    return data;
  }
}

Map<String, bool> _readPermissions(Object? raw) {
  if (raw is! Map) return const {};
  final result = <String, bool>{};
  for (final entry in raw.entries) {
    final key = entry.key?.toString();
    if (key == null || key.trim().isEmpty) continue;
    final value = entry.value;
    if (value is bool) {
      result[key] = value;
    }
  }
  return result;
}
