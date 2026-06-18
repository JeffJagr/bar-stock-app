import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class CompanyInviteModel {
  const CompanyInviteModel({
    required this.id,
    required this.companyId,
    required this.email,
    this.companyName,
    this.status = 'pending',
    this.invitedBy,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String companyId;
  final String email;
  final String? companyName;
  final String status;
  final String? invitedBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory CompanyInviteModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final docCompanyId = doc.reference.parent.parent?.id;
    return CompanyInviteModel(
      id: doc.id,
      companyId: readString(data['companyId']) ?? (docCompanyId ?? ''),
      email: readString(data['email']) ?? '',
      companyName: readString(data['companyName']),
      status: readString(data['status']) ?? 'pending',
      invitedBy: readString(data['invitedBy']),
      createdAt: readDateTime(data['createdAt']),
      updatedAt: readDateTime(data['updatedAt']),
    );
  }
}
