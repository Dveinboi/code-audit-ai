import 'dart:convert';
import 'dart:io';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class SarifExportService {
  static String _sarifLevel(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
      case 'high':
        return 'error';
      case 'medium':
        return 'warning';
      default:
        return 'note';
    }
  }

  static Map<String, dynamic> _parseLocation(String evidence) {
    final first = evidence.split(',').first.trim();
    final clean = first.replaceAll(RegExp(r'\s*\(\+\d+\s+more\)$'), '');
    final idx = clean.lastIndexOf(':');
    if (idx > 0) {
      final path = clean.substring(0, idx).trim();
      final line = int.tryParse(clean.substring(idx + 1).trim()) ?? 1;
      return {'uri': path.isEmpty ? 'repository' : path, 'line': line > 0 ? line : 1};
    }
    return {'uri': clean.isEmpty || clean == 'Repository-wide' ? 'repository' : clean, 'line': 1};
  }

  static Future<String> generateAndSaveSarif(Map<String, dynamic>? reportData, String repoName) async {
    final findings = (reportData?['detailed_findings'] as List<dynamic>?) ?? [];
    final rulesMap = <String, Map<String, dynamic>>{};
    final results = <Map<String, dynamic>>[];

    for (final raw in findings) {
      if (raw is! Map) continue;
      final ruleId = (raw['rule']?.toString().isNotEmpty == true)
          ? raw['rule'].toString()
          : (raw['id']?.toString() ?? 'CODEAUDIT-001');
      final title = raw['title']?.toString() ?? 'CodeAudit Finding';
      final impact = raw['impact']?.toString() ?? '';
      final rec = raw['recommendation']?.toString() ?? '';
      final severity = raw['severity']?.toString() ?? 'Medium';
      final loc = _parseLocation(raw['evidence']?.toString() ?? '');

      rulesMap.putIfAbsent(ruleId, () => {
        'id': ruleId,
        'name': title,
        'shortDescription': {'text': title},
        'help': {'text': rec.isNotEmpty ? rec : title},
      });

      results.add({
        'ruleId': ruleId,
        'level': _sarifLevel(severity),
        'message': {'text': impact.isNotEmpty ? '$title — $impact' : title},
        'locations': [
          {
            'physicalLocation': {
              'artifactLocation': {'uri': loc['uri']},
              'region': {'startLine': loc['line']},
            }
          }
        ],
        'properties': {
          'category': raw['category'],
          'severity': severity,
          'tool': raw['tool'],
          if (raw['tp_probability'] != null) 'ml_tp_probability': raw['tp_probability'],
          if (raw['blast_radius'] != null) 'blast_radius': raw['blast_radius'],
        },
      });
    }

    final sarif = {
      r'$schema': 'https://json.schemastore.org/sarif-2.1.0.json',
      'version': '2.1.0',
      'runs': [
        {
          'tool': {
            'driver': {
              'name': 'CodeAudit AI',
              'version': '4.0',
              'informationUri': 'https://github.com/CodeAudit-AI',
              'rules': rulesMap.values.toList(),
            }
          },
          'results': results,
        }
      ],
    };

    final dir = await getApplicationDocumentsDirectory();
    final safeName = repoName.replaceAll(RegExp(r'[^A-Za-z0-9_.-]+'), '_');
    final file = File('${dir.path}/CodeAudit_Report_$safeName.sarif.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(sarif));
    await OpenFilex.open(file.path);
    return file.path;
  }
}
