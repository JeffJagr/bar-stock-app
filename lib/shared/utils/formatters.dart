part of '../../app.dart';

String _normalizedStatus(String status) {
  final normalized = status.trim().toLowerCase();
  if (normalized == 'pending') {
    return 'added';
  }
  if (normalized == 'delivered') {
    return 'received';
  }
  return normalized;
}

String _statusLabel(String status) {
  switch (_normalizedStatus(status)) {
    case 'added':
      return 'Added';
    case 'confirmed':
      return 'Confirmed';
    case 'received':
      return 'Received';
    case 'canceled':
      return 'Canceled';
    default:
      return status.trim().isEmpty ? 'Unknown' : status.trim();
  }
}

int _statusPriority(String status) {
  switch (_normalizedStatus(status)) {
    case 'added':
      return 0;
    case 'confirmed':
      return 1;
    case 'received':
      return 2;
    case 'canceled':
      return 3;
    default:
      return 9;
  }
}

Color _statusColor(String status) {
  switch (_normalizedStatus(status)) {
    case 'added':
      return Colors.blue;
    case 'confirmed':
      return Colors.orange;
    case 'received':
      return Colors.green;
    case 'canceled':
      return Colors.redAccent;
    default:
      return Colors.grey;
  }
}

String _formatDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $hh:$mm';
}
