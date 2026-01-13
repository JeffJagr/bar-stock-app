import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class CompanyModel {
  const CompanyModel({
    required this.id,
    required this.name,
    this.plan = 'full',
    this.ownerIds = const [],
    this.partnerEmails = const [],
    this.companyCode,
    this.subscriptionActive = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String plan;
  final List<String> ownerIds;
  final List<String> partnerEmails;
  final String? companyCode;
  final bool subscriptionActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CompanyModel copyWith({
    String? id,
    String? name,
    String? plan,
    List<String>? ownerIds,
    List<String>? partnerEmails,
    String? companyCode,
    bool? subscriptionActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CompanyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      plan: plan ?? this.plan,
      ownerIds: ownerIds ?? this.ownerIds,
      partnerEmails: partnerEmails ?? this.partnerEmails,
      companyCode: companyCode ?? this.companyCode,
      subscriptionActive: subscriptionActive ?? this.subscriptionActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CompanyModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return CompanyModel.fromJson(doc.data() ?? const {}, id: doc.id);
  }

  factory CompanyModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
  }) {
    return CompanyModel(
      id: id ?? (readString(json['id']) ?? ''),
      name: readString(json['name']) ?? 'Company',
      plan: readString(json['plan']) ?? 'full',
      ownerIds: readStringList(json['ownerIds']),
      partnerEmails: readStringList(json['partnerEmails']),
      companyCode: readString(json['companyCode']),
      subscriptionActive: json['subscriptionActive'] as bool? ?? false,
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'name': name,
      'plan': plan,
      'ownerIds': ownerIds,
      'partnerEmails': partnerEmails,
      'subscriptionActive': subscriptionActive,
    };
    if (companyCode != null) {
      data['companyCode'] = companyCode;
    }
    if (createdAt != null) {
      data['createdAt'] = createdAt;
    }
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    return data;
  }
}
