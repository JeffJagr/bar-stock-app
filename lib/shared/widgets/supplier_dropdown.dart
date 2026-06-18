part of '../../app.dart';

class _SupplierDropdown extends ConsumerWidget {
  const _SupplierDropdown({
    required this.companyId,
    required this.selectedSupplierId,
    required this.onChanged,
  });

  final String? companyId;
  final String? selectedSupplierId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (companyId == null) {
      return const Text('Select a company to choose suppliers');
    }

    final suppliersAsync = ref.watch(suppliersStreamProvider(companyId!));
    return suppliersAsync.when(
      data: (suppliers) {
        final dedupedSuppliers =
            <String, SupplierModel>{
                  for (final supplier in suppliers)
                    if (supplier.id.trim().isNotEmpty)
                      supplier.id.trim(): supplier,
                }
                .values
                .toList(growable: false);
        final items = <DropdownMenuItem<String?>>[
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('No supplier'),
          ),
          ...dedupedSuppliers.map(
            (s) => DropdownMenuItem<String?>(
              value: s.id.trim(),
              child: Text(s.name),
            ),
          ),
        ];
        final validIds = dedupedSuppliers.map((s) => s.id.trim()).toSet();
        final selectedId = selectedSupplierId?.trim();
        final effectiveSelected =
            (selectedId != null && validIds.contains(selectedId))
                ? selectedId
                : null;
        return InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Supplier',
            border: OutlineInputBorder(),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              isExpanded: true,
              value: effectiveSelected,
              items: items,
              onChanged: onChanged,
            ),
          ),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(),
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Supplier list unavailable'),
          Text(
            '$e',
            style: const TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }
}

