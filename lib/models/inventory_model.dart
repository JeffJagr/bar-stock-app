import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class InventoryModel {
  const InventoryModel({
    required this.id,
    required this.companyId,
    required this.productId,
    required this.barQty,
    required this.warehouseQty,
    this.thresholdBar,
    this.thresholdWarehouse,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String productId;
  final num barQty;
  final num warehouseQty;
  final num? thresholdBar;
  final num? thresholdWarehouse;
  final DateTime? updatedAt;

  InventoryModel copyWith({
    String? id,
    String? companyId,
    String? productId,
    num? barQty,
    num? warehouseQty,
    num? thresholdBar,
    num? thresholdWarehouse,
    DateTime? updatedAt,
  }) {
    return InventoryModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      productId: productId ?? this.productId,
      barQty: barQty ?? this.barQty,
      warehouseQty: warehouseQty ?? this.warehouseQty,
      thresholdBar: thresholdBar ?? this.thresholdBar,
      thresholdWarehouse: thresholdWarehouse ?? this.thresholdWarehouse,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory InventoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return InventoryModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory InventoryModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    final productId = readString(json['productId']) ?? (id ?? '');
    return InventoryModel(
      id: id ?? (readString(json['id']) ?? productId),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      productId: productId,
      barQty: readNum(json['barQty']),
      warehouseQty: readNum(json['warehouseQty']),
      thresholdBar: json['thresholdBar'] as num?,
      thresholdWarehouse: json['thresholdWarehouse'] as num?,
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'productId': productId,
      'barQty': barQty,
      'warehouseQty': warehouseQty,
      'thresholdBar': thresholdBar,
      'thresholdWarehouse': thresholdWarehouse,
    };
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    return data;
  }
}
