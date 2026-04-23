import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text('System Analytics'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('User Distribution'),
            const SizedBox(height: 12),
            _buildUserDistributionChart(),
            const SizedBox(height: 24),
            _sectionHeader('Notice Categories'),
            const SizedBox(height: 12),
            _buildNoticeCategoryChart(),
            const SizedBox(height: 24),
            _sectionHeader('Key Metrics'),
            const SizedBox(height: 12),
            _buildMetricsGrid(),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A237E),
      ),
    );
  }

  Widget _buildUserDistributionChart() {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: FutureBuilder<Map<String, int>>(
        future: _getUserCounts(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final counts = snapshot.data!;
          final total = counts.values.fold(0, (a, b) => a + b);

          return PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: [
                _pieSection('Students', counts['students'] ?? 0, Colors.orange, total),
                _pieSection('Teachers', counts['teachers'] ?? 0, Colors.teal, total),
                _pieSection('Parents', counts['parents'] ?? 0, Colors.purple, total),
              ],
            ),
          );
        },
      ),
    );
  }

  PieChartSectionData _pieSection(String title, int value, Color color, int total) {
    final percentage = total > 0 ? (value / total * 100).toStringAsFixed(1) : '0';
    return PieChartSectionData(
      color: color,
      value: value.toDouble(),
      title: '$percentage%',
      radius: 60,
      titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      badgeWidget: _badge(title, color),
      badgePositionPercentageOffset: 1.3,
    );
  }

  Widget _badge(String title, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(title, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildNoticeCategoryChart() {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: FutureBuilder<Map<String, int>>(
        future: _getCategoryCounts(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final counts = snapshot.data!;
          final categories = counts.keys.toList();

          return BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: (counts.values.isEmpty ? 10 : counts.values.reduce((a, b) => a > b ? a : b) + 2).toDouble(),
              barTouchData: BarTouchData(enabled: true),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      if (value.toInt() >= categories.length) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          categories[value.toInt()],
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: false),
              barGroups: List.generate(categories.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: counts[categories[i]]!.toDouble(),
                      color: Colors.indigo,
                      width: 16,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2,
      children: [
        _metricTile('Total Notices', 'notices', Colors.blue),
        _metricTile('Total Users', 'users', Colors.green),
      ],
    );
  }

  Widget _metricTile(String title, String collection, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: FutureBuilder<int>(
        future: _firestore.collection(collection).count().get().then((v) => v.count ?? 0),
        builder: (context, snapshot) {
          final count = snapshot.data ?? 0;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$count', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          );
        },
      ),
    );
  }

  Future<Map<String, int>> _getUserCounts() async {
    final s = await _firestore.collection('students').count().get();
    final t = await _firestore.collection('teachers').count().get();
    final p = await _firestore.collection('parents').count().get();
    return {
      'students': s.count ?? 0,
      'teachers': t.count ?? 0,
      'parents': p.count ?? 0,
    };
  }

  Future<Map<String, int>> _getCategoryCounts() async {
    final notices = await _firestore.collection('notices').get();
    final Map<String, int> counts = {};
    for (var doc in notices.docs) {
      final cat = doc.data()['category'] ?? 'Other';
      counts[cat] = (counts[cat] ?? 0) + 1;
    }
    return counts;
  }
}
