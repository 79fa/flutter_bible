import 'package:flutter/material.dart';

class StatOverviewCard extends StatelessWidget {
  final int totalDays;
  final int consecutiveDays;

  const StatOverviewCard({
    super.key,
    required this.totalDays,
    required this.consecutiveDays,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}


