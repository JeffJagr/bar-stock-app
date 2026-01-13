part of '../app.dart';

class _Supplier {
  const _Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.email,
  });

  final String id;
  final String name;
  final String? phone;
  final String? email;
}
