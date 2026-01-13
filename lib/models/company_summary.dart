// ignore_for_file: unused_element

part of '../app.dart';

// TODO: Remove legacy _CompanySummary once all company flows use CompanyModel.
class _CompanySummary {
  const _CompanySummary({
    required this.id,
    required this.name,
    required this.companyCode,
  });

  factory _CompanySummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return _CompanySummary(
      id: doc.id,
      name: (data['name'] as String?)?.trim() ?? '',
      companyCode: data['companyCode'] as String?,
    );
  }

  final String id;
  final String name;
  final String? companyCode;
}
