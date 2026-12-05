import 'package:isar_community/isar.dart';

part 'store_entry.g.dart';

/// A single contract entry in the local store. The app persists the same
/// string envelopes the web persists in localStorage — same keys, same
/// JSON — so the public data contract is untouched by the backend choice.
/// Isar gives the strings durable, ACID storage on device.
@collection
class StoreEntry {
  Id id = Isar.autoIncrement;

  /// The contract key (e.g. `evangelizae-prayer-session` or
  /// `evangelizae-liturgy-v3-2026-12-01`).
  @Index(unique: true, replace: true)
  late String key;

  /// The contract value (raw JSON string).
  late String value;
}
