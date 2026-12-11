import 'package:flutter/material.dart';
import '../Issues/issues_screen.dart';

class MlInsightsScreen extends StatelessWidget {
  final Map<String, dynamic> reportData;
  final String repoName;

  const MlInsightsScreen({
    super.key,
    required this.reportData,
    required this.repoName,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = isDark ? const Color(0xFF111111) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    final app = reportData['applicability'];
    final scanMeta = (app is Map && app['_scan'] is Map) ? app['_scan'] as Map : {};
    final mlStats = (scanMeta['ml_stats'] is Map) ? scanMeta['ml_stats'] as Map : {};
    final nativeStats = (scanMeta['native_stats'] is Map) ? scanMeta['native_stats'] as Map : {};
    final modelMetrics = (mlStats['model_metrics'] is Map) ? mlStats['model_metrics'] as Map : {};
    final thresholds = (mlStats['thresholds'] is Map) ? mlStats['thresholds'] as Map : {};

    final rawAlerts = (mlStats['raw_code_alerts'] ?? 0) as num;
    final verified = ((mlStats['verified_count'] ?? 0) as num) + ((mlStats['review_count'] ?? 0) as num);
    final filtered = (mlStats['filtered_noise_count'] ?? 0) as num;
    final noisePct = (mlStats['noise_reduction_pct'] ?? 0) as num;
    final rawScore = (mlStats['raw_overall_score'] ?? reportData['overall_score'] ?? 0) as num;
    final calScore = (mlStats['calibrated_overall_score'] ?? reportData['overall_score'] ?? 0) as num;
    final modelActive = mlStats['model_active'] == true;

    final taintCnt = nativeStats['taint_count'] ?? 0;
    final cloneCnt = nativeStats['clone_count'] ?? 0;
    final cogCnt = nativeStats['cognitive_count'] ?? 0;
    final gitCommits = nativeStats['git_total_commits'] ?? 0;
    final testCovPct = (((nativeStats['test_covered_ratio'] ?? 0) as num) * 100).round();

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
          'ML Triage & Native Engine',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Signal-to-Noise Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF064E3B), const Color(0xFF0F172A)]
                        : [const Color(0xFFECFDF5), const Color(0xFFF8FAFC)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.psychology_outlined, color: Color(0xFF10B981), size: 22),
                        const SizedBox(width: 8),
                        Text(
                          modelActive ? 'XGBoost + SHAP Triage Active' : 'Native Engine Active',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _statPill('Raw Code Alerts', '$rawAlerts', textColor, subtitleColor),
                        _statPill('Verified Risks', '$verified', const Color(0xFF10B981), subtitleColor),
                        _statPill('Noise Filtered', '$filtered (${noisePct.toStringAsFixed(0)}%)', const Color(0xFFF59E0B), subtitleColor),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Raw vs Calibrated Score Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Score Calibration Impact', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
                    const SizedBox(height: 6),
                    Text(
                      'Calibrated scores weight each alert by ML true-positive probability and module blast radius, preventing false positives from dragging down your score.',
                      style: TextStyle(fontSize: 12.5, color: subtitleColor, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _scoreBox('Raw Unfiltered', '${rawScore.toInt()}/100', subtitleColor, isDark),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.arrow_forward, color: Color(0xFF10B981)),
                        ),
                        Expanded(
                          child: _scoreBox('ML Calibrated', '${calScore.toInt()}/100', const Color(0xFF10B981), isDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Native tree-sitter Analyzer Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CodeAudit Native Engine (tree-sitter + Git)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
                    const SizedBox(height: 12),
                    _kvRow('Source → Sink Taint Paths', '$taintCnt', textColor, subtitleColor),
                    _kvRow('Structural AST Clones', '$cloneCnt', textColor, subtitleColor),
                    _kvRow('High Cognitive Complexity Fns', '$cogCnt', textColor, subtitleColor),
                    _kvRow('Git History Commits Mined', '$gitCommits', textColor, subtitleColor),
                    _kvRow('AST Test-to-Source Coverage', '$testCovPct%', textColor, subtitleColor),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const SizedBox(height: 20),

              if (filtered > 0)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const IssuesScreen(initialShowNoise: true)),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.filter_alt_outlined, size: 20),
                    label: Text(
                      'Inspect $filtered Filtered False Positives',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statPill(String label, String value, Color valColor, Color subColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: valColor)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11.5, color: subColor)),
      ],
    );
  }

  Widget _scoreBox(String title, String score, Color accent, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(score, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: accent)),
        ],
      ),
    );
  }

  Widget _kvRow(String k, String v, Color textColor, Color subColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontSize: 13.5, color: subColor)),
          Text(v, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: textColor)),
        ],
      ),
    );
  }
}
