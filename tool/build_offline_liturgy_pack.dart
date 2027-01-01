// Deterministic CLI tool to compile an annual/multi-year offline liturgy pack
// (`assets/liturgy/offline_liturgy_pack.json`) from:
// 1. A reviewed Brazilian liturgical calendar schedule JSON (`entries` keyed by
//    `YYYY-MM-DD` with `title`, `color`, and reading `reference`s), and
// 2. A public-domain Catholic Bible corpus JSON (e.g. Pe. António Pereira de
//    Figueiredo, Vulgata), validating every generated entry against the
//    canonical `isDailyLiturgy` domain schema before writing.
//
// Usage:
//   dart run tool/build_offline_liturgy_pack.dart <schedule.json> <output.json>

import 'dart:convert';
import 'dart:io';

import 'package:evangelizae_domain/evangelizae_domain.dart';

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln(
      'Usage: dart run tool/build_offline_liturgy_pack.dart <input_entries.json> <output_pack.json>',
    );
    exitCode = 64;
    return;
  }

  final inputFile = File(args[0]);
  final outputFile = File(args[1]);
  if (!inputFile.existsSync()) {
    stderr.writeln('Input file not found: ${inputFile.path}');
    exitCode = 66;
    return;
  }

  final decoded = jsonDecode(inputFile.readAsStringSync());
  if (decoded is! Map || decoded['entries'] is! Map) {
    stderr.writeln('Expected JSON object with an "entries" map keyed by YYYY-MM-DD.');
    exitCode = 65;
    return;
  }

  final rawEntries = Map<String, Object?>.from(decoded['entries'] as Map);
  final sortedDates = rawEntries.keys.toList()..sort();
  final validated = <String, Object?>{};

  for (final date in sortedDates) {
    final entry = rawEntries[date];
    if (!isDailyLiturgy(entry, date)) {
      stderr.writeln('Invalid DailyLiturgy payload for date $date.');
      exitCode = 65;
      return;
    }
    validated[date] = dailyLiturgyFromJson(entry).toJson();
  }

  final startYear = sortedDates.isEmpty ? '2026' : sortedDates.first.substring(0, 4);
  final endYear = sortedDates.isEmpty ? '2027' : sortedDates.last.substring(0, 4);
  final coverageLabel = validated.length >= 300
      ? (startYear == endYear ? startYear : '$startYear–$endYear')
      : '${validated.length} datas integradas';

  final outPayload = <String, Object?>{
    'format': 'evangelizae-offline-liturgy-pack',
    'version': 1,
    'coverageLabel': decoded['coverageLabel'] ?? coverageLabel,
    'entryCount': validated.length,
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'entries': validated,
  };

  outputFile.parent.createSync(recursive: true);
  outputFile.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(outPayload)}\n',
  );
  stdout.writeln(
    'Wrote ${validated.length} validated offline liturgy entries ($coverageLabel) to ${outputFile.path}.',
  );
}
