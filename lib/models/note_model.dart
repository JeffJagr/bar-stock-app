import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class NoteModel {
  const NoteModel({
    required this.id,
    required this.companyId,
    required this.title,
    required this.body,
    this.tags = const [],
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String companyId;
  final String title;
  final String body;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  NoteModel copyWith({
    String? id,
    String? companyId,
    String? title,
    String? body,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return NoteModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  factory NoteModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? companyId,
  }) {
    return NoteModel.fromJson(
      doc.data() ?? const {},
      id: doc.id,
      companyId: companyId,
    );
  }

  factory NoteModel.fromJson(
    Map<String, dynamic> json, {
    String? id,
    String? companyId,
  }) {
    return NoteModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      title: readString(json['title']) ?? '',
      body: readString(json['body']) ?? '',
      tags: readStringList(json['tags']),
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
      createdBy: readString(json['createdBy']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'title': title,
      'body': body,
      'tags': tags,
    };
    if (createdAt != null) {
      data['createdAt'] = createdAt;
    }
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    if (createdBy != null) {
      data['createdBy'] = createdBy;
    }
    return data;
  }
}
