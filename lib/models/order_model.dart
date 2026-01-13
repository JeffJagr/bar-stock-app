import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class OrderItemModel {
  const OrderItemModel({
    required this.productId,
    required this.productName,
    required this.quantity,
  });

  final String productId;
  final String productName;
  final num quantity;

  OrderItemModel copyWith({
    String? productId,
    String? productName,
    num? quantity,
  }) {
    return OrderItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
    );
  }

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      productId: readString(json['productId']) ?? '',
      productName: readString(json['productName']) ?? 'Unknown',
      quantity: readNum(json['quantity']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
    };
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.companyId,
    required this.status,
    this.supplierId,
    this.supplierName,
    this.orderNumber,
    this.createdAt,
    this.createdBy,
    this.confirmedAt,
    this.confirmedBy,
    this.deliveredAt,
    this.deliveredBy,
    this.items = const [],
  });

  final String id;
  final String companyId;
  final String status;
  final String? supplierId;
  final String? supplierName;
  final int? orderNumber;
  final DateTime? createdAt;
  final String? createdBy;
  final DateTime? confirmedAt;
  final String? confirmedBy;
  final DateTime? deliveredAt;
  final String? deliveredBy;
  final List<OrderItemModel> items;

  OrderModel copyWith({
    String? id,
    String? companyId,
    String? status,
    String? supplierId,
    String? supplierName,
    int? orderNumber,
    DateTime? createdAt,
    String? createdBy,
    DateTime? confirmedAt,
    String? confirmedBy,
    DateTime? deliveredAt,
    String? deliveredBy,
    List<OrderItemModel>? items,
  }) {
    return OrderModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      status: status ?? this.status,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      orderNumber: orderNumber ?? this.orderNumber,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedBy: confirmedBy ?? this.confirmedBy,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      deliveredBy: deliveredBy ?? this.deliveredBy,
      items: items ?? this.items,
    );
  }

  factory OrderModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return OrderModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory OrderModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    final itemsRaw = json['items'] as List<dynamic>? ?? const [];
    final items = itemsRaw
        .map((item) => OrderItemModel.fromJson(
              (item as Map?)?.cast<String, dynamic>() ?? const {},
            ))
        .where((item) => item.productId.isNotEmpty)
        .toList();

    return OrderModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      status: readString(json['status']) ?? 'pending',
      supplierId: readString(json['supplierId']),
      supplierName: readString(json['supplierName']),
      orderNumber: json['orderNumber'] as int?,
      createdAt: readDateTime(json['createdAt']),
      createdBy: readString(json['createdBy']),
      confirmedAt: readDateTime(json['confirmedAt']),
      confirmedBy: readString(json['confirmedBy']),
      deliveredAt: readDateTime(json['deliveredAt']),
      deliveredBy: readString(json['deliveredBy']),
      items: items,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'status': status,
      'items': items.map((item) => item.toJson()).toList(),
    };
    if (supplierId != null) {
      data['supplierId'] = supplierId;
    }
    if (supplierName != null) {
      data['supplierName'] = supplierName;
    }
    if (orderNumber != null) {
      data['orderNumber'] = orderNumber;
    }
    if (createdAt != null) {
      data['createdAt'] = createdAt;
    }
    if (createdBy != null) {
      data['createdBy'] = createdBy;
    }
    if (confirmedAt != null) {
      data['confirmedAt'] = confirmedAt;
    }
    if (confirmedBy != null) {
      data['confirmedBy'] = confirmedBy;
    }
    if (deliveredAt != null) {
      data['deliveredAt'] = deliveredAt;
    }
    if (deliveredBy != null) {
      data['deliveredBy'] = deliveredBy;
    }
    return data;
  }
}
