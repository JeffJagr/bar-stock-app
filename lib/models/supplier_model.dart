import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class SupplierModel {
  const SupplierModel({
    required this.id,
    required this.companyId,
    required this.name,
    this.phone,
    this.email,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String name;
  final String? phone;
  final String? email;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SupplierModel copyWith({
    String? id,
    String? companyId,
    String? name,
    String? phone,
    String? email,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupplierModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory SupplierModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return SupplierModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory SupplierModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    return SupplierModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      name: readString(json['name']) ?? 'Supplier',
      phone: readString(json['phone']),
      email: readString(json['email']),
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'name': name,
      'phone': phone,
      'email': email,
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
