/// Editorial formatting of liturgy texts — port of the web repository's
/// `src/lib/liturgyFormat.ts`. Balances paragraphs and psalm stanzas while
/// preserving the exact canonical words; never alters content.
library;

class TextSegment {
  const TextSegment({required this.type, required this.value});

  final String type; // 'plain' | 'quote' | 'verse'
  final String value;
}

final RegExp _discourseBreakPattern = RegExp(
  r'^(Então|Naquele tempo|E disse|Disse-lhes|Responderam|Respondeu|Mas ele|E por fim|Ora,|Por isso,|Assim que,|E assim,)',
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

Set<String> _getReferenceVerseNumbers(String reference) {
  final verseRange = reference.split(',').sublist(1).join(',').replaceAll(RegExp(r'\([^)]*\)'), '');
  final numbers = <String>{};

  for (final match
      in RegExp(r'(\d{1,3}[a-z]{0,3})(?:-(\d{1,3}[a-z]{0,3}))?', caseSensitive: false)
          .allMatches(verseRange)) {
    final first = match.group(1)!.toLowerCase();
    final last = match.group(2)?.toLowerCase();
    numbers.add(first);
    if (last == null || last == first) continue;

    final firstNumber = _jsParseIntPrefix(first);
    final lastNumber = _jsParseIntPrefix(last);
    if (firstNumber != null && lastNumber != null && lastNumber - firstNumber <= 30) {
      for (var verse = firstNumber + 1; verse < lastNumber; verse += 1) {
        numbers.add(verse.toString());
      }
    }
    numbers.add(last);
  }

  return numbers;
}

/// Identifies only verse labels present in the item's cited biblical
/// reference.
List<TextSegment> tokenizeLiturgyVerseMarkers(String text, [String? reference]) {
  if (reference == null) return [TextSegment(type: 'plain', value: text)];
  final verseNumbers = _getReferenceVerseNumbers(reference);
  if (verseNumbers.isEmpty) return [TextSegment(type: 'plain', value: text)];

  final candidatePattern = RegExp(r'\d{1,3}[a-z]{0,3}', caseSensitive: false);
  final boundaryBeforePattern = RegExp(r'[\s:;.!?*]');
  final segments = <TextSegment>[];
  var cursor = 0;

  for (final match in candidatePattern.allMatches(text)) {
    final label = match.group(0)!.toLowerCase();
    final before = match.start == 0 ? '' : text[match.start - 1];
    final after = match.end < text.length ? text[match.end] : null;
    final hasBoundaryBefore = match.start == 0 || boundaryBeforePattern.hasMatch(before);
    final hasBoundaryAfter = after != null && RegExp(r'\s').hasMatch(after);
    if (!verseNumbers.contains(label) || !hasBoundaryBefore || !hasBoundaryAfter) continue;

    if (match.start > cursor) segments.add(TextSegment(type: 'plain', value: text.substring(cursor, match.start)));
    segments.add(TextSegment(type: 'verse', value: match.group(0)!));
    cursor = match.end;
  }

  if (cursor < text.length) segments.add(TextSegment(type: 'plain', value: text.substring(cursor)));
  return segments.isNotEmpty ? segments : [TextSegment(type: 'plain', value: text)];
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
