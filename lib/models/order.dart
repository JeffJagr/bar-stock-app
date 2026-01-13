part of '../app.dart';

class _OrderItem {
  const _OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
  });

  final String productId;
  final String productName;
  final num quantity;
}

class _Order {
  const _Order({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.items,
    this.createdBy,
    this.confirmedAt,
    this.confirmedBy,
    this.deliveredAt,
    this.deliveredBy,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
  final String? createdBy;
  final DateTime? confirmedAt;
  final String? confirmedBy;
  final DateTime? deliveredAt;
  final String? deliveredBy;
  final List<_OrderItem> items;
}
