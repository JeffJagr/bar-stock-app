part of '../../app.dart';

final ownerCompaniesProvider = FutureProvider.autoDispose
    .family<List<CompanyModel>, _OwnerCompaniesKey>((ref, key) {
      return ref
          .read(companyRepositoryProvider)
          .fetchCompaniesForOwner(uid: key.uid, email: key.email)
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () => throw TimeoutException(
              'Timed out while loading companies.',
            ),
          );
    });

class _OwnerCompaniesKey {
  const _OwnerCompaniesKey({required this.uid, required this.email});

  final String uid;
  final String? email;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _OwnerCompaniesKey &&
        other.uid == uid &&
        other.email == email;
  }

  @override
  int get hashCode => Object.hash(uid, email);
}

enum OwnerDashboardScope { company, network }

final ownerDashboardScopeProvider = StateProvider<OwnerDashboardScope>(
  (ref) => OwnerDashboardScope.company,
);

final planOverrideProvider = StateProvider<Map<String, String>>((ref) => {});
final planUpdatingProvider = StateProvider<Set<String>>((ref) => {});
const _ownerDashboardQueryTimeout = Duration(seconds: 8);

Future<int> _safeAggregateCount(AggregateQuery query) async {
  try {
    return (await query.get().timeout(_ownerDashboardQueryTimeout)).count ?? 0;
  } on TimeoutException {
    return 0;
  } on FirebaseException {
    return 0;
  }
}

class OwnerDashboardSummary {
  const OwnerDashboardSummary({
    required this.scopeId,
    required this.companyCount,
    required this.totalProducts,
    required this.lowStockProducts,
    required this.ordersThisWeek,
    required this.pendingOrders,
    required this.openNotes,
    required this.doneNotes,
  });

  final String scopeId;
  final int companyCount;
  final int totalProducts;
  final int lowStockProducts;
  final int ordersThisWeek;
  final int pendingOrders;
  final int openNotes;
  final int doneNotes;

  OwnerDashboardSummary copyWith({
    String? scopeId,
    int? companyCount,
    int? totalProducts,
    int? lowStockProducts,
    int? ordersThisWeek,
    int? pendingOrders,
    int? openNotes,
    int? doneNotes,
  }) {
    return OwnerDashboardSummary(
      scopeId: scopeId ?? this.scopeId,
      companyCount: companyCount ?? this.companyCount,
      totalProducts: totalProducts ?? this.totalProducts,
      lowStockProducts: lowStockProducts ?? this.lowStockProducts,
      ordersThisWeek: ordersThisWeek ?? this.ordersThisWeek,
      pendingOrders: pendingOrders ?? this.pendingOrders,
      openNotes: openNotes ?? this.openNotes,
      doneNotes: doneNotes ?? this.doneNotes,
    );
  }

  OwnerDashboardSummary merge(OwnerDashboardSummary other) {
    return OwnerDashboardSummary(
      scopeId: scopeId,
      companyCount: companyCount + other.companyCount,
      totalProducts: totalProducts + other.totalProducts,
      lowStockProducts: lowStockProducts + other.lowStockProducts,
      ordersThisWeek: ordersThisWeek + other.ordersThisWeek,
      pendingOrders: pendingOrders + other.pendingOrders,
      openNotes: openNotes + other.openNotes,
      doneNotes: doneNotes + other.doneNotes,
    );
  }

  static OwnerDashboardSummary empty(String scopeId) {
    return OwnerDashboardSummary(
      scopeId: scopeId,
      companyCount: 0,
      totalProducts: 0,
      lowStockProducts: 0,
      ordersThisWeek: 0,
      pendingOrders: 0,
      openNotes: 0,
      doneNotes: 0,
    );
  }
}

class OwnerNetworkOrderStats {
  const OwnerNetworkOrderStats({
    required this.total,
    required this.pending,
    required this.confirmed,
    required this.delivered,
    required this.canceled,
    required this.ordersThisWeek,
  });

  final int total;
  final int pending;
  final int confirmed;
  final int delivered;
  final int canceled;
  final int ordersThisWeek;

  OwnerNetworkOrderStats merge(OwnerNetworkOrderStats other) {
    return OwnerNetworkOrderStats(
      total: total + other.total,
      pending: pending + other.pending,
      confirmed: confirmed + other.confirmed,
      delivered: delivered + other.delivered,
      canceled: canceled + other.canceled,
      ordersThisWeek: ordersThisWeek + other.ordersThisWeek,
    );
  }

  static OwnerNetworkOrderStats empty() {
    return const OwnerNetworkOrderStats(
      total: 0,
      pending: 0,
      confirmed: 0,
      delivered: 0,
      canceled: 0,
      ordersThisWeek: 0,
    );
  }
}

class OwnerNetworkNoteStats {
  const OwnerNetworkNoteStats({
    required this.total,
    required this.open,
    required this.done,
  });

  final int total;
  final int open;
  final int done;

  OwnerNetworkNoteStats merge(OwnerNetworkNoteStats other) {
    return OwnerNetworkNoteStats(
      total: total + other.total,
      open: open + other.open,
      done: done + other.done,
    );
  }

  static OwnerNetworkNoteStats empty() {
    return const OwnerNetworkNoteStats(total: 0, open: 0, done: 0);
  }
}

class OwnerSupplierNetworkEntry {
  const OwnerSupplierNetworkEntry({
    required this.key,
    required this.supplierName,
    required this.companyNames,
    required this.openOrders,
    required this.receivedOrdersLast30Days,
    this.email,
    this.phone,
  });

  final String key;
  final String supplierName;
  final String? email;
  final String? phone;
  final List<String> companyNames;
  final int openOrders;
  final int receivedOrdersLast30Days;
}

class _OwnerSupplierAccumulator {
  _OwnerSupplierAccumulator({
    required this.name,
    this.email,
    this.phone,
  });

  String name;
  String? email;
  String? phone;
  final Set<String> companyNames = <String>{};
  int openOrders = 0;
  int receivedOrdersLast30Days = 0;

  OwnerSupplierNetworkEntry toEntry(String key) {
    final sortedCompanies = companyNames.toList()..sort();
    return OwnerSupplierNetworkEntry(
      key: key,
      supplierName: name.trim().isEmpty ? 'Unknown supplier' : name.trim(),
      email: email,
      phone: phone,
      companyNames: sortedCompanies,
      openOrders: openOrders,
      receivedOrdersLast30Days: receivedOrdersLast30Days,
    );
  }
}

String _supplierNetworkKey({
  required String fallback,
  String? name,
  String? email,
  String? phone,
}) {
  final normalizedEmail = (email ?? '').trim().toLowerCase();
  if (normalizedEmail.isNotEmpty) {
    return 'email:$normalizedEmail';
  }
  final normalizedPhone = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (normalizedPhone.isNotEmpty) {
    return 'phone:$normalizedPhone';
  }
  final normalizedName = (name ?? '').trim().toLowerCase();
  if (normalizedName.isNotEmpty) {
    return 'name:$normalizedName';
  }
  return 'fallback:${fallback.trim().toLowerCase()}';
}

final ownerCompanySummaryProvider = FutureProvider.autoDispose
    .family<OwnerDashboardSummary, String>((ref, companyId) async {
      final firestore = ref.read(firebaseServiceProvider).firestore;
      final companyRef = firestore.collection('companies').doc(companyId);
      final weekAgo = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 7)),
      );

      final totalProducts = await _safeAggregateCount(
        companyRef.collection('products').count(),
      );
      final lowStock = await _safeAggregateCount(
        companyRef
            .collection('inventory')
            .where('stockStatus', whereIn: const ['critical', 'low'])
            .count(),
      );
      final ordersThisWeek = await _safeAggregateCount(
        companyRef
            .collection('orders')
            .where('createdAt', isGreaterThanOrEqualTo: weekAgo)
            .count(),
      );
      final pendingOrders = await _safeAggregateCount(
        companyRef
            .collection('orders')
            .where('status', whereIn: const ['added', 'confirmed', 'pending'])
            .count(),
      );
      final totalNotes = await _safeAggregateCount(
        companyRef.collection('notes').count(),
      );
      final doneNotes = await _safeAggregateCount(
        companyRef.collection('notes').where('status', isEqualTo: 'done').count(),
      );
      final openNotes = doneNotes >= totalNotes ? 0 : (totalNotes - doneNotes);

      return OwnerDashboardSummary(
        scopeId: companyId,
        companyCount: 1,
        totalProducts: totalProducts,
        lowStockProducts: lowStock,
        ordersThisWeek: ordersThisWeek,
        pendingOrders: pendingOrders,
        openNotes: openNotes,
        doneNotes: doneNotes,
      );
    });

final ownerNetworkOrderStatsProvider = FutureProvider.autoDispose
    .family<OwnerNetworkOrderStats, _OwnerCompaniesKey>((ref, key) async {
      final companies = await ref.read(ownerCompaniesProvider(key).future);
      if (companies.isEmpty) {
        return OwnerNetworkOrderStats.empty();
      }
      final firestore = ref.read(firebaseServiceProvider).firestore;
      final weekAgo = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 7)),
      );

      var combined = OwnerNetworkOrderStats.empty();
      for (final company in companies) {
        final companyRef = firestore.collection('companies').doc(company.id);
        final total = await _safeAggregateCount(
          companyRef.collection('orders').count(),
        );
        final pending = await _safeAggregateCount(
          companyRef
              .collection('orders')
              .where('status', whereIn: const ['added', 'pending'])
              .count(),
        );
        final confirmed = await _safeAggregateCount(
          companyRef
              .collection('orders')
              .where('status', isEqualTo: 'confirmed')
              .count(),
        );
        final delivered = await _safeAggregateCount(
          companyRef
              .collection('orders')
              .where('status', whereIn: const ['received', 'delivered'])
              .count(),
        );
        final canceled = await _safeAggregateCount(
          companyRef
              .collection('orders')
              .where('status', isEqualTo: 'canceled')
              .count(),
        );
        final weekCount = await _safeAggregateCount(
          companyRef
              .collection('orders')
              .where('createdAt', isGreaterThanOrEqualTo: weekAgo)
              .count(),
        );

        combined = combined.merge(
          OwnerNetworkOrderStats(
            total: total,
            pending: pending,
            confirmed: confirmed,
            delivered: delivered,
            canceled: canceled,
            ordersThisWeek: weekCount,
          ),
        );
      }
      return combined;
    });

final ownerNetworkNoteStatsProvider = FutureProvider.autoDispose
    .family<OwnerNetworkNoteStats, _OwnerCompaniesKey>((ref, key) async {
      final companies = await ref.read(ownerCompaniesProvider(key).future);
      if (companies.isEmpty) {
        return OwnerNetworkNoteStats.empty();
      }
      final firestore = ref.read(firebaseServiceProvider).firestore;
      var combined = OwnerNetworkNoteStats.empty();
      for (final company in companies) {
        final companyRef = firestore.collection('companies').doc(company.id);
        final total = await _safeAggregateCount(companyRef.collection('notes').count());
        final done = await _safeAggregateCount(
          companyRef.collection('notes').where('status', isEqualTo: 'done').count(),
        );
        final open = done >= total ? 0 : (total - done);
        combined = combined.merge(
          OwnerNetworkNoteStats(total: total, open: open, done: done),
        );
      }
      return combined;
    });

final ownerSupplierNetworkProvider = FutureProvider.autoDispose
    .family<List<OwnerSupplierNetworkEntry>, _OwnerCompaniesKey>((
      ref,
      key,
    ) async {
      final companies = await ref.read(ownerCompaniesProvider(key).future);
      if (companies.isEmpty) {
        return const <OwnerSupplierNetworkEntry>[];
      }

      final firestore = ref.read(firebaseServiceProvider).firestore;
      final companyLabelById = <String, String>{
        for (final company in companies)
          company.id: company.name.trim().isEmpty ? company.id : company.name.trim(),
      };
      final accumulators = <String, _OwnerSupplierAccumulator>{};
      final recentCutoff = DateTime.now().subtract(const Duration(days: 30));

      for (final company in companies) {
        final companyRef = firestore.collection('companies').doc(company.id);
        QuerySnapshot<Map<String, dynamic>> suppliersSnap;
        QuerySnapshot<Map<String, dynamic>> ordersSnap;
        try {
          suppliersSnap = await companyRef
              .collection('suppliers')
              .limit(500)
              .get()
              .timeout(_ownerDashboardQueryTimeout);
          ordersSnap = await companyRef
              .collection('orders')
              .where(
                'status',
                whereIn: const ['added', 'confirmed', 'received', 'delivered'],
              )
              .limit(500)
              .get()
              .timeout(_ownerDashboardQueryTimeout);
        } on TimeoutException {
          continue;
        } on FirebaseException {
          continue;
        }
        final suppliers = suppliersSnap.docs
            .map((doc) => SupplierModel.fromFirestore(doc, companyId: company.id))
            .toList();
        final orders = ordersSnap.docs
            .map((doc) => OrderModel.fromFirestore(doc, companyId: company.id))
            .toList();
        final supplierKeyById = <String, String>{};
        final companyLabel = companyLabelById[company.id] ?? company.id;

        for (final supplier in suppliers) {
          final supplierId = supplier.id.trim();
          if (supplierId.isEmpty) continue;
          final key = _supplierNetworkKey(
            fallback: '${company.id}_$supplierId',
            name: supplier.name,
            email: supplier.email,
            phone: supplier.phone,
          );
          supplierKeyById[supplierId] = key;
          final accumulator = accumulators.putIfAbsent(
            key,
            () => _OwnerSupplierAccumulator(
              name: supplier.name,
              email: supplier.email?.trim(),
              phone: supplier.phone?.trim(),
            ),
          );
          accumulator.companyNames.add(companyLabel);
          if ((accumulator.email ?? '').trim().isEmpty &&
              (supplier.email ?? '').trim().isNotEmpty) {
            accumulator.email = supplier.email?.trim();
          }
          if ((accumulator.phone ?? '').trim().isEmpty &&
              (supplier.phone ?? '').trim().isNotEmpty) {
            accumulator.phone = supplier.phone?.trim();
          }
        }

        for (final order in orders) {
          final status = _normalizedStatus(order.status);
          final isOpen = status == 'added' || status == 'confirmed';
          final receivedAt = order.receivedAt ?? order.deliveredAt ?? order.createdAt;
          final isRecentReceived =
              status == 'received' &&
              receivedAt != null &&
              receivedAt.isAfter(recentCutoff);
          if (!isOpen && !isRecentReceived) {
            continue;
          }

          final supplierId = order.supplierId?.trim();
          final key = supplierId != null &&
                  supplierId.isNotEmpty &&
                  supplierKeyById.containsKey(supplierId)
              ? supplierKeyById[supplierId]!
              : _supplierNetworkKey(
                  fallback: '${company.id}_${order.id}',
                  name: order.supplierName,
                  email: null,
                  phone: null,
                );

          final accumulator = accumulators.putIfAbsent(
            key,
            () => _OwnerSupplierAccumulator(
              name: (order.supplierName ?? '').trim().isEmpty
                  ? 'Unknown supplier'
                  : order.supplierName!.trim(),
            ),
          );
          accumulator.companyNames.add(companyLabel);
          if (isOpen) {
            accumulator.openOrders += 1;
          }
          if (isRecentReceived) {
            accumulator.receivedOrdersLast30Days += 1;
          }
        }
      }

      final entries = accumulators.entries
          .map((entry) => entry.value.toEntry(entry.key))
          .where((entry) => entry.companyNames.isNotEmpty)
          .toList()
        ..sort((a, b) {
          final companyCompare = b.companyNames.length.compareTo(
            a.companyNames.length,
          );
          if (companyCompare != 0) return companyCompare;
          final orderCompare = b.openOrders.compareTo(a.openOrders);
          if (orderCompare != 0) return orderCompare;
          return a.supplierName.toLowerCase().compareTo(
            b.supplierName.toLowerCase(),
          );
        });
      return entries;
    });

final ownerPortfolioSummaryProvider = FutureProvider.autoDispose
    .family<OwnerDashboardSummary, _OwnerCompaniesKey>((ref, key) async {
      final companies = await ref.read(ownerCompaniesProvider(key).future);
      if (companies.isEmpty) {
        return OwnerDashboardSummary.empty('portfolio');
      }
      final summaries = await Future.wait(
        companies.map(
          (company) => ref.read(ownerCompanySummaryProvider(company.id).future),
        ),
      );
      final combined = summaries.fold(
        OwnerDashboardSummary.empty('portfolio'),
        (previous, summary) => previous.merge(summary),
      );
      return combined.copyWith(companyCount: companies.length);
    });
