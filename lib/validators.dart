String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'Enter a valid email';
  }
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Enter a password';
  if (v.length < 6) return 'Use at least 6 characters';
  return null;
}

String? validateTitle(String? value) {
  if ((value ?? '').trim().isEmpty) return 'Please enter a title';
  return null;
}

String formatDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Splits a comma/space separated string into unique, lower-case tags
/// (a leading `#` is dropped).
List<String> parseTags(String input) {
  final seen = <String>{};
  final result = <String>[];
  for (final raw in input.split(RegExp(r'[,\s]+'))) {
    final t = raw.replaceFirst(RegExp(r'^#+'), '').trim().toLowerCase();
    if (t.isNotEmpty && seen.add(t)) result.add(t);
  }
  return result;
}
