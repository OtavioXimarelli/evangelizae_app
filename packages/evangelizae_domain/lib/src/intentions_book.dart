/// Persistent, private *Caderno de Intenções* — port of the app's intention
/// book. Pure Dart, no Flutter imports, so it stays reusable and testable.
///
/// Storage contract: `evangelizae-intentions` v1 (see [StorageKeys]).
library;

import 'storage_contract.dart';

/// A single saved personal intention.
class PersonalIntention {
  const PersonalIntention({
    required this.id,
    required this.text,
    required this.isPinned,
    required this.createdAt,
  });

  final String id;
  final String text;
  final bool isPinned;
  final String createdAt;

  PersonalIntention copyWith({
    String? id,
    String? text,
    bool? isPinned,
    String? createdAt,
  }) {
    return PersonalIntention(
      id: id ?? this.id,
      text: text ?? this.text,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'text': text,
        'isPinned': isPinned,
        'createdAt': createdAt,
      };

  factory PersonalIntention.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('PersonalIntention must be an object');
    final map = Map<String, Object?>.from(value);
    final text = map['text'] is String ? map['text'] as String : '';
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > intentionTextMaxLength) {
      throw const FormatException('invalid intention text');
    }
    return PersonalIntention(
      id: map['id'] is String ? map['id'] as String : '',
      text: trimmed,
      isPinned: map['isPinned'] == true,
      createdAt: map['createdAt'] is String ? map['createdAt'] as String : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PersonalIntention &&
      other.id == id &&
      other.text == text &&
      other.isPinned == isPinned &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, text, isPinned, createdAt);
}

/// The persisted intention book (max 12 entries, at most one pinned).
class IntentionsBookState {
  const IntentionsBookState({this.intentions = const <PersonalIntention>[]});

  final List<PersonalIntention> intentions;

  static const IntentionsBookState empty = IntentionsBookState();
  static const IntentionsBookState initial = IntentionsBookState.empty;

  IntentionsBookState copyWith({List<PersonalIntention>? intentions}) {
    return IntentionsBookState(intentions: intentions ?? this.intentions);
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'intentions': [for (final i in intentions) i.toJson()],
      };

  factory IntentionsBookState.fromJson(Object? value) {
    if (value is Map) {
      final intentions = value['intentions'];
      if (intentions is List) {
        if (intentions.length > intentionsBookMaxEntries) {
          throw const FormatException('too many intentions');
        }
        final normalized = <PersonalIntention>[];
        final seenIds = <String>{};
        var seenPin = false;
        for (var i = 0; i < intentions.length; i++) {
          final parsed = PersonalIntention.fromJson(intentions[i]);
          var id = parsed.id.trim();
          if (id.isEmpty) { id = 'intention-${i + 1}'; }
          if (seenIds.contains(id)) {
            var n = 1;
            while (seenIds.contains('intention-$n')) { n++; }
            id = 'intention-$n';
          }
          seenIds.add(id);
          var pinned = parsed.isPinned;
          if (pinned) {
            if (seenPin) {
              pinned = false;
            } else {
              seenPin = true;
            }
          }
          normalized.add(parsed.copyWith(id: id, isPinned: pinned));
        }
        return IntentionsBookState(intentions: normalized);
      }
      // Allow a bare state object without intentions key.
      return const IntentionsBookState();
    }
    throw const FormatException('IntentionsBookState must be an object');
  }

  @override
  bool operator ==(Object other) =>
      other is IntentionsBookState && _listEquals(other.intentions, intentions);

  @override
  int get hashCode => Object.hashAll(intentions);
}

bool _listEquals(List<PersonalIntention> a, List<PersonalIntention> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// ---------------------------------------------------------------------------
// Validation helpers
// ---------------------------------------------------------------------------

const int intentionsBookMaxEntries = 12;
const int intentionTextMaxLength = 140;

bool _validText(String text) {
  final trimmed = text.trim();
  return trimmed.isNotEmpty && trimmed.length <= intentionTextMaxLength;
}

String _trim(String text) => text.trim();

// ---------------------------------------------------------------------------
// Pure operations
// ---------------------------------------------------------------------------

IntentionsBookState addPersonalIntention(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) {
  final trimmed = _trim(text);
  if (!_validText(trimmed)) return state;
  if (state.intentions.length >= intentionsBookMaxEntries) return state;

  final hasPinned = state.intentions.any((i) => i.isPinned);
  final shouldPin = isPinned ?? !hasPinned;

  final newIntention = PersonalIntention(
    id: id ?? '',
    text: trimmed,
    isPinned: shouldPin,
    createdAt: createdAt ?? '',
  );

  var intentions = [...state.intentions, newIntention];
  if (shouldPin) {
    intentions = [
      for (final i in intentions)
        i == newIntention ? i : i.copyWith(isPinned: false),
    ];
  }
  return IntentionsBookState(intentions: intentions);
}

// Top-level generic aliases
IntentionsBookState add(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) =>
    addPersonalIntention(state, text, id: id, createdAt: createdAt, isPinned: isPinned);

IntentionsBookState edit(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    editPersonalIntention(state, target, text);

IntentionsBookState remove(
  IntentionsBookState state,
  Object? target,
) =>
    removePersonalIntention(state, target);

IntentionsBookState pin(
  IntentionsBookState state,
  Object? target,
) =>
    pinPersonalIntention(state, target);

IntentionsBookState unpin(
  IntentionsBookState state, [
  Object? target,
]) =>
    unpinPersonalIntention(state, target);

// Aliases
IntentionsBookState addBookIntention(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) =>
    addPersonalIntention(state, text, id: id, createdAt: createdAt, isPinned: isPinned);

IntentionsBookState addIntentionToBook(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) =>
    addPersonalIntention(state, text, id: id, createdAt: createdAt, isPinned: isPinned);

IntentionsBookState addIntentionEntry(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) =>
    addPersonalIntention(state, text, id: id, createdAt: createdAt, isPinned: isPinned);

IntentionsBookState createPersonalIntention(
  IntentionsBookState state,
  String text, {
  String? id,
  String? createdAt,
  bool? isPinned,
}) =>
    addPersonalIntention(state, text, id: id, createdAt: createdAt, isPinned: isPinned);

IntentionsBookState _resolveEdit(
  IntentionsBookState state,
  Object? target,
  String text,
) {
  final trimmed = _trim(text);
  if (!_validText(trimmed)) return state;

  int? index;
  if (target is int) {
    index = target;
  } else if (target is String) {
    index = state.intentions.indexWhere((i) => i.id == target);
  }
  if (index == null || index < 0 || index >= state.intentions.length) return state;

  final updated = state.intentions[index].copyWith(text: trimmed);
  final intentions = [...state.intentions];
  intentions[index] = updated;
  return IntentionsBookState(intentions: intentions);
}

IntentionsBookState editPersonalIntention(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    _resolveEdit(state, target, text);

IntentionsBookState editBookIntention(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    _resolveEdit(state, target, text);

IntentionsBookState editIntentionEntry(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    _resolveEdit(state, target, text);

IntentionsBookState updatePersonalIntention(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    _resolveEdit(state, target, text);

IntentionsBookState updateIntention(
  IntentionsBookState state,
  Object? target,
  String text,
) =>
    _resolveEdit(state, target, text);

IntentionsBookState _resolveRemove(
  IntentionsBookState state,
  Object? target,
) {
  int? index;
  if (target is int) {
    index = target;
  } else if (target is String) {
    index = state.intentions.indexWhere((i) => i.id == target);
  }
  if (index == null || index < 0 || index >= state.intentions.length) return state;

  final intentions = [
    for (var i = 0; i < state.intentions.length; i++)
      if (i != index) state.intentions[i],
  ];
  return IntentionsBookState(intentions: intentions);
}

IntentionsBookState removePersonalIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState removeBookIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState removeIntentionEntry(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState deletePersonalIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState deleteIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState removeIntentionFromBook(
  IntentionsBookState state,
  Object? target,
) =>
    _resolveRemove(state, target);

IntentionsBookState _resolvePin(
  IntentionsBookState state,
  Object? target,
  bool pinned,
) {
  if (pinned && target == null) {
    // pin requires an explicit target
    return state;
  }
  int? index;
  if (target is int) {
    index = target;
  } else if (target is String) {
    index = state.intentions.indexWhere((i) => i.id == target);
  }
  if (index == null || index < 0 || index >= state.intentions.length) {
    return state;
  }

  final intentions = [
    for (var i = 0; i < state.intentions.length; i++)
      state.intentions[i].copyWith(
        isPinned: pinned && (index == i),
      ),
  ];
  // If pinned==false and target specified, only unpin that one, leave others? spec: unpinning pinned leaves no pin.
  // Simpler: if !pinned, unpin only target, keep others.
  if (!pinned) {
    final result = [...state.intentions];
    result[index] = state.intentions[index].copyWith(isPinned: false);
    return IntentionsBookState(intentions: result);
  }
  return IntentionsBookState(intentions: intentions);
}

IntentionsBookState pinPersonalIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolvePin(state, target, true);

IntentionsBookState pinBookIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolvePin(state, target, true);

IntentionsBookState pinIntentionEntry(
  IntentionsBookState state,
  Object? target,
) =>
    _resolvePin(state, target, true);

IntentionsBookState setPinnedIntention(
  IntentionsBookState state,
  Object? target,
) =>
    _resolvePin(state, target, true);

IntentionsBookState unpinPersonalIntention(
  IntentionsBookState state, [
  Object? target,
]) {
  if (target == null) {
    // unpin all
    return IntentionsBookState(
      intentions: [for (final i in state.intentions) i.copyWith(isPinned: false)],
    );
  }
  return _resolvePin(state, target, false);
}

IntentionsBookState unpinBookIntention(
  IntentionsBookState state, [
  Object? target,
]) =>
    unpinPersonalIntention(state, target);

IntentionsBookState unpinIntentionEntry(
  IntentionsBookState state, [
  Object? target,
]) =>
    unpinPersonalIntention(state, target);

IntentionsBookState clearPinnedIntention(
  IntentionsBookState state, [
  Object? target,
]) =>
    unpinPersonalIntention(state, target);

IntentionsBookState unpinIntention(
  IntentionsBookState state, [
  Object? target,
]) =>
    unpinPersonalIntention(state, target);

// Methods on state via extension
extension IntentionsBookStateOperations on IntentionsBookState {
  IntentionsBookState add(
    String text, {
    String? id,
    String? createdAt,
    bool? isPinned,
  }) =>
      addPersonalIntention(this, text, id: id, createdAt: createdAt, isPinned: isPinned);

  IntentionsBookState addIntention(
    String text, {
    String? id,
    String? createdAt,
    bool? isPinned,
  }) =>
      addPersonalIntention(this, text, id: id, createdAt: createdAt, isPinned: isPinned);

  IntentionsBookState edit(Object? target, String text) =>
      editPersonalIntention(this, target, text);

  IntentionsBookState editIntention(Object? target, String text) =>
      editPersonalIntention(this, target, text);

  IntentionsBookState remove(Object? target) => removePersonalIntention(this, target);

  IntentionsBookState removeIntention(Object? target) =>
      removePersonalIntention(this, target);

  IntentionsBookState pin(Object? target) => pinPersonalIntention(this, target);

  IntentionsBookState pinIntention(Object? target) => pinPersonalIntention(this, target);

  IntentionsBookState unpin([Object? target]) => unpinPersonalIntention(this, target);

  IntentionsBookState unpinIntention([Object? target]) =>
      unpinPersonalIntention(this, target);
}

// ---------------------------------------------------------------------------
// Codecs / envelope helpers
// ---------------------------------------------------------------------------

Map<String, Object?> intentionsBookToJson(IntentionsBookState state) =>
    state.toJson();

IntentionsBookState intentionsBookFromJson(Object? value) {
  if (value is Map<String, Object?>) return IntentionsBookState.fromJson(value);
  if (value is Map) return IntentionsBookState.fromJson(Map<String, Object?>.from(value));
  throw const FormatException('intentions book must be an object');
}

IntentionsBookState intentionsBookFromEnvelope(Object? raw) {
  final envelope = PersistEnvelope.fromJson(raw);
  if (envelope == null) return IntentionsBookState.initial;
  // state may be under 'state' or directly the list
  final state = envelope.state;
  if (state.containsKey('intentions')) {
    return IntentionsBookState.fromJson(state);
  }
  return IntentionsBookState.fromJson(state);
}

// Also support a top-level list of intentions
IntentionsBookState intentionsBookFromJsonList(Object? value) {
  if (value is List) {
    return IntentionsBookState(
      intentions: [for (final i in value) PersonalIntention.fromJson(i)],
    );
  }
  return intentionsBookFromJson(value);
}

// PersonalIntention codec aliases
Map<String, Object?> personalIntentionToJson(PersonalIntention i) => i.toJson();
PersonalIntention personalIntentionFromJson(Object? value) =>
    PersonalIntention.fromJson(value);

/// Returns up to [limit] intention texts to seed a new prayer session,
/// placing the pinned intention first (if any) followed by the remaining
/// saved intentions without duplicates.
List<String> seedSessionIntentions(IntentionsBookState book, {int limit = 5}) {
  if (limit <= 0 || book.intentions.isEmpty) return const <String>[];
  final result = <String>[];
  final seen = <String>{};
  for (final item in book.intentions) {
    if (!item.isPinned) continue;
    final trimmed = item.text.trim();
    if (trimmed.isNotEmpty && seen.add(trimmed)) {
      result.add(trimmed);
      if (result.length >= limit) return result;
    }
  }
  for (final item in book.intentions) {
    if (item.isPinned) continue;
    final trimmed = item.text.trim();
    if (trimmed.isNotEmpty && seen.add(trimmed)) {
      result.add(trimmed);
      if (result.length >= limit) return result;
    }
  }
  return result;
}

/// Lenient local-launch recovery decoder. Never used by import preflight.
IntentionsBookState recoverIntentionsBook(Object? raw) {
  final envelope = PersistEnvelope.fromJson(raw);
  Object? stateValue = envelope?.state ?? raw;
  List? entries;
  if (stateValue is Map) {
    final v = stateValue['intentions'];
    if (v is List) entries = v;
  } else if (stateValue is List) {
    entries = stateValue;
  }
  if (entries == null) return IntentionsBookState.initial;

  final normalized = <PersonalIntention>[];
  final seenIds = <String>{};
  var seenPin = false;
  for (final e in entries) {
    if (normalized.length >= intentionsBookMaxEntries) break;
    PersonalIntention parsed;
    try {
      parsed = PersonalIntention.fromJson(e);
    } catch (_) {
      continue;
    }
    final text = parsed.text.trim();
    if (text.isEmpty || text.length > intentionTextMaxLength) continue;

    var id = parsed.id.trim();
    if (id.isEmpty) id = 'recovered-${normalized.length + 1}';
    if (seenIds.contains(id)) {
      var n = 1;
      while (seenIds.contains('recovered-$n')) {
        n++;
      }
      id = 'recovered-$n';
    }
    seenIds.add(id);

    var pinned = parsed.isPinned;
    if (pinned) {
      if (seenPin) {
        pinned = false;
      } else {
        seenPin = true;
      }
    }

    normalized.add(
      PersonalIntention(
        id: id,
        text: text,
        isPinned: pinned,
        createdAt: parsed.createdAt,
      ),
    );
  }
  return IntentionsBookState(intentions: normalized);
}
