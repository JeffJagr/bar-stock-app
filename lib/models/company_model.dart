import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_helpers.dart';

class CompanyNotificationSettings {
  const CompanyNotificationSettings({
    this.noteCreated = true,
    this.lowStockAlerts = true,
    this.orderCreated = true,
    this.orderConfirmed = true,
    this.orderReceived = true,
    this.noteMentions = true,
    this.noteCompleted = true,
    this.noteDeleted = true,
  });

  final bool noteCreated;
  final bool lowStockAlerts;
  final bool orderCreated;
  final bool orderConfirmed;
  final bool orderReceived;
  final bool noteMentions;
  final bool noteCompleted;
  final bool noteDeleted;

  CompanyNotificationSettings copyWith({
    bool? noteCreated,
    bool? lowStockAlerts,
    bool? orderCreated,
    bool? orderConfirmed,
    bool? orderReceived,
    bool? noteMentions,
    bool? noteCompleted,
    bool? noteDeleted,
  }) {
    return CompanyNotificationSettings(
      noteCreated: noteCreated ?? this.noteCreated,
      lowStockAlerts: lowStockAlerts ?? this.lowStockAlerts,
      orderCreated: orderCreated ?? this.orderCreated,
      orderConfirmed: orderConfirmed ?? this.orderConfirmed,
      orderReceived: orderReceived ?? this.orderReceived,
      noteMentions: noteMentions ?? this.noteMentions,
      noteCompleted: noteCompleted ?? this.noteCompleted,
      noteDeleted: noteDeleted ?? this.noteDeleted,
    );
  }

  factory CompanyNotificationSettings.fromJson(Object? raw) {
    if (raw is! Map) {
      return const CompanyNotificationSettings();
    }
    final json = raw.cast<String, dynamic>();
    return CompanyNotificationSettings(
      noteCreated: json['noteCreated'] as bool? ?? true,
      lowStockAlerts: json['lowStockAlerts'] as bool? ?? true,
      orderCreated: json['orderCreated'] as bool? ?? true,
      orderConfirmed: json['orderConfirmed'] as bool? ?? true,
      orderReceived: json['orderReceived'] as bool? ?? true,
      noteMentions: json['noteMentions'] as bool? ?? true,
      noteCompleted: json['noteCompleted'] as bool? ?? true,
      noteDeleted: json['noteDeleted'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'noteCreated': noteCreated,
      'lowStockAlerts': lowStockAlerts,
      'orderCreated': orderCreated,
      'orderConfirmed': orderConfirmed,
      'orderReceived': orderReceived,
      'noteMentions': noteMentions,
      'noteCompleted': noteCompleted,
      'noteDeleted': noteDeleted,
    };
  }
}

class CompanyModel {
  const CompanyModel({
    required this.id,
    required this.name,
    this.plan = 'full',
    this.themeSeed,
    this.logoUrl,
    this.ownerIds = const [],
    this.partnerEmails = const [],
    this.companyCode,
    this.categoryColors = const {},
    this.notificationSettings = const CompanyNotificationSettings(),
    this.subscriptionActive = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String plan;
  final int? themeSeed;
  final String? logoUrl;
  final List<String> ownerIds;
  final List<String> partnerEmails;
  final String? companyCode;
  final Map<String, int> categoryColors;
  final CompanyNotificationSettings notificationSettings;
  final bool subscriptionActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CompanyModel copyWith({
    String? id,
    String? name,
    String? plan,
    int? themeSeed,
    String? logoUrl,
    List<String>? ownerIds,
    List<String>? partnerEmails,
    String? companyCode,
    Map<String, int>? categoryColors,
    CompanyNotificationSettings? notificationSettings,
    bool? subscriptionActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CompanyModel(
      id: id ?? this.id,
      name: name ?? this.name,
      plan: plan ?? this.plan,
      themeSeed: themeSeed ?? this.themeSeed,
      logoUrl: logoUrl ?? this.logoUrl,
      ownerIds: ownerIds ?? this.ownerIds,
      partnerEmails: partnerEmails ?? this.partnerEmails,
      companyCode: companyCode ?? this.companyCode,
      categoryColors: categoryColors ?? this.categoryColors,
      notificationSettings: notificationSettings ?? this.notificationSettings,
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

  factory CompanyModel.fromJson(Map<String, dynamic> json, {String? id}) {
    final seedValue = json['themeSeed'];
    int? themeSeed;
    if (seedValue is num) {
      themeSeed = seedValue.toInt();
    } else if (seedValue is String) {
      themeSeed = int.tryParse(seedValue);
    }
    final categoryColors = <String, int>{};
    final rawCategoryColors = json['categoryColors'];
    if (rawCategoryColors is Map) {
      for (final entry in rawCategoryColors.entries) {
        final key = entry.key.toString().trim();
        if (key.isEmpty) continue;
        final value = entry.value;
        if (value is num) {
          categoryColors[key] = value.toInt();
          continue;
        }
        if (value is String) {
          final parsed = int.tryParse(value);
          if (parsed != null) {
            categoryColors[key] = parsed;
          }
        }
      }
    }
    return CompanyModel(
      id: id ?? (readString(json['id']) ?? ''),
      name: readString(json['name']) ?? 'Company',
      plan: readString(json['plan']) ?? 'full',
      themeSeed: themeSeed,
      logoUrl: readString(json['logoUrl']),
      ownerIds: readStringList(json['ownerIds']),
      partnerEmails: readStringList(json['partnerEmails']),
      companyCode: readString(json['companyCode']),
      categoryColors: categoryColors,
      notificationSettings: CompanyNotificationSettings.fromJson(
        json['notificationSettings'],
      ),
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
      'categoryColors': categoryColors,
      'notificationSettings': notificationSettings.toJson(),
      'subscriptionActive': subscriptionActive,
    };
    if (themeSeed != null) {
      data['themeSeed'] = themeSeed;
    }
    if (logoUrl != null) {
      data['logoUrl'] = logoUrl;
    }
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
