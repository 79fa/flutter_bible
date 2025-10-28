String todayIso() => DateTime.now().toIso8601String().substring(0, 10);

String formatKoreanDate(DateTime date) {
  const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  final y = date.year;
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  final weekday = weekdays[(date.weekday - 1) % 7];
  return '$y년 $m월 $d일 $weekday요일';
}


