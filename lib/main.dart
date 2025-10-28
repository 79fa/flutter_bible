import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BibleCheckinApp());
}

class BibleCheckinApp extends StatelessWidget {
  const BibleCheckinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '오늘의 말씀 기록',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2B6CB0)),
        useMaterial3: true,
      ),
      home: const RootScaffold(),
    );
  }
}

class RootScaffold extends StatefulWidget {
  const RootScaffold({super.key});

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: const [HomeScreen(), RecordsScreen()],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: '내 기록'),
        ],
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
      ),
    );
  }
}

class StorageKeys {
  static const String readDates = 'readDates'; // List<String> ISO yyyy-MM-dd
  static const String isLoggedIn = 'isLoggedIn'; // bool (stub only)
}

String todayIso() => DateTime.now().toIso8601String().substring(0, 10);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  Set<String> readDateSet = <String>{};
  bool loading = true;
  late final String today;
  late final AnimationController _growController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    today = todayIso();
    _growController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.08).chain(CurveTween(curve: Curves.easeOut)).animate(_growController);
    _load();
  }

  @override
  void dispose() {
    _growController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(StorageKeys.readDates) ?? <String>[];
    setState(() {
      readDateSet = list.toSet();
      loading = false;
    });
  }

  int get totalDays => readDateSet.length;
  bool get isCheckedToday => readDateSet.contains(today);
  
  // 연속 읽기 일수 계산
  int get consecutiveDays {
    if (readDateSet.isEmpty) return 0;
    
    final sortedDates = readDateSet.toList()..sort();
    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);
    
    // 오늘 읽었는지 확인
    if (!readDateSet.contains(todayStr)) {
      // 오늘 읽지 않았다면 어제부터 계산
      final yesterday = today.subtract(const Duration(days: 1));
      final yesterdayStr = yesterday.toIso8601String().substring(0, 10);
      if (!readDateSet.contains(yesterdayStr)) {
        return 0; // 어제도 읽지 않았다면 연속이 끊어짐
      }
    }
    
    int consecutive = 0;
    DateTime currentDate = today;
    
    while (true) {
      final dateStr = currentDate.toIso8601String().substring(0, 10);
      if (readDateSet.contains(dateStr)) {
        consecutive++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    
    return consecutive;
  }

  int _stageForDays(int days) {
    if (days >= 201) return 5; // 열매
    if (days >= 101) return 4; // 큰 나무
    if (days >= 31) return 3;  // 어린나무
    if (days >= 11) return 2;  // 새싹
    if (days >= 1) return 1;   // 씨앗
    return 0;                  // 시작 전
  }

  String _stageLabel(int stage) {
    switch (stage) {
      case 5: return '5단계: 열매 맺는 나무';
      case 4: return '4단계: 큰 나무';
      case 3: return '3단계: 어린나무';
      case 2: return '2단계: 새싹';
      case 1: return '1단계: 씨앗';
      default: return '시작해볼까요?';
    }
  }

  String _stageEmoji(int stage) {
    switch (stage) {
      case 5: return '🍎🌳';
      case 4: return '🌳';
      case 3: return '🌲';
      case 2: return '🌱';
      case 1: return '🌰';
      default: return '✨';
    }
  }

  Future<void> _checkInToday() async {
    if (isCheckedToday) return;
    final prevStage = _stageForDays(totalDays);
    final nextSet = <String>{...readDateSet}..add(today);
    final prefs = await SharedPreferences.getInstance();
    final sorted = nextSet.toList()..sort();
    await prefs.setStringList(StorageKeys.readDates, sorted);
    setState(() {
      readDateSet = nextSet;
    });
    final nextStage = _stageForDays(totalDays);
    if (nextStage > prevStage) {
      await _growController.forward();
      if (mounted) _growController.reverse();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('인증 완료! 누적 ${totalDays}일')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final stage = _stageForDays(totalDays);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _formatKoreanDate(DateTime.now()),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 24),
          ScaleTransition(
            scale: _scaleAnim,
            child: Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE6F0FA),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(_stageEmoji(stage), style: const TextStyle(fontSize: 64)),
            ),
          ),
          const SizedBox(height: 12),
          Text(_stageLabel(stage), style: const TextStyle(fontSize: 16, color: Colors.black87)),
          const SizedBox(height: 8),
          Text('누적 ${totalDays}일', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('연속 ${consecutiveDays}일', style: const TextStyle(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isCheckedToday ? null : _checkInToday,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                isCheckedToday ? '오늘 인증 완료' : '오늘의 말씀 읽기 완료',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatKoreanDate(DateTime date) {
  const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  final y = date.year;
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  final weekday = weekdays[(date.weekday - 1) % 7];
  return '$y년 $m월 $d일 $weekday요일';
}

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
  
  // 연속 읽기 일수 계산 (RecordsScreen용)
  int get consecutiveDays {
    if (readDateSet.isEmpty) return 0;
    
    final today = DateTime.now();
    final todayStr = today.toIso8601String().substring(0, 10);
    
    // 오늘 읽었는지 확인
    if (!readDateSet.contains(todayStr)) {
      // 오늘 읽지 않았다면 어제부터 계산
      final yesterday = today.subtract(const Duration(days: 1));
      final yesterdayStr = yesterday.toIso8601String().substring(0, 10);
      if (!readDateSet.contains(yesterdayStr)) {
        return 0; // 어제도 읽지 않았다면 연속이 끊어짐
      }
    }
    
    int consecutive = 0;
    DateTime currentDate = today;
    
    while (true) {
      final dateStr = currentDate.toIso8601String().substring(0, 10);
      if (readDateSet.contains(dateStr)) {
        consecutive++;
        currentDate = currentDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    
    return consecutive;
  }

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
          // 연속 읽기 일수 정보 카드
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F0FA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      '${totalDays}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF2B6CB0)),
                    ),
                    const Text('누적 일수', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
                Container(width: 1, height: 40, color: Colors.black12),
                Column(
                  children: [
                    Text(
                      '${consecutiveDays}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                    ),
                    const Text('연속 일수', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ],
            ),
          ),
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