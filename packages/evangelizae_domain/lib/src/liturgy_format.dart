/// Editorial formatting of liturgy texts — port of the web repository's
/// `src/lib/liturgyFormat.ts`. Balances paragraphs and psalm stanzas while
/// preserving the exact canonical words; never alters content.
library;

import 'liturgy_dtos.dart';

class TextSegment {
  const TextSegment({required this.type, required this.value});

  final String type; // 'plain' | 'quote' | 'verse'
  final String value;
}

final RegExp _discourseBreakPattern = RegExp(
  r'^(?:[⁰¹²³⁴⁵⁶⁷⁸⁹]+\s*|\d{1,3}[a-d]{0,3}\s*)?(Então|Naquele tempo|E disse|Disse-lhes|Responderam|Respondeu|Mas ele|E por fim|Ora,|Por isso,|Assim que,|E assim,)',
  caseSensitive: false,
);

final RegExp _whitespace = RegExp(r'\s+');
final RegExp _sentencePattern = RegExp(
  r'''[^.!?]+[.!?]+(?:["”'’)]+)?|[^.!?]+$''',
);

String _jsEscapeRegExp(String value) =>
    value.replaceAllMapped(RegExp(r'[.*+?^${}()|[\]\\]'), (match) => '\\${match[0]}');

/// JavaScript-like `parseInt`: consumes the leading decimal digits and
/// ignores the rest (`parseInt('20a') == 20`). Returns null where JS would
/// return NaN.
int? _jsParseIntPrefix(String value) {
  final digits = RegExp(r'^\d{1,3}').firstMatch(value);
  if (digits == null) return null;
  return int.tryParse(digits.group(0)!);
}

List<String> _splitIntoSentences(String raw) {
  final normalized = raw.replaceAll(_whitespace, ' ').trim();
  if (normalized.isEmpty) return const [];
  final matches = _sentencePattern.allMatches(normalized).map((match) => match[0]!.trim()).where((s) => s.isNotEmpty).toList();
  return matches.isEmpty ? [normalized] : matches;
}

/// Formats a liturgy reading or prayer text into balanced editorial
/// paragraphs or responsorial psalm stanzas while preserving the exact
/// canonical words.
List<String> formatLiturgyParagraphs(String text, String kind) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];

  final explicitBlocks = trimmed
      .split(RegExp(r'\n{2,}'))
      .map((block) => block.trim())
      .where((block) => block.isNotEmpty)
      .toList();
  if (explicitBlocks.length > 1) return explicitBlocks;

  final singleLineBreaks = trimmed
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (singleLineBreaks.length > 1) return singleLineBreaks;

  final sentences = _splitIntoSentences(trimmed);

  if (kind == 'PSALM') {
    if (sentences.length <= 2) return [trimmed];
    final stanzas = <String>[];
    for (var index = 0; index < sentences.length; index += 2) {
      stanzas.add(sentences.sublist(index, index + 2 > sentences.length ? sentences.length : index + 2).join(' '));
    }
    return stanzas;
  }

  if (kind == 'PRAYER' || sentences.length <= 3) {
    return [trimmed];
  }

  final paragraphs = <String>[];
  var current = <String>[];
  var currentLength = 0;

  for (final sentence in sentences) {
    final startsNewDiscourse = _discourseBreakPattern.hasMatch(sentence);
    final shouldBreak = current.isNotEmpty &&
        (current.length >= 3 ||
            (current.length >= 2 && currentLength + sentence.length > 280) ||
            (startsNewDiscourse && currentLength > 140));

    if (shouldBreak) {
      paragraphs.add(current.join(' '));
      current = [sentence];
      currentLength = sentence.length;
    } else {
      current.add(sentence);
      currentLength += sentence.length;
    }
  }

  if (current.isNotEmpty) {
    if (paragraphs.isNotEmpty && current.length == 1 && currentLength < 95) {
      paragraphs[paragraphs.length - 1] = '${paragraphs[paragraphs.length - 1]} ${current[0]}';
    } else {
      paragraphs.add(current.join(' '));
    }
  }

  return paragraphs;
}

const Map<String, String> _superscriptDigitMap = {
  '⁰': '0',
  '¹': '1',
  '²': '2',
  '³': '3',
  '⁴': '4',
  '⁵': '5',
  '⁶': '6',
  '⁷': '7',
  '⁸': '8',
  '⁹': '9',
};

String _superscriptsToAscii(String raw) {
  final buffer = StringBuffer();
  for (final rune in raw.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_superscriptDigitMap[ch] ?? ch);
  }
  return buffer.toString();
}

String _stripDiacriticsLower(String raw) {
  const map = <String, String>{
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
  };
  final buffer = StringBuffer();
  for (final rune in raw.toLowerCase().trim().runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString().replaceAll(_whitespace, ' ');
}

Set<String> _getReferenceVerseNumbers(String reference) {
  final normalizedRef = reference
      .replaceAll(RegExp(r'[–—]'), '-')
      .replaceAll(RegExp(r'\([^)]*\)'), '');
  final numbers = <String>{};

  // Cross-chapter spans such as "Mt 26,14-27,66" or "Jo 18:1-19:42".
  final crossChapterPattern = RegExp(
    r'(\d+)[,:](\d+[a-z]?)\s*-\s*(\d+)[,:](\d+[a-z]?)',
    caseSensitive: false,
  );
  for (final match in crossChapterPattern.allMatches(normalizedRef)) {
    final ch1 = int.tryParse(match.group(1)!);
    final v1Raw = match.group(2)!.toLowerCase();
    final ch2 = int.tryParse(match.group(3)!);
    final v2Raw = match.group(4)!.toLowerCase();
    final v1 = _jsParseIntPrefix(v1Raw);
    final v2 = _jsParseIntPrefix(v2Raw);
    if (ch1 != null && ch2 != null && ch2 > ch1 && v1 != null && v2 != null) {
      numbers.add(v1Raw);
      numbers.add(v1.toString());
      numbers.add(v2Raw);
      numbers.add(v2.toString());
      for (var verse = v1; verse <= 80; verse += 1) {
        numbers.add(verse.toString());
      }
      for (var verse = 1; verse <= v2; verse += 1) {
        numbers.add(verse.toString());
      }
    }
  }

  final sepMatch = RegExp(r'[,:]').firstMatch(normalizedRef);
  final verseRange = sepMatch != null
      ? normalizedRef
          .substring(sepMatch.start + 1)
          .replaceAll(RegExp(r';\s*\d+\s*[,:]'), ';')
      : normalizedRef.replaceFirst(
          RegExp(r'^\s*(?:\d\s*)?[A-Za-zÀ-ÿ]+\.?\s*'),
          '',
        );

  for (final match in RegExp(
    r'(\d{1,3}[a-z]{0,3})(?:\s*-\s*(\d{1,3}[a-z]{0,3}))?',
    caseSensitive: false,
  ).allMatches(verseRange)) {
    final first = match.group(1)!.toLowerCase();
    final last = match.group(2)?.toLowerCase();
    final firstNumber = _jsParseIntPrefix(first);
    numbers.add(first);
    if (firstNumber != null) numbers.add(firstNumber.toString());
    if (last == null || last == first) continue;

    final lastNumber = _jsParseIntPrefix(last);
    if (firstNumber != null &&
        lastNumber != null &&
        lastNumber >= firstNumber &&
        lastNumber - firstNumber <= 120) {
      for (var verse = firstNumber + 1; verse < lastNumber; verse += 1) {
        numbers.add(verse.toString());
      }
    }
    numbers.add(last);
    if (lastNumber != null) numbers.add(lastNumber.toString());
  }

  return numbers;
}

/// Identifies verse labels present in the item's cited biblical reference
/// (including Unicode superscript digits, long ranges, cross-chapter spans,
/// colon/single-chapter references, and HTML-scraped glued markers).
List<TextSegment> tokenizeLiturgyVerseMarkers(String text, [String? reference]) {
  final verseNumbers = reference == null ? const <String>{} : _getReferenceVerseNumbers(reference);
  final hasUnicodeSuperscripts = RegExp(r'[⁰¹²³⁴⁵⁶⁷⁸⁹]').hasMatch(text);
  if (verseNumbers.isEmpty && !hasUnicodeSuperscripts) {
    return [TextSegment(type: 'plain', value: text)];
  }

  final verseBaseNumbers = <String>{
    for (final v in verseNumbers)
      if (_jsParseIntPrefix(v) case final int base) base.toString(),
  };

  final candidatePattern = RegExp(
    r'''[⁰¹²³⁴⁵⁶⁷⁸⁹]+|\d{1,3}(?:[a-d]{1,3}(?=[\s.,;:!?)\]”’»—–\-A-ZÀ-Ý“"«‘']|$))?''',
  );
  final boundaryBeforePattern = RegExp(r'''[\s,;:;.!?*"“”«»‘’'()\[\]\-–—A-Za-zÀ-ÿ]''');
  final afterPattern = RegExp(r'''[\sA-Za-zÀ-ÿ“"«‘'\-–—]''');
  final segments = <TextSegment>[];
  var cursor = 0;

  for (final match in candidatePattern.allMatches(text)) {
    final raw = match.group(0)!;
    final isUnicodeSuperscript = RegExp(r'^[⁰¹²³⁴⁵⁶⁷⁸⁹]+$').hasMatch(raw);

    if (isUnicodeSuperscript) {
      final asciiDigits = _superscriptsToAscii(raw);
      if (match.start > cursor) {
        segments.add(TextSegment(type: 'plain', value: text.substring(cursor, match.start)));
      }
      segments.add(TextSegment(type: 'verse', value: asciiDigits));
      cursor = match.end;
      continue;
    }

    if (verseNumbers.isEmpty) continue;
    final label = raw.toLowerCase();
    final baseDigits = _jsParseIntPrefix(label)?.toString();
    final matchesVerse = verseNumbers.contains(label) ||
        (baseDigits != null &&
            RegExp(r'^\d{1,3}[a-d]{1,3}$').hasMatch(label) &&
            verseBaseNumbers.contains(baseDigits));
    if (!matchesVerse) continue;

    final before = match.start == 0 ? '' : text[match.start - 1];
    final after = match.end < text.length ? text[match.end] : null;
    final hasBoundaryBefore = match.start == 0 || boundaryBeforePattern.hasMatch(before);
    final hasBoundaryAfter = after != null && afterPattern.hasMatch(after);
    if (!hasBoundaryBefore || !hasBoundaryAfter) continue;

    if (match.start > cursor) {
      segments.add(TextSegment(type: 'plain', value: text.substring(cursor, match.start)));
    }
    segments.add(TextSegment(type: 'verse', value: raw));
    cursor = match.end;
  }

  if (cursor < text.length) {
    segments.add(TextSegment(type: 'plain', value: text.substring(cursor)));
  }
  return segments.isNotEmpty ? segments : [TextSegment(type: 'plain', value: text)];
}

final RegExp _gospelLongMarker = RegExp(r'\b(long[ao]|complet[ao]|extens[ao]|integral)\b');
final RegExp _gospelShortMarker = RegExp(r'\b(breve|curt[ao]|reduzid[ao]|resumid[ao])\b');

int _gospelFormTier(LiturgyReading reading) {
  final haystack = _stripDiacriticsLower('${reading.title} ${reading.reference ?? ''}');
  final hasLong = _gospelLongMarker.hasMatch(haystack);
  final hasShort = _gospelShortMarker.hasMatch(haystack);
  if (hasLong && !hasShort) return 1;
  if (hasShort && !hasLong) return -1;
  return 0;
}

/// Selects the preferred Gospel reading, always favoring the long form over
/// the short form when multiple candidates exist. Ties break by longest text,
/// then original list order.
LiturgyReading? selectPreferredGospel(List<LiturgyReading> items) {
  if (items.isEmpty) return null;
  if (items.length == 1) return items.first;

  var best = items.first;
  var bestTier = _gospelFormTier(best);
  var bestLength = best.text.trim().length;

  for (var i = 1; i < items.length; i += 1) {
    final candidate = items[i];
    final tier = _gospelFormTier(candidate);
    final length = candidate.text.trim().length;
    if (tier > bestTier || (tier == bestTier && length > bestLength)) {
      best = candidate;
      bestTier = tier;
      bestLength = length;
    }
  }
  return best;
}

/// Collects every Gospel reading across [liturgy.groups] and returns the
/// preferred (long) version.
LiturgyReading? selectPreferredGospelFromLiturgy(DailyLiturgy? liturgy) {
  if (liturgy == null) return null;
  final candidates = <LiturgyReading>[
    for (final group in liturgy.groups)
      if (group.kind == ReadingKind.gospel) ...group.items,
  ];
  return selectPreferredGospel(candidates);
}

class ResponsorialPsalm {
  const ResponsorialPsalm({required this.refrain, required this.stanzas});

  final String? refrain;
  final List<String> stanzas;
}

String _stripVerseLabels(String text, String reference) =>
    tokenizeLiturgyVerseMarkers(text, reference)
        .where((segment) => segment.type != 'verse')
        .map((segment) => segment.value)
        .join('');

String _cleanPsalmStanza(String stanza) => stanza
    .replaceAll(RegExp(r'\s*\*\s*'), ' / ')
    .replaceAllMapped(RegExp(r'\s+([,.;!?])'), (match) => match.group(1)!)
    .replaceAll(_whitespace, ' ')
    .replaceAll(RegExp(r'^\s*/|/\s*$'), '')
    .trim();

ResponsorialPsalm formatResponsorialPsalm(String text, String reference, [String? explicitRefrain]) {
  final firstResponse =
      RegExp(r'^\s*R\.\s*([\s\S]*?)(?=\s+\d{1,3}[a-z]{0,3}\s|$)', caseSensitive: false).firstMatch(text);
  final refrain = (explicitRefrain?.trim().isNotEmpty ?? false)
      ? explicitRefrain!.trim()
      : firstResponse?.group(1)?.trim().isNotEmpty ?? false
          ? firstResponse!.group(1)!.trim()
          : null;
  final textAfterOpeningResponse = firstResponse == null ? text : text.substring(firstResponse.end);
  final rawStanzas = firstResponse == null
      ? [textAfterOpeningResponse]
      : textAfterOpeningResponse.split(RegExp(r'\bR\.\s*', caseSensitive: false));
  final escapedRefrain = refrain == null ? null : _jsEscapeRegExp(refrain);
  var stanzas = rawStanzas
      .map((stanza) {
        final withoutRepeatedResponse = escapedRefrain == null
            ? stanza
            : stanza.replaceFirst(RegExp('^\\s*$escapedRefrain\\s*', caseSensitive: false), '');
        final withoutVerseLabels = _stripVerseLabels(withoutRepeatedResponse, reference);
        return _cleanPsalmStanza(withoutVerseLabels);
      })
      .where((stanza) => stanza.isNotEmpty)
      .toList();

  if (stanzas.length <= 1 && !RegExp(r'\bR\.', caseSensitive: false).hasMatch(textAfterOpeningResponse)) {
    final withoutVerseLabels = _stripVerseLabels(textAfterOpeningResponse, reference);
    stanzas = formatLiturgyParagraphs(withoutVerseLabels, 'PSALM')
        .map((stanza) => stanza
            .replaceAll(RegExp(r'\s*\*\s*'), ' / ')
            .replaceAll(_whitespace, ' ')
            .trim())
        .toList();
  }

  return ResponsorialPsalm(
    refrain: refrain,
    stanzas: [
      for (final stanza in stanzas)
        '${stanza.replaceFirst(RegExp(r'\s*–\s*R\.$', caseSensitive: false), '').trim()} – R.',
    ],
  );
}

/// Splits a paragraph into plain text and direct-speech quotations
/// (“...” or "...") so direct speech can receive subtle editorial emphasis
/// without altering content.
List<TextSegment> tokenizeLiturgyQuotes(String paragraph) {
  final regex = RegExp(r'''(“[^”]+”|"[^"]+")''');
  final segments = <TextSegment>[];
  var lastIndex = 0;

  for (final match in regex.allMatches(paragraph)) {
    if (match.start > lastIndex) {
      segments.add(TextSegment(type: 'plain', value: paragraph.substring(lastIndex, match.start)));
    }
    segments.add(TextSegment(type: 'quote', value: match.group(0)!));
    lastIndex = match.end;
  }

  if (lastIndex < paragraph.length) {
    segments.add(TextSegment(type: 'plain', value: paragraph.substring(lastIndex)));
  }

  return segments.isNotEmpty ? segments : [TextSegment(type: 'plain', value: paragraph)];
}
