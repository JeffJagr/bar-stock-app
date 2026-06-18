import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class InventoryModel {
  const InventoryModel({
    required this.id,
    required this.companyId,
    required this.productId,
    required this.barQty,
    required this.warehouseQty,
    this.onOrderQty,
    this.thresholdBar,
    this.thresholdWarehouse,
    this.barLow,
    this.warehouseLow,
    this.stockStatus,
    this.barStockStatus,
    this.warehouseStockStatus,
    this.barUiLevel,
    this.warehouseUiLevel,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String productId;
  final num barQty;
  final num warehouseQty;
  final num? onOrderQty;
  final num? thresholdBar;
  final num? thresholdWarehouse;
  final bool? barLow;
  final bool? warehouseLow;
  final String? stockStatus;
  final String? barStockStatus;
  final String? warehouseStockStatus;
  final num? barUiLevel;
  final num? warehouseUiLevel;
  final DateTime? updatedAt;

  InventoryModel copyWith({
    String? id,
    String? companyId,
    String? productId,
    num? barQty,
    num? warehouseQty,
    num? onOrderQty,
    num? thresholdBar,
    num? thresholdWarehouse,
    bool? barLow,
    bool? warehouseLow,
    String? stockStatus,
    String? barStockStatus,
    String? warehouseStockStatus,
    num? barUiLevel,
    num? warehouseUiLevel,
    DateTime? updatedAt,
  }) {
    return InventoryModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      productId: productId ?? this.productId,
      barQty: barQty ?? this.barQty,
      warehouseQty: warehouseQty ?? this.warehouseQty,
      onOrderQty: onOrderQty ?? this.onOrderQty,
      thresholdBar: thresholdBar ?? this.thresholdBar,
      thresholdWarehouse: thresholdWarehouse ?? this.thresholdWarehouse,
      barLow: barLow ?? this.barLow,
      warehouseLow: warehouseLow ?? this.warehouseLow,
      stockStatus: stockStatus ?? this.stockStatus,
      barStockStatus: barStockStatus ?? this.barStockStatus,
      warehouseStockStatus: warehouseStockStatus ?? this.warehouseStockStatus,
      barUiLevel: barUiLevel ?? this.barUiLevel,
      warehouseUiLevel: warehouseUiLevel ?? this.warehouseUiLevel,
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
      onOrderQty: readNum(json['onOrderQty']),
      thresholdBar: json['thresholdBar'] as num?,
      thresholdWarehouse: json['thresholdWarehouse'] as num?,
      barLow: json['barLow'] as bool?,
      warehouseLow: json['warehouseLow'] as bool?,
      stockStatus: readString(json['stockStatus']),
      barStockStatus: readString(json['barStockStatus']),
      warehouseStockStatus: readString(json['warehouseStockStatus']),
      barUiLevel: json['barUiLevel'] is num
          ? json['barUiLevel'] as num
          : (json['barUiLevel'] is String
                ? num.tryParse(json['barUiLevel'] as String)
                : null),
      warehouseUiLevel: json['warehouseUiLevel'] is num
          ? json['warehouseUiLevel'] as num
          : (json['warehouseUiLevel'] is String
                ? num.tryParse(json['warehouseUiLevel'] as String)
                : null),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'productId': productId,
      'barQty': barQty,
      'warehouseQty': warehouseQty,
      'onOrderQty': onOrderQty,
      'thresholdBar': thresholdBar,
      'thresholdWarehouse': thresholdWarehouse,
      'barLow': barLow,
      'warehouseLow': warehouseLow,
      'stockStatus': stockStatus,
      'barStockStatus': barStockStatus,
      'warehouseStockStatus': warehouseStockStatus,
      'barUiLevel': barUiLevel,
      'warehouseUiLevel': warehouseUiLevel,
    };
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    return data;
  }
}
