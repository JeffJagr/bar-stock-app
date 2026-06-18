import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class OrderItemModel {
  const OrderItemModel({
    required this.productId,
    required this.productName,
    required this.quantity,
    this.supplierId,
  });

  final String productId;
  final String productName;
  final num quantity;
  final String? supplierId;

  OrderItemModel copyWith({
    String? productId,
    String? productName,
    num? quantity,
    String? supplierId,
  }) {
    return OrderItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      supplierId: supplierId ?? this.supplierId,
    );
  }

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      productId: readString(json['productId']) ?? '',
      productName: readString(json['productName']) ?? 'Unknown',
      quantity: readNum(json['quantity']),
      supplierId: readString(json['supplierId']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
    };
    if (supplierId != null) {
      data['supplierId'] = supplierId;
    }
    return data;
  }
}

class OrderMissingItemModel {
  const OrderMissingItemModel({
    required this.productId,
    required this.productName,
    required this.missingQuantity,
    required this.reason,
  });

  final String productId;
  final String productName;
  final num missingQuantity;
  final String reason;

  OrderMissingItemModel copyWith({
    String? productId,
    String? productName,
    num? missingQuantity,
    String? reason,
  }) {
    return OrderMissingItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      missingQuantity: missingQuantity ?? this.missingQuantity,
      reason: reason ?? this.reason,
    );
  }

  factory OrderMissingItemModel.fromJson(Map<String, dynamic> json) {
    return OrderMissingItemModel(
      productId: readString(json['productId']) ?? '',
      productName: readString(json['productName']) ?? 'Unknown',
      missingQuantity: readNum(json['missingQuantity']),
      reason: readString(json['reason']) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'missingQuantity': missingQuantity,
      'reason': reason,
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
    this.comment,
    this.orderNumber,
    this.createdAt,
    this.createdBy,
    this.createdByName,
    this.confirmedAt,
    this.confirmedBy,
    this.confirmedByName,
    this.canceledAt,
    this.canceledBy,
    this.canceledByName,
    this.deliveredAt,
    this.deliveredBy,
    this.receivedAt,
    this.receivedBy,
    this.receivedByName,
    this.items = const [],
    this.missingItems = const [],
  });

  final String id;
  final String companyId;
  final String status;
  final String? supplierId;
  final String? supplierName;
  final String? comment;
  final int? orderNumber;
  final DateTime? createdAt;
  final String? createdBy;
  final String? createdByName;
  final DateTime? confirmedAt;
  final String? confirmedBy;
  final String? confirmedByName;
  final DateTime? canceledAt;
  final String? canceledBy;
  final String? canceledByName;
  final DateTime? deliveredAt;
  final String? deliveredBy;
  final DateTime? receivedAt;
  final String? receivedBy;
  final String? receivedByName;
  final List<OrderItemModel> items;
  final List<OrderMissingItemModel> missingItems;

  OrderModel copyWith({
    String? id,
    String? companyId,
    String? status,
    String? supplierId,
    String? supplierName,
    String? comment,
    int? orderNumber,
    DateTime? createdAt,
    String? createdBy,
    String? createdByName,
    DateTime? confirmedAt,
    String? confirmedBy,
    String? confirmedByName,
    DateTime? canceledAt,
    String? canceledBy,
    String? canceledByName,
    DateTime? deliveredAt,
    String? deliveredBy,
    DateTime? receivedAt,
    String? receivedBy,
    String? receivedByName,
    List<OrderItemModel>? items,
    List<OrderMissingItemModel>? missingItems,
  }) {
    return OrderModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      status: status ?? this.status,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      comment: comment ?? this.comment,
      orderNumber: orderNumber ?? this.orderNumber,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      confirmedBy: confirmedBy ?? this.confirmedBy,
      confirmedByName: confirmedByName ?? this.confirmedByName,
      canceledAt: canceledAt ?? this.canceledAt,
      canceledBy: canceledBy ?? this.canceledBy,
      canceledByName: canceledByName ?? this.canceledByName,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      deliveredBy: deliveredBy ?? this.deliveredBy,
      receivedAt: receivedAt ?? this.receivedAt,
      receivedBy: receivedBy ?? this.receivedBy,
      receivedByName: receivedByName ?? this.receivedByName,
      items: items ?? this.items,
      missingItems: missingItems ?? this.missingItems,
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
        .map(
          (item) => OrderItemModel.fromJson(
            (item as Map?)?.cast<String, dynamic>() ?? const {},
          ),
        )
        .where((item) => item.productId.isNotEmpty)
        .toList();
    final missingItemsRaw = json['missingItems'] as List<dynamic>? ?? const [];
    final missingItems = missingItemsRaw
        .map(
          (item) => OrderMissingItemModel.fromJson(
            (item as Map?)?.cast<String, dynamic>() ?? const {},
          ),
        )
        .where((item) => item.productId.isNotEmpty && item.missingQuantity > 0)
        .toList();

    final rawStatus = (readString(json['status']) ?? 'added').toLowerCase();
    final normalizedStatus = rawStatus == 'pending'
        ? 'added'
        : (rawStatus == 'delivered' ? 'received' : rawStatus);

    return OrderModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      status: normalizedStatus,
      supplierId: readString(json['supplierId']),
      supplierName: readString(json['supplierName']),
      comment: readString(json['comment']),
      orderNumber: (json['orderNumber'] as num?)?.toInt(),
      createdAt: readDateTime(json['createdAt']),
      createdBy: readString(json['createdBy']),
      createdByName: readString(json['createdByName']),
      confirmedAt: readDateTime(json['confirmedAt']),
      confirmedBy: readString(json['confirmedBy']),
      confirmedByName: readString(json['confirmedByName']),
      canceledAt: readDateTime(json['canceledAt']),
      canceledBy: readString(json['canceledBy']),
      canceledByName: readString(json['canceledByName']),
      deliveredAt: readDateTime(json['deliveredAt']),
      deliveredBy: readString(json['deliveredBy']),
      receivedAt:
          readDateTime(json['receivedAt']) ?? readDateTime(json['deliveredAt']),
      receivedBy:
          readString(json['receivedBy']) ?? readString(json['deliveredBy']),
      receivedByName:
          readString(json['receivedByName']) ?? readString(json['deliveredByName']),
      items: items,
      missingItems: missingItems,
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
    if (comment != null) {
      data['comment'] = comment;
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
    if (createdByName != null) {
      data['createdByName'] = createdByName;
    }
    if (confirmedAt != null) {
      data['confirmedAt'] = confirmedAt;
    }
    if (confirmedBy != null) {
      data['confirmedBy'] = confirmedBy;
    }
    if (confirmedByName != null) {
      data['confirmedByName'] = confirmedByName;
    }
    if (canceledAt != null) {
      data['canceledAt'] = canceledAt;
    }
    if (canceledBy != null) {
      data['canceledBy'] = canceledBy;
    }
    if (canceledByName != null) {
      data['canceledByName'] = canceledByName;
    }
    if (deliveredAt != null) {
      data['deliveredAt'] = deliveredAt;
    }
    if (deliveredBy != null) {
      data['deliveredBy'] = deliveredBy;
    }
    if (receivedAt != null) {
      data['receivedAt'] = receivedAt;
    }
    if (receivedBy != null) {
      data['receivedBy'] = receivedBy;
    }
    if (receivedByName != null) {
      data['receivedByName'] = receivedByName;
    }
    if (missingItems.isNotEmpty) {
      data['missingItems'] = missingItems.map((item) => item.toJson()).toList();
    }
    return data;
  }
}
