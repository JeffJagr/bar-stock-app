import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class UserModel {
  const UserModel({
    required this.id,
    this.email,
    this.name,
    this.role,
    this.companyId,
    this.companyIds = const [],
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? email;
  final String? name;
  final String? role;
  final String? companyId;
  final List<String> companyIds;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    String? companyId,
    List<String>? companyIds,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      companyId: companyId ?? this.companyId,
      companyIds: companyIds ?? this.companyIds,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return UserModel.fromJson(doc.data() ?? const {}, id: doc.id);
  }

  factory UserModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
  }) {
    return UserModel(
      id: id ?? (readString(json['id']) ?? ''),
      email: readString(json['email']),
      name: readString(json['name']),
      role: readString(json['role']),
      companyId: readString(json['companyId']),
      companyIds: readStringList(json['companyIds']),
      active: json['active'] as bool? ?? true,
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'email': email,
      'name': name,
      'role': role,
      'companyId': companyId,
      'companyIds': companyIds,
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
