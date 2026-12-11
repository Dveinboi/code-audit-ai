import 'package:flutter/material.dart';
import '../ai/ai_screen.dart';
import '../history/history_screen.dart';

class IssueDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> issueData;

  const IssueDetailsScreen({Key? key, required this.issueData}) : super(key: key);

  /// Converts a report finding into the map this screen and the issue lists use.
  static Map<String, dynamic> fromFinding(Map<String, dynamic> finding, [String? jobId]) {
    final code = (finding['code'] ?? '').toString();
    return {
      'title': finding['title'] ?? 'Unknown Issue',
      'severity': finding['severity'] ?? 'Medium',
      'location': finding['evidence'] ?? finding['location'] ?? 'Unknown Location',
      'description': finding['impact'] ?? finding['description'] ?? 'No description specified',
      'recommendation': finding['recommendation'] ?? 'No recommendation',
      // Real code from the repository when the scanner captured it.
      'codeSnippet': code.trim().isNotEmpty
          ? code
          : (finding['priority'] != null
              ? 'Priority: ${finding['priority']}\nConfidence: ${finding['confidence']}'
              : 'No code snippet provided.'),
      'line': finding['category'] ?? finding['line'] ?? 'General',
      'tool': finding['tool'] ?? '',
      'rule': finding['rule'] ?? '',
      'tp_probability': finding['tp_probability'],
      'ml_verdict': finding['ml_verdict'],
      'shap_reasons': finding['shap_reasons'] ?? [],
      'blast_radius': finding['blast_radius'] ?? {},
      'taint_trace': finding['taint_trace'] ?? [],
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111111) : Colors.white;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final snippetBgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final snippetTextColor = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);

    final isHigh = issueData['severity'] == 'High' || issueData['severity'] == 'Critical';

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
          'Issue Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dividerColor, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Title & Severity Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        issueData['title'].toString(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isHigh ? const Color(0xFFFEF2F2).withValues(alpha: isDark ? 0.1 : 1) : const Color(0xFFFEF3C7).withValues(alpha: isDark ? 0.1 : 1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        issueData['severity'].toString(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isHigh ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildMlAndBlastBadges(isDark, textColor, subtitleColor),
                const SizedBox(height: 14),

                // File
                Text('File', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  (issueData['location'] ?? '').toString().contains(':')
                      ? issueData['location'].toString().split(':')[0]
                      : (issueData['location']?.toString() ?? 'Unknown'),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor),
                ),
                const SizedBox(height: 16),

                // Line
                Text('Line', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  issueData['line'].toString(),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor),
                ),
                const SizedBox(height: 16),

                // Description
                Text('Description', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  issueData['description'].toString(),
                  style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569), height: 1.4),
                ),
                const SizedBox(height: 16),

                // Recommendation
                Text('Recommendation', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  issueData['recommendation'].toString(),
                  style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569), height: 1.4),
                ),
                const SizedBox(height: 20),

                // Code Snippet Box
                Text('Code Snippet', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: snippetBgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: dividerColor),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Text(
                      issueData['codeSnippet'].toString(),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        color: snippetTextColor,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
                ..._buildTaintAndShapSections(isDark, textColor, subtitleColor, dividerColor, snippetBgColor),
              ],
            ),
          ),
        ),
      ),

      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: dividerColor, width: 1.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: 1, // Issues tab selected
          onTap: (index) {
            if (index == 0) {
              Navigator.popUntil(context, ModalRoute.withName('/dashboard'));
            } else if (index == 1) {
              // Pop back to the parent Issues screen instead of pushing a duplicate
              Navigator.pop(context);
            } else if (index == 2) {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AiScreen()));
            } else if (index == 3) {
              Navigator.pushNamed(context, '/select_repo');
            } else if (index == 4) {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: bgColor,
          elevation: 0,
          selectedItemColor: const Color(0xFF10B981),
          unselectedItemColor: subtitleColor,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Overview'),
            BottomNavigationBarItem(icon: Icon(Icons.bug_report_outlined), activeIcon: Icon(Icons.bug_report), label: 'Issues'),
            BottomNavigationBarItem(icon: Icon(Icons.auto_awesome_outlined), activeIcon: Icon(Icons.auto_awesome), label: 'AI'),
            BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'New Repo'),
            BottomNavigationBarItem(icon: Icon(Icons.history_outlined), activeIcon: Icon(Icons.history), label: 'History'),
          ],
        ),
      ),
    );
  }

  Widget _buildMlAndBlastBadges(bool isDark, Color textColor, Color subtitleColor) {
    final verdict = (issueData['ml_verdict'] ?? '').toString();
    final tpProb = issueData['tp_probability'];
    final tool = (issueData['tool'] ?? '').toString();
    final blast = issueData['blast_radius'];
    final inDeg = (blast is Map) ? (blast['import_in_degree'] ?? 0) : 0;
    final churn = (blast is Map && blast['churn_norm'] != null)
        ? (((blast['churn_norm'] as num) * 100).round())
        : 0;
    final inCycle = (blast is Map) && (blast['in_cycle'] == true);

    final chips = <Widget>[];
    if (tool.isNotEmpty) {
      chips.add(_chip(tool, const Color(0xFF3B82F6), isDark));
    }
    if (tpProb is num && verdict.isNotEmpty && verdict != 'deterministic' && verdict != 'uncalibrated') {
      final Color c = verdict == 'verified'
          ? const Color(0xFF10B981)
          : (verdict == 'review' ? const Color(0xFFF59E0B) : const Color(0xFF64748B));
      final String label = verdict == 'likely_fp'
          ? 'Likely False Alarm'
          : (verdict == 'verified' ? 'High Confidence' : 'Needs Review');
      chips.add(_chip(label, c, isDark));
    }
    if (inDeg is num && inDeg > 0) {
      chips.add(_chip('Used by $inDeg files', const Color(0xFF8B5CF6), isDark));
    }
    if (churn > 0) {
      chips.add(_chip('Frequently edited', const Color(0xFFF59E0B), isDark));
    }
    if (inCycle) {
      chips.add(_chip('Import Cycle', const Color(0xFFEF4444), isDark));
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 8, runSpacing: 6, children: chips);
  }

  Widget _chip(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  List<Widget> _buildTaintAndShapSections(
    bool isDark,
    Color textColor,
    Color subtitleColor,
    Color dividerColor,
    Color boxBgColor,
  ) {
    final widgets = <Widget>[];
    final trace = issueData['taint_trace'];
    if (trace is List && trace.isNotEmpty) {
      widgets.addAll([
        const SizedBox(height: 20),
        Text('How Data Reaches This Bug', style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: boxBgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: trace.map((step) {
              final s = step is Map ? step : {};
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'L${s['line'] ?? '?'} ${s['role'] ?? ''}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (s['code'] ?? '').toString(),
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: textColor),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ]);
    }

    final shap = issueData['shap_reasons'];
    if (shap is List && shap.isNotEmpty) {
      final isSecurity = (issueData['category'] ?? issueData['line'] ?? '').toString().toLowerCase() == 'security';
      widgets.addAll([
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: boxBgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: dividerColor),
          ),
          child: Theme(
            data: ThemeData(dividerColor: Colors.transparent),
            child: ExpansionTile(
              initiallyExpanded: isSecurity,
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              iconColor: subtitleColor,
              collapsedIconColor: subtitleColor,
              title: Text(
                'ML Explanation (Why Flagged)',
                style: TextStyle(fontSize: 13, color: subtitleColor, fontWeight: FontWeight.w600),
              ),
              children: shap.map((r) {
                final item = r is Map ? r : {};
                final contrib = (item['contribution'] is num) ? (item['contribution'] as num).toDouble() : 0.0;
                final isPos = contrib >= 0;
                final c = isPos ? const Color(0xFFEF4444) : const Color(0xFF10B981);
                final barFrac = (contrib.abs() / 1.0).clamp(0.08, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              (item['label'] ?? item['text'] ?? '').toString(),
                              style: TextStyle(fontSize: 12.5, color: textColor, fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            '${isPos ? '+' : ''}${contrib.toStringAsFixed(2)}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: c),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: barFrac,
                        minHeight: 5,
                        backgroundColor: dividerColor,
                        valueColor: AlwaysStoppedAnimation<Color>(c),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ]);
    }
    return widgets;
  }
}
