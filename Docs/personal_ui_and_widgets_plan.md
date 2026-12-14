# Evangelizae Mobile — Personal Sanctuary UI & Native Home-Screen Widgets Plan

> **Scope:** Elevated "Modern Chapel" personalization inside the app + 100% offline-capable native Android AppWidgets & iOS WidgetKit (Home & Lock Screen) widgets — honoring every **Quiet Technology** and **Modern Chapel** guardrail in [MOBILE_PORT_GUIDE.md](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/MOBILE_PORT_GUIDE.md) (local-first, account-free, zero browser redirects, and zero streak/badge pressure).

---

## Agreed Product & Design Decisions

1. **In-App Personalization & UI Upgrades:**
   - Persistent personal intentions (*Caderno de Intenções*) on Sanctuary that carry across sessions.
   - Adaptive Sanctuary & 1-tap prayer tailored to `prayerWindow`, `preferredDevotion`, and `familiarity`.
   - Elevated "Modern Chapel" craft (custom sacred nav icons, Deep Chapel Green liturgical header, Mystery fruit & Gospel verse preview).
2. **Native OS Home-Screen & Lock-Screen Widgets (*Capela na Tela Inicial*):**
   - **Capela Diária** (Medium `4×2`): greeting/feast, today's Mystery or active step progress, and 1-tap Pray/Resume.
   - **Mistério & Tempo Litúrgico** (Small `2×2`): compact vestment accent, liturgical season, and today's Mystery or devotion.
   - **Evangelho do Dia** (Medium/Large `4×3`): liturgical title, Gospel reference & opening verse excerpt (100% offline-ready).
   - **Ritmo Silencioso & Intenção** (Medium `4×2`): quiet 7-day prayer marks (no streak numbers) + pinned personal intention.
3. **Platform Scope:** Android (`AppWidgetProvider` + `RemoteViews`) and iOS (`WidgetKit` Home Screen & Lock Screen) with custom scheme deep links (`evangelizae://*`) into Sanctuary, Prayer, Liturgy, and Intentions.
4. **Visual Atmosphere:** Signature Deep Chapel Green (`#1D2927` / `#101513`) hero + Adaptive Warm Paper (`#F3ECDF`) / Dark (`#171916`) surfaces, with a user-selectable widget palette in Settings (*Capela Verde*, *Papel Marfim*, *Automático*).

---

## Architecture Overview

```mermaid
flowchart TD
    subgraph Domain["evangelizae_domain (Pure Dart · 100% Offline)"]
        IB["IntentionsBookState\n(evangelizae-intentions v1)"]
        MUX["MobileUxPreferences v3\n(familiarity · preferredDevotion · widgetPalette)"]
        SNAP["HomeWidgetSnapshot\n(Today + 7-Day Rolling Offline Schedule)"]
    end

    subgraph AppUI["Flutter App UI (Modern Chapel Craft)"]
        HERO["Deep Chapel Green Sanctuary Hero\n(Greeting · Vestment · Prayer Window Rhythm)"]
        PRAY["Adaptive 1-Tap Prayer Card\n(Mystery Fruit · Familiarity Guidance · Preferred Devotion)"]
        BOOK["Caderno de Intenções Card & Sheet\n(Pinned & Persistent Intentions)"]
        GOSPEL["Editorial Gospel Verse Card\n(Opening Scripture Excerpt)"]
        NAV["Custom Vector Chapel Nav Icons"]
    end

    subgraph NativeOS["Native OS Widgets & Deep Links (evangelizae://*)"]
        AND["Android AppWidgetProvider (Kotlin + RemoteViews)\n4 Resizable Widgets · Light/Dark/Chapel Palettes"]
        IOS["iOS WidgetKit Extension (SwiftUI + App Group)\nSmall/Medium/Large + Lock Screen Rectangular/Inline"]
    end

    IB --> SNAP
    MUX --> SNAP
    IB --> BOOK
    MUX --> PRAY
    SNAP -->|"MethodChannel sync\non state change"| AND
    SNAP -->|"Shared App Group JSON\n+ WidgetCenter reload"| IOS
    AND -->|"evangelizae://pray · liturgy · intentions"| AppUI
    IOS -->|"evangelizae://pray · liturgy · intentions"| AppUI
```

---

## Phase 1 — Pure-Dart Personalization & Widget Snapshot Engine (`packages/evangelizae_domain`)

All new state stays strictly on-device under the `evangelizae-*` key prefix so JSON export, native restore, and complete deletion in [persistence_service.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/persistence_service.dart) cover it automatically without altering the web-compatible `evangelizae-preferences` v4 or `evangelizae-prayer-session` v3 contracts:

1. **Persistent *Caderno de Intenções* (`intentions_book.dart`, [storage_contract.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/storage_contract.dart)):**
   - Add `PersonalIntention` (`id`, `text` ≤ 140 chars, `isPinned`, `createdAt`) and `IntentionsBookState` persisted under `StorageKeys.intentionsBook = 'evangelizae-intentions'` (`version: 1`, up to 12 saved intentions).
   - Connect onboarding Stage 6 ([first_intention_step.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/onboarding/steps/first_intention_step.dart)) and in-prayer intentions ([rosary_intentions_sheet.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/rosary/rosary_intentions_sheet.dart)) so saved intentions persist across sessions and automatically seed new prayer sessions when desired.
2. **Widget Palette Preference ([mobile_ux.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/mobile_ux.dart), [storage_contract.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/storage_contract.dart)):**
   - Extend `MobileUxPreferences` (`v2 → v3` lossless migration) with `WidgetPalette { chapelGreen, warmPaper, systemAuto }` (default: `chapelGreen`).
3. **7-Day Offline `HomeWidgetSnapshot` Builder (`home_widget_snapshot.dart`):**
   - Pure-Dart serializer generating both **current live state** (greeting, active session `step/total`, `completedToday`, quiet 7-day `S T Q Q S S D` marks, pinned intention, widget palette) and a **pre-computed 7-day rolling liturgical & Mystery table** (`America/Sao_Paulo`, including celebration title, vestment color, Mystery/preferred devotion, and Gospel reference + opening verse excerpt from cache or [offline_liturgy_pack.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/storage/offline_liturgy_pack.dart)).
   - Because 7 days are pre-computed in the snapshot, OS widgets roll over accurately at midnight **100% offline** even if the user hasn't opened the app in days.
   - Pass localized season, mystery, and devotion labels plus time-of-day greeting from the Flutter adapter (`home_widget_snapshot_adapter.dart`) with pure-Dart Portuguese defaults, and include the first mystery's spiritual fruit (`mysteryFruit`) for widget display.
4. **Session Intention Seeding (`intentions_book.dart`, `providers.dart`):**
   - Provide `seedSessionIntentions(IntentionsBookState, {int limit = 5})` (pinned intention first, then remaining entries up to 5) so starting a fresh prayer session seeds saved *Caderno de Intenções* entries automatically without overwriting onboarding drafts.

---

## Phase 2 — Elevated "Modern Chapel" UI & Personal Sanctuary (`lib/`)

1. **Signature Deep Chapel Green Sanctuary Hero ([sanctuary_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/sanctuary/sanctuary_page.dart)):**
   - Replace the plain text top header with a sculpted **Deep Chapel Green (`#1D2927` light / `#101513` dark)** sanctuary threshold card featuring a subtle `EvangelizaeMark` arch watermark, `brassPale` / `seasonAccent` ornament rule, liturgical vestment badge, personalized time-of-day greeting (`Bom dia, Ana.`), liturgical season & feast, and a calm **Daily Rhythm Whisper** tuned to `preferences.prayerWindow` (welcoming the user during their chosen morning/afternoon/evening window or resting quietly once today's prayer is complete).
2. **Adaptive 1-Tap Prayer Card ([sanctuary_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/sanctuary/sanctuary_page.dart), [rosary_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/rosary/rosary_page.dart)):**
   - **True 1-Tap Entry:** Primary CTA launches [rosary_prayer_screen.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/rosary/rosary_prayer_screen.dart) immediately for the user's `preferredDevotion` (Today's Rosary Mystery, *Terço de São José*, or *Coroa das Lágrimas*) — or resumes at the exact bead if a session is in progress — paired with a quiet secondary action to browse all mysteries/devotions on the Rosary tab.
   - **Mystery Fruit & Familiarity Tailoring:** Displays the first Mystery & spiritual fruit preview; adapts micro-guidance to `mobileUx.familiarity` (`beginner` gets a 1-tap *"Como rezar passo a passo"* pill; `returning` gets a gentle unhurried welcome; `regular` stays ultra-clean).
3. ***Caderno de Intenções* Sanctuary Card & Sheet (`lib/features/sanctuary/intentions_book_sheet.dart`):**
   - Dedicated quiet card on Sanctuary displaying the user's pinned intention (or saved intentions summary) with 1-tap access to add, pin, edit, or remove local intentions.
4. **Editorial Gospel Verse Preview Card ([sanctuary_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/sanctuary/sanctuary_page.dart)):**
   - Upgrades the Sanctuary Liturgy panel with a vestment accent bar, celebration title, Gospel reference, and a 2–3 line `Source Serif 4` opening verse excerpt from today's validated `DailyLiturgy`.
5. **Custom Sacred Vector Bottom Navigation (`lib/features/shared/chapel_icons.dart`, [main.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/main.dart)):**
   - Replace generic Material `home` / `spa` / `menu_book` / `tune` icons with custom-drawn `CustomPainter` vector icons matching [sacred_ornament.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/shared/sacred_ornament.dart): *Capela* (pointed arch & cross), *Rosário* (bead loop & pendant cross), *Lecionário* (open codex & ribbon), and *Ajustes* (architectural brass sliders).
6. **Direct Personalization & Widget Controls in Settings ([settings_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/settings_page.dart)):**
   - Let users adjust `preferredDevotion`, `familiarity`, and **Home-Screen Widget Palette** (*Capela Verde*, *Papel Marfim*, *Automático*) directly in *Ajustes* without redoing all 6 onboarding stages.
7. **Strict L10n ARB Contract ([app_pt.arb](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/l10n/app_pt.arb)):**
   - Add dedicated `mobile*` ARB keys (and regenerate via `flutter gen-l10n`) for all new Sanctuary, Settings, *Caderno de Intenções*, and snapshot labels so zero user-facing copy is hardcoded in widgets or sheets.

---

## Phase 3 — Native OS Home-Screen & Lock-Screen Widgets (*Capela na Tela Inicial*)

1. **Platform Channel Sync & Browser-Free Deep Links ([mobile_ux_platform.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/platform/mobile_ux_platform.dart), [providers.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/state/providers.dart), [main.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/main.dart)):**
   - Add `syncHomeWidgetSnapshot(String json)` + `clearHomeWidgetSnapshot()` (invoked automatically on preference, intention, prayer-step, liturgy, and `deleteAll` updates).
   - Add custom scheme deep-link handling (`evangelizae://sanctuary`, `evangelizae://pray`, `evangelizae://liturgy`, `evangelizae://intentions` — zero `https://` browser intents) in [MainActivity.kt](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/kotlin/com/evangelizae/app/MainActivity.kt), [AppDelegate.swift](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/ios/Runner/AppDelegate.swift), and `AppShell`.
2. **4 Native Android Widgets (`android/app/src/main/kotlin/com/evangelizae/app/widgets/` + `res/layout/` + `res/xml/` + [AndroidManifest.xml](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/AndroidManifest.xml)):**
   - **`CapelaDiariaWidgetProvider` (Medium `4×2`, resizable):** Personalized greeting/feast, Today's Mystery (or active step progress bar `Passo X de 73` / `✓ Rezado hoje`), and 1-tap **Rezar / Continuar** pill (`evangelizae://pray`), with card-body tap opening `evangelizae://sanctuary`.
   - **`MisterioDiaWidgetProvider` (Small `2×2`):** Compact chapel arch emblem, liturgical vestment accent, season, and Today's Mystery / devotion (`evangelizae://pray`).
   - **`EvangelhoDiaWidgetProvider` (Medium/Large `4×3`, resizable):** Liturgical feast title, vestment bar, Gospel reference, and serif opening verse excerpt (`evangelizae://liturgy`).
   - **`RitmoIntencaoWidgetProvider` (Medium `4×2`):** Quiet 7-day `S T Q Q S S D` prayer dots (no streak numbers) + pinned personal intention (`evangelizae://intentions`).
   - **Android OS Integration Details:** Detect system dark mode via `Configuration.UI_MODE_NIGHT_MASK` for `systemAuto`; include Android 12+ (`API 31+`) `targetCellWidth`/`targetCellHeight` and rounded `@android:id/background` (`20dp`) drawables; refresh all 4 widgets on `ACTION_DATE_CHANGED`, `ACTION_TIMEZONE_CHANGED`, `ACTION_TIME_CHANGED`, `ACTION_BOOT_COMPLETED`, and `ACTION_MY_PACKAGE_REPLACED` via `WidgetRefreshManager.updateAllWidgets`.
3. **iOS WidgetKit Extension (`ios/EvangelizaeWidgets/` + [project.pbxproj](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/ios/Runner.xcodeproj/project.pbxproj)):**
   - **Host & Deep-Link Setup:** Register `CFBundleURLTypes` (`evangelizae`) in `ios/Runner/Info.plist`, configure App Group entitlements (`group.com.evangelizae.app`) on both `Runner.entitlements` and `EvangelizaeWidgets.entitlements`, and relay URLs from `SceneDelegate.swift` (`willConnectTo` / `openURLContexts`) + `AppDelegate.swift` to `getInitialDeepLink` and the `com.evangelizae.app/deep_links` `EventChannel`.
   - Shared App Group (`group.com.evangelizae.app`) reading the same `HomeWidgetSnapshot` JSON in SwiftUI `WidgetBundle` with `TimelineReloadPolicy.after(midnightSaoPaulo)` pre-scheduled across the 7-day rolling table:
     - Home Screen `CapelaDiariaWidget` (`systemMedium`), `MisterioDiaWidget` (`systemSmall`), `EvangelhoDiaWidget` (`systemMedium`, `systemLarge`), and `RitmoIntencaoWidget` (`systemMedium`).
     - Lock Screen widgets (`accessoryRectangular` & `accessoryInline`, guarded with `#available(iOS 16.0, *)` to keep `IPHONEOS_DEPLOYMENT_TARGET = 15.0` compatible) showing liturgical season + Today's Mystery / active prayer progress.
     - `PrivacyInfo.xcprivacy` inside the widget extension declaring zero tracking, zero data collection, and `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`).

---

## Phase 4 — Verification & Release Gates

- **Domain & Contract Suite:** Keep all 111 existing parity tests green + add unit tests for `IntentionsBookState`, `MobileUxPreferences` `v2 → v3` migration, `HomeWidgetSnapshot` 7-day offline rolling date resolution, and `exportJson` / `importJson` / `deleteAll` completeness.
- **UI, A11y & Small-Screen Gates:** Update [widget_test.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/test/widget_test.dart), [stage4_sanctuary_test.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/test/stage4_sanctuary_test.dart), and [stage6_release_gates_test.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/test/stage6_release_gates_test.dart) + add `test/stage7_personal_ui_and_widgets_test.dart` verifying 1-tap prayer, *Caderno de Intenções*, deep-link routing, `48×48dp` labeled tap targets in light & dark modes, and zero overflow at `320×568` with `1.6x` text scaling.
- **Native Build Verification:** Run `flutter analyze`, full `flutter test` suites, and Android debug APK build (`./gradlew assembleDebug`) to verify all Kotlin `AppWidgetProvider` classes, XML `RemoteViews`, and manifest entries compile cleanly.
