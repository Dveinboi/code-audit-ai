import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../Issues/category_issues_screen.dart';

class HotspotMapScreen extends StatelessWidget {
  final Map<String, dynamic> reportData;
  final String repoName;

  const HotspotMapScreen({
    super.key,
    required this.reportData,
    required this.repoName,
  });

  static double _sevWeight(String sev) {
    switch (sev.toLowerCase()) {
      case 'critical':
        return 25;
      case 'high':
        return 10;
      case 'medium':
        return 4;
      default:
        return 1;
    }
  }

  List<Map<String, dynamic>> _buildHotspots() {
    final findings = (reportData['detailed_findings'] as List<dynamic>?) ?? [];
    final byFile = <String, Map<String, dynamic>>{};

    for (final raw in findings) {
      if (raw is! Map) continue;
      final ev = (raw['evidence'] ?? '').toString();
      if (ev.isEmpty || ev == 'Repository-wide') continue;
      final first = ev.split(',').first.trim().replaceAll(RegExp(r'\s*\(\+\d+\s+more\)$'), '');
      final idx = first.lastIndexOf(':');
      final file = idx > 0 ? first.substring(0, idx).trim() : first;
      if (file.isEmpty) continue;

      final sev = (raw['severity'] ?? 'Low').toString();
      final tp = (raw['tp_probability'] is num) ? (raw['tp_probability'] as num).toDouble() : 1.0;
      final blast = raw['blast_radius'] is Map ? raw['blast_radius'] as Map : {};
      final inDeg = (blast['import_in_degree'] is num) ? (blast['import_in_degree'] as num).toInt() : 0;
      final churn = (blast['churn_norm'] is num) ? (blast['churn_norm'] as num).toDouble() : 0.0;
      final inCycle = blast['in_cycle'] == true;

      final entry = byFile.putIfAbsent(file, () => {
        'file': file,
        'risk': 0.0,
        'inDegree': inDeg,
        'churn': churn,
        'inCycle': inCycle,
        'issues': <Map<String, dynamic>>[],
        'maxSev': 'Low',
      });
      entry['risk'] = (entry['risk'] as double) + _sevWeight(sev) * tp * (1.0 + 0.15 * inDeg.clamp(0, 5));
      if (inDeg > (entry['inDegree'] as int)) entry['inDegree'] = inDeg;
      if (churn > (entry['churn'] as double)) entry['churn'] = churn;
      if (inCycle) entry['inCycle'] = true;
      (entry['issues'] as List<Map<String, dynamic>>).add(Map<String, dynamic>.from(raw));
      if (_sevWeight(sev) > _sevWeight(entry['maxSev'].toString())) {
        entry['maxSev'] = sev;
      }
    }

    final list = byFile.values.toList();
    list.sort((a, b) => (b['risk'] as double).compareTo(a['risk'] as double));
    return list;
  }

  Color _colorForSev(String sev) {
    switch (sev.toLowerCase()) {
      case 'critical':
      case 'high':
        return const Color(0xFFEF4444);
      case 'medium':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF10B981);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = isDark ? const Color(0xFF111111) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    final hotspots = _buildHotspots();
    final top = hotspots.take(15).toList();
    final maxInDeg = top.fold<double>(3.0, (m, h) => ((h['inDegree'] as int).toDouble() > m) ? (h['inDegree'] as int).toDouble() : m);
    final maxRisk = top.fold<double>(10.0, (m, h) => ((h['risk'] as double) > m) ? (h['risk'] as double) : m);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Danger Map',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
        ),
      ),
      body: SafeArea(
        child: hotspots.isEmpty
            ? Center(
                child: Text(
                  'No file-level hotspots detected!',
                  style: TextStyle(color: subtitleColor, fontSize: 15),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Blast Radius vs. File Risk',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Top-right files have high bug risk AND are imported by many other files.',
                            style: TextStyle(fontSize: 12, color: subtitleColor),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 210,
                            child: ScatterChart(
                              ScatterChartData(
                                minX: -0.5,
                                maxX: maxInDeg + 1,
                                minY: 0,
                                maxY: maxRisk * 1.15,
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: true,
                                  getDrawingHorizontalLine: (_) => FlLine(color: borderColor, strokeWidth: 0.8),
                                  getDrawingVerticalLine: (_) => FlLine(color: borderColor, strokeWidth: 0.8),
                                ),
                                borderData: FlBorderData(show: true, border: Border.all(color: borderColor)),
                                titlesData: FlTitlesData(
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    axisNameWidget: Text('Dependent Files (Blast Radius)', style: TextStyle(fontSize: 11, color: subtitleColor)),
                                    sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: TextStyle(fontSize: 10, color: subtitleColor))),
                                  ),
                                  leftTitles: AxisTitles(
                                    axisNameWidget: Text('Risk', style: TextStyle(fontSize: 11, color: subtitleColor)),
                                    sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: TextStyle(fontSize: 10, color: subtitleColor))),
                                  ),
                                ),
                                scatterSpots: top.map((h) {
                                  final c = _colorForSev(h['maxSev'].toString());
                                  final cnt = (h['issues'] as List).length;
                                  return ScatterSpot(
                                    (h['inDegree'] as int).toDouble(),
                                    h['risk'] as double,
                                    dotPainter: FlDotCirclePainter(
                                      radius: (6 + cnt * 1.5).clamp(6.0, 14.0),
                                      color: c.withValues(alpha: 0.85),
                                      strokeWidth: 1.5,
                                      strokeColor: Colors.white,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Riskiest Files (${hotspots.length})',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 12),
                    ...top.map((h) {
                      final file = h['file'].toString();
                      final issues = h['issues'] as List<Map<String, dynamic>>;
                      final inDeg = h['inDegree'] as int;
                      final churnPct = ((h['churn'] as double) * 100).round();
                      final color = _colorForSev(h['maxSev'].toString());
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor, width: 1.5),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CategoryIssuesScreen(
                                  categoryName: file.split('/').last,
                                  score: '${issues.length}',
                                  scoreColor: color,
                                  categoryIssues: issues,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 40,
                                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        file,
                                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: textColor),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${issues.length} issue(s) • Used by $inDeg file(s)${churnPct > 0 ? ' • $churnPct% churn' : ''}${h['inCycle'] == true ? ' • In Cycle' : ''}',
                                        style: TextStyle(fontSize: 12, color: subtitleColor),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right, color: subtitleColor),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
      ),
    );
  }
}
