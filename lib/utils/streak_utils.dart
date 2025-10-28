int calculateConsecutiveDays(Set<String> readDateSet, {DateTime? now}) {
  if (readDateSet.isEmpty) return 0;

  final base = now ?? DateTime.now();
  final todayStr = base.toIso8601String().substring(0, 10);

  if (!readDateSet.contains(todayStr)) {
    final y = base.subtract(const Duration(days: 1));
    final yStr = y.toIso8601String().substring(0, 10);
    if (!readDateSet.contains(yStr)) return 0;
  }

  int consecutive = 0;
  DateTime cursor = base;
  while (true) {
    final iso = cursor.toIso8601String().substring(0, 10);
    if (readDateSet.contains(iso)) {
      consecutive++;
      cursor = cursor.subtract(const Duration(days: 1));
    } else {
      break;
    }
  }
  return consecutive;
}


