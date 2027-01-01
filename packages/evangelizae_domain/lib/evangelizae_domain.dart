/// Pure-Dart domain for the Evangelizae mobile app: the 75-step Rosary
/// engine, day and liturgical-season calculation, liturgy formatting and
/// API client, prayer state, preferences, and the persisted storage
/// contract shared with the web app.
///
/// This library must never gain a Flutter import — it exists so a desktop
/// target can reuse it unchanged.
library;

export 'src/day_context.dart';
export 'src/home_widget_snapshot.dart';
export 'src/devotions/lagrimas.dart';
export 'src/devotions/sao_jose.dart';
export 'src/embedded_liturgy.dart';
export 'src/intentions_book.dart';
export 'src/liturgical_date.dart';
export 'src/liturgy_client.dart';
export 'src/liturgy_dtos.dart';
export 'src/liturgy_format.dart';
export 'src/mobile_ux.dart';
export 'src/persistence_service.dart';
export 'src/preferences.dart';
export 'src/prayer_state.dart';
export 'src/rosary_bead_track.dart';
export 'src/rosary_enrichment.dart';
export 'src/rosary_engine.dart';
export 'src/rosary_progress.dart';
export 'src/storage_contract.dart';
