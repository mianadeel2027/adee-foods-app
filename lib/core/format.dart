import 'package:intl/intl.dart';

final NumberFormat _money = NumberFormat('#,##0', 'en_US');
final NumberFormat _money2 = NumberFormat('#,##0.##', 'en_US');

String rs(num? value) {
  final v = value ?? 0;
  return 'Rs. ${v == v.roundToDouble() ? _money.format(v) : _money2.format(v)}';
}

String compact(num? value) {
  final v = (value ?? 0).toDouble();
  if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(1)}Cr';
  if (v >= 100000) return '${(v / 100000).toStringAsFixed(1)}L';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
  return v.toStringAsFixed(0);
}

DateTime? parseDate(dynamic value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

String dateTimeLabel(dynamic value) {
  final d = parseDate(value);
  if (d == null) return '';
  return DateFormat('d MMM yyyy, h:mm a').format(d);
}

String dateLabel(dynamic value) {
  final d = parseDate(value);
  if (d == null) return '';
  return DateFormat('d MMM yyyy').format(d);
}

String statusLabel(String status) {
  switch (status) {
    case 'PENDING':
      return 'Pending';
    case 'CONFIRMED':
      return 'Confirmed';
    case 'PACKED':
      return 'Packed';
    case 'OUT_FOR_DELIVERY':
      return 'Out for delivery';
    case 'DELIVERED':
      return 'Delivered';
    case 'CANCELLED':
      return 'Cancelled';
    default:
      return status;
  }
}

String paymentStatusLabel(String status) {
  switch (status) {
    case 'UNPAID':
      return 'Unpaid';
    case 'PAID':
      return 'Paid';
    case 'FAILED':
      return 'Failed';
    case 'PARTIALLY_REFUNDED':
      return 'Part refunded';
    case 'REFUNDED':
      return 'Refunded';
    default:
      return status;
  }
}

String paymentMethodLabel(String code) {
  switch (code) {
    case 'COD':
      return 'Cash on Delivery';
    case 'CARD':
      return 'Card on Delivery';
    case 'WALLET':
      return 'Mobile Wallet';
    default:
      return code;
  }
}

int asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

double asDouble(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

String asString(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  return v.toString();
}

List<Map<String, dynamic>> asMapList(dynamic v) {
  if (v is! List) return <Map<String, dynamic>>[];
  return v.whereType<Map<String, dynamic>>().toList();
}
