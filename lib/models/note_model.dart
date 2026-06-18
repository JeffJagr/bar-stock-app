import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class NoteModel {
  const NoteModel({
    required this.id,
    required this.companyId,
    required this.title,
    required this.body,
    this.noteType = 'basic',
    this.assigneeScope = 'none',
    this.assigneeUserId,
    this.assigneeName,
    this.status = 'open',
    this.tags = const [],
    this.mentionUserIds = const [],
    this.completedAt,
    this.completedBy,
    this.completedByName,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.createdByName,
  });

  final String id;
  final String companyId;
  final String title;
  final String body;
  final String noteType;
  final String assigneeScope;
  final String? assigneeUserId;
  final String? assigneeName;
  final String status;
  final List<String> tags;
  final List<String> mentionUserIds;
  final DateTime? completedAt;
  final String? completedBy;
  final String? completedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? createdByName;

  NoteModel copyWith({
    String? id,
    String? companyId,
    String? title,
    String? body,
    String? noteType,
    String? assigneeScope,
    String? assigneeUserId,
    String? assigneeName,
    String? status,
    List<String>? tags,
    List<String>? mentionUserIds,
    DateTime? completedAt,
    String? completedBy,
    String? completedByName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? createdByName,
  }) {
    return NoteModel(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      title: title ?? this.title,
      body: body ?? this.body,
      noteType: noteType ?? this.noteType,
      assigneeScope: assigneeScope ?? this.assigneeScope,
      assigneeUserId: assigneeUserId ?? this.assigneeUserId,
      assigneeName: assigneeName ?? this.assigneeName,
      status: status ?? this.status,
      tags: tags ?? this.tags,
      mentionUserIds: mentionUserIds ?? this.mentionUserIds,
      completedAt: completedAt ?? this.completedAt,
      completedBy: completedBy ?? this.completedBy,
      completedByName: completedByName ?? this.completedByName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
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
    final tags = readStringList(json['tags']);
    final fallbackDone = tags.any((tag) => tag.toLowerCase() == 'done');
    final status = readString(json['status']) ?? (fallbackDone ? 'done' : 'open');
    return NoteModel(
      id: id ?? (readString(json['id']) ?? ''),
      companyId: companyId ?? (readString(json['companyId']) ?? ''),
      title: readString(json['title']) ?? '',
      body: readString(json['body']) ?? '',
      noteType: (readString(json['noteType']) ?? 'basic').toLowerCase(),
      assigneeScope: (readString(json['assigneeScope']) ?? 'none').toLowerCase(),
      assigneeUserId: readString(json['assigneeUserId']),
      assigneeName: readString(json['assigneeName']),
      status: status,
      tags: tags,
      mentionUserIds: readStringList(json['mentionUserIds']),
      completedAt: readDateTime(json['completedAt']),
      completedBy: readString(json['completedBy']),
      completedByName: readString(json['completedByName']),
      createdAt: readDateTime(json['createdAt']),
      updatedAt: readDateTime(json['updatedAt']),
      createdBy: readString(json['createdBy']),
      createdByName: readString(json['createdByName']),
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'companyId': companyId,
      'title': title,
      'body': body,
      'noteType': noteType,
      'assigneeScope': assigneeScope,
      'status': status,
      'tags': tags,
      'mentionUserIds': mentionUserIds,
    };
    if (assigneeUserId != null) {
      data['assigneeUserId'] = assigneeUserId;
    }
    if (assigneeName != null) {
      data['assigneeName'] = assigneeName;
    }
    if (completedAt != null) {
      data['completedAt'] = completedAt;
    }
    if (completedBy != null) {
      data['completedBy'] = completedBy;
    }
    if (completedByName != null) {
      data['completedByName'] = completedByName;
    }
    if (createdAt != null) {
      data['createdAt'] = createdAt;
    }
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt;
    }
    if (createdBy != null) {
      data['createdBy'] = createdBy;
    }
    if (createdByName != null) {
      data['createdByName'] = createdByName;
    }
    return data;
  }
}
