/// Formats a whole-rupee amount with commas, e.g. 12499 -> ₹12,499
String rupees(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '₹$buffer';
}

/// Reads a Firestore value as an int. Returns 0 for null, text, or other types.
int asInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
