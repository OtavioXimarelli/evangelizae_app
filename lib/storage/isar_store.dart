import 'package:evangelizae_domain/evangelizae_domain.dart';
import 'package:isar_community/isar.dart';

import 'store_entry.dart';

/// [EnumerableStore] (the domain's localStorage-shaped interface) backed by
/// Isar. Reads and writes are synchronous: the payloads are a few KB, the
/// entries are indexed by key, and a synchronous read at startup is what
/// lets the first frame render with real persisted state — the web cannot
/// do this, the app can.
class IsarStore implements EnumerableStore {
  IsarStore(this._isar);

  final Isar _isar;

  IsarCollection<StoreEntry> get _entries => _isar.storeEntrys;

  @override
  String? getItem(String name) {
    final entry = _entries.filter().keyEqualTo(name).findFirstSync();
    return entry?.value;
  }

  @override
  void setItem(String name, String value) {
    _isar.writeTxnSync(() {
      final existing = _entries.filter().keyEqualTo(name).findFirstSync();
      _entries.putSync(
        StoreEntry()
          ..id = existing?.id ?? Isar.autoIncrement
          ..key = name
          ..value = value,
      );
    });
  }

  @override
  void removeItem(String name) {
    _isar.writeTxnSync(() {
      _entries.filter().keyEqualTo(name).deleteAllSync();
    });
  }

  /// Removes every entry whose key starts with [prefix] — used for the
  /// liturgy cache and for the web-compatible "remove all
  /// `evangelizae-*` keys" deletion semantics.
  @override
  void removeByPrefix(String prefix) {
    _isar.writeTxnSync(() {
      _entries.filter().keyStartsWith(prefix).deleteAllSync();
    });
  }

  /// Every key currently persisted (contract keys only live here, but the
  /// enumeration keeps export/deletion honest).
  @override
  Iterable<String> keys() => _entries.where().findAllSync().map((entry) => entry.key);
}
