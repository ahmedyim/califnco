/// Reads the display name from a user document, trying each field name used
/// in this project. Falls back to the part of the email before the @.
String profileName(Map<String, dynamic>? data) {
  for (final value in [
    data?['name'],
    data?['fullName'],
    data?['displayName'],
  ]) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  final email = data?['email'];
  if (email is String && email.contains('@')) return email.split('@').first;
  return 'there';
}

/// Reads the phone number, trying both field names.
String profilePhone(Map<String, dynamic>? data) {
  final value = data?['phone'] ?? data?['phoneNumber'];
  return value is String ? value.trim() : '';
}

/// First word of a name, for a friendly greeting ("Abebe Bikila" -> "Abebe").
String firstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty ? name : parts.first;
}
