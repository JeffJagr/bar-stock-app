import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.companyId,
    this.supplierId,
    this.supplierName,
    this.threshold,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String category;
  final String companyId;
  final String? supplierId;
  final String? supplierName;
  final num? threshold;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ProductModel copyWith({
    String? id,
    String? name,
    String? category,
    String? companyId,
    String? supplierId,
    String? supplierName,
    num? threshold,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      companyId: companyId ?? this.companyId,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      threshold: threshold ?? this.threshold,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ProductModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return ProductModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory ProductModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    return ProductModel(
      id: id ?? (readString(json['id']) ?? ''),
      name: readString(json['name']) ?? 'Unnamed product',
      category: readString(json['category']) ?? 'Uncategorized',
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      supplierId: readString(json['supplierId']),
      supplierName: readString(json['supplier']),
      threshold: json['threshold'] as num?,
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
      'category': category,
      'companyId': companyId,
      'supplierId': supplierId,
      'supplier': supplierName,
      'threshold': threshold,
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
