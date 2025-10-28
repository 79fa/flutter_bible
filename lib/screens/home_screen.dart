import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../storage/storage_keys.dart';
import '../utils/date_utils.dart';
import '../utils/streak_utils.dart';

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
  int get consecutiveDays => calculateConsecutiveDays(readDateSet);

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
            formatKoreanDate(DateTime.now()),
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


