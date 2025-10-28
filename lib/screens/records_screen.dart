import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import '../storage/storage_keys.dart';
import '../utils/streak_utils.dart';
import '../widgets/stat_overview_card.dart';

class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  bool loading = true;
  bool isLoggedIn = false; // stub
  Set<String> readDateSet = <String>{};
  DateTime focusedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final logged = prefs.getBool(StorageKeys.isLoggedIn) ?? false;
    final list = prefs.getStringList(StorageKeys.readDates) ?? <String>[];
    setState(() {
      isLoggedIn = logged;
      readDateSet = list.toSet();
      loading = false;
    });
  }

  Future<void> _toggleLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StorageKeys.isLoggedIn, !isLoggedIn);
    setState(() {
      isLoggedIn = !isLoggedIn;
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isLoggedIn ? '로그인 완료 (데모)' : '로그아웃 완료')),
    );
  }

  bool _isRead(DateTime day) {
    final iso = day.toIso8601String().substring(0, 10);
    return readDateSet.contains(iso);
  }

  int get totalDays => readDateSet.length;
  int get consecutiveDays => calculateConsecutiveDays(readDateSet);

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLoggedIn ? '내 기록이 안전하게 보관되고 있어요.' : '소중한 기록을 안전하게 보관하세요!',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isLoggedIn ? '동기화(가정): 로그인 상태' : '구글 계정으로 로그인 (예시)',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _toggleLogin,
                  child: Text(isLoggedIn ? '로그아웃' : '구글로 로그인'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StatOverviewCard(totalDays: totalDays, consecutiveDays: consecutiveDays),
          const SizedBox(height: 16),
          Expanded(
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2035, 12, 31),
              focusedDay: focusedDay,
              onPageChanged: (f) => setState(() => focusedDay = f),
              headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: const Color(0xFF2B6CB0).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                markerDecoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
                markersMaxCount: 1,
              ),
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, focused) => _dayCell(day),
                todayBuilder: (context, day, focused) => _dayCell(day, isToday: true),
                outsideBuilder: (context, day, focused) => _dayCell(day, isOutside: true),
              ),
              eventLoader: (day) => _isRead(day) ? ['read'] : const [],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime day, {bool isToday = false, bool isOutside = false}) {
    final read = _isRead(day);
    final base = TextStyle(
      color: isOutside ? Colors.black26 : Colors.black87,
      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
    );
    return Center(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: read ? const Color(0xFF16A34A).withOpacity(0.15) : null,
          borderRadius: BorderRadius.circular(18),
          border: read ? Border.all(color: const Color(0xFF16A34A), width: 1) : null,
        ),
        child: Text('${day.day}', style: base),
      ),
    );
  }
}


