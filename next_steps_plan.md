# Evangelizae Mobile — 100% Native & Offline Roadmap

With the domain parity harness (111 tests), 6-stage interactive onboarding, and mobile-first launch threshold complete, this plan transforms the rest of Evangelizae into a **100% self-contained, browser-free, offline-capable native iOS & Android app** powered strictly by native OS system APIs — honoring every **Quiet Technology** guardrail in [MOBILE_PORT_GUIDE.md](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/MOBILE_PORT_GUIDE.md).

```mermaid
flowchart LR
    PA["Phase A\nZero-Browser Purge &\nNative Mobile UI"] --> PB["Phase B\n100% Offline Liturgy\n(Hybrid Opt 1 + 2)"]
    PB --> PC["Phase C\n10-Bead Cord &\nNative File Restore"]
    PC --> PD["Phase D\nOS Boot Alarms, Widget\n& Store Readiness"]
```

---

## Phase A — Zero-Browser Purge, Native System Functions & Mobile UI Unification

An audit of `lib/`, `MainActivity.kt`, `AndroidManifest.xml`, and `AppDelegate.swift` found several leftover web/browser behaviors that kick users out to Chrome/Safari or use browser terminology. Phase A removes **every** browser behavior and unifies the 4 main tabs around native mobile UI and OS APIs.

> [!IMPORTANT]
> **Zero Chrome / Safari / WebView Rule:** `openExternalUrl` and `<data android:scheme="https"/>` browser intents will be **completely removed** from [mobile_ux_platform.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/platform/mobile_ux_platform.dart), [MainActivity.kt](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/kotlin/com/evangelizae/app/MainActivity.kt), [AndroidManifest.xml](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/AndroidManifest.xml), and [AppDelegate.swift](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/ios/Runner/AppDelegate.swift). No button in the app will ever open a browser tab or embed a WebView.

### 1. Replace All Browser Redirects & Web Hacks with Native OS Functions
- **Remove `openExternalUrl(sourceRepositoryUrl)` → Native `OpenSourcePage` + OS Share Sheet ([settings_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/settings_page.dart), [info_pages.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/info_pages.dart)):**
  - Instead of launching GitHub in Chrome, tapping *"Código aberto"* opens a native in-app screen displaying Evangelizae's open-source license, local architecture summary (`evangelizae_app` + `evangelizae_domain`), native app version/build from OS `PackageInfo`, and a **Native System Share (`ACTION_SEND` / `UIActivityViewController`)** button if the user wishes to share the repository info with someone.
- **Remove `openExternalUrl(betaFeedbackUrl)` → Native In-App `FeedbackSheet` + OS Mail/Share Intent ([settings_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/settings_page.dart)):**
  - Instead of dumping users onto a Chrome GitHub login page, tapping *"Enviar feedback"* opens a native bottom sheet (topic selector: *Sugestão*, *Revisão de texto/liturgia*, *Problema técnico* + message input) that dispatches through the phone's **native Mail client (`Intent.ACTION_SENDTO` `mailto:`) or native OS Share Sheet** — zero browser, zero GitHub account required.
- **Remove `openExternalUrl(cnbbDailyLiturgyUrl)` on Liturgy ([liturgy_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/liturgy/liturgy_page.dart)):**
  - Remove the external CNBB browser button; offline fallback is handled natively inside the app via Phase B's Offline Liturgy Pack and the offline Rosary route.
- **Replace Silent Clipboard Dump & Web "Download" Dialog with Pure Native File/Share APIs ([settings_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/settings_page.dart#L80-L140)):**
  - Currently `_exportJson()` silently writes the entire JSON store to `Clipboard.setData(...)` (triggering Android's clipboard toast and polluting user clipboard) and shows *"preparada para download"*.
  - Replace with clean native actions: **Save to Device Files** (`Intent.ACTION_CREATE_DOCUMENT` on Android / `UIDocumentPickerViewController` `.forExporting` on iOS) and **Share Backup File** (`FileProvider` + `Intent.ACTION_SEND` on Android / `UIActivityViewController` on iOS).
- **Purge Leftover Browser Copy in Mobile UI ([info_pages.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/info_pages.dart), [app_pt.arb](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/l10n/app_pt.arb)):**
  - Replace browser strings currently visible in mobile screens (e.g., *"Limpar os dados do navegador"* on `PrivacyPage`, *"preparada para download"*, *"Ver a página inicial pública"*, *"Nesta página"*) with dedicated `mobile*` ARB keys written for a true native mobile device (*armazenamento interno deste aparelho*, *Rever tela de boas-vindas*, *Seções da liturgia*), while keeping shared web ARB keys intact.

### 2. Unify Native Mobile Proportions & System Chrome Across All 4 Tabs
- **Mobile-First `ChapelPageScaffold` ([chapel_page_scaffold.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/shared/chapel_page_scaffold.dart)):** Replace oversized `45sp` desktop `displayMedium` headers with balanced `28–30sp` `Source Serif 4` mobile titles and phone-calibrated spacing (`540dp` measure on phones, `720dp` on tablets).
- **Edge-to-Edge System Bars & Sculpted Bottom Navigation ([main.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/main.dart), [app_theme.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/theme/app_theme.dart)):** Wire `AnnotatedRegion<SystemUiOverlayStyle>` dynamically to light/dark `ChapelTokens` so Android/iOS status bars and gesture navigation bars blend seamlessly with `tokens.paper`.
- **Sanctuary & Liturgy Native Ergonomics ([sanctuary_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/sanctuary/sanctuary_page.dart), [liturgy_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/liturgy/liturgy_page.dart)):** Visual progress bar on the Sanctuary Resume card, native pull-to-refresh (`RefreshIndicator`), sticky reading-section pills, and **Native OS Share (`shareText`)** to share today's Gospel verse via native messaging apps.

---

## Phase B — 100% Offline Daily Liturgy *(Hybrid: Option 1 + Option 2)*

Guarantees that **every screen of Evangelizae works 100% offline** — serving rich synced API text/prayers/reflections when connected recently (**Option 1**), and falling back seamlessly to a bundled annual public-domain Catholic Bible lectionary pack (**Option 2**) even on a fresh install in airplane mode.

```mermaid
flowchart TD
    Req["Open Liturgy for Today (America/Sao_Paulo)"] --> T1{"Same-Day Isar Cache?\n(Today or Rolling Sync)"}
    T1 -->|"Yes"| Cached["Serve CACHED\nFull API Readings + Prayers + Reflection"]
    T1 -->|"No"| Net{"Online API\n/liturgy/today?"}
    Net -->|"200 OK"| Live["Serve LIVE & Save to Isar\n+ Trigger Silent Rolling Window Sync"]
    Net -->|"Offline / Timeout"| T2{"Bundled Annual Pack?\nassets/liturgy/offline_pack_*.json"}
    T2 -->|"Found"| Embedded["Serve EMBEDDED\nBrazil Calendar Refs + Public-Domain Catholic Bible\n(Declared Honestly per §5 & §7.7)"]
    T2 -->|"Out of Pack Year"| HonestOffline["In-App Offline Notice + Direct Rosary Button\n(Zero Browser Redirects)"]
```

1. **Option 1 — Background Today Warm-Up, Cache Pruning & Rolling Window Sync ([liturgy_client.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/liturgy_client.dart), [providers.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/state/providers.dart)):**
   - Quietly warm today's liturgy on `AppShell` startup and prune `evangelizae-liturgy-v3-*` cache keys older than 30 days.
   - Add `prefetchUpcomingDays({int days = 14})` supporting `/liturgy/window?from=YYYY-MM-DD&days=14&timezone=America/Sao_Paulo&locale=pt-BR` (silently no-oping on `404` until the backend route is enabled, and caching all returned days into Isar automatically once live).
2. **Option 2 — Bundled Annual Public-Domain Offline Lectionary Pack (`assets/liturgy/`, [embedded_liturgy.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/embedded_liturgy.dart)):**
   - Build deterministic `assets/liturgy/offline_pack_2026_2027.json` (~350 KB compressed/year) pairing Brazil's liturgical calendar references (`date`, `title`, `color`, `1ª Leitura`, `Salmo`, `2ª Leitura`, `Evangelho`) with the Church-approved public-domain **Pe. António Pereira de Figueiredo (Vulgata)** Bible text.
   - Lazy-load by year/month via an injected `EmbeddedLiturgyLookup` so `evangelizae_domain` stays pure Dart and startup memory stays near zero.
3. **Settings Offline Readiness Card ([settings_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/settings/settings_page.dart)):**
   - Display local offline coverage status (Rosary & devotions offline-ready + Offline Liturgy Pack range + count of synced `CACHED` days).

---

## Phase C — Tactile 10-Bead Decade Cord & Native File Backup/Restore

1. **Custom-Painted 10-Bead Decade Cord in Guided Prayer ([rosary_prayer_screen.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/rosary/rosary_prayer_screen.dart)):**
   - Add a calm, non-animated 10-bead visual decade strip + Pater medallion so the user feels their place in each decade visually without counting numbers, keeping primary controls in the one-handed bottom third (`MOBILE_PORT_GUIDE.md` §6.5 & §7.1).
2. **Native OS File Picker JSON Import / Restore ([persistence_service.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/packages/evangelizae_domain/lib/src/persistence_service.dart), [MainActivity.kt](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/kotlin/com/evangelizae/app/MainActivity.kt), [AppDelegate.swift](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/ios/Runner/AppDelegate.swift)):**
   - Implement native OS Document Picker (`Intent.ACTION_OPEN_DOCUMENT` on Android / `UIDocumentPickerViewController` on iOS) + schema-validated `importJson(String raw)` so users can restore their `.json` backup on a new phone natively without accounts or browsers.
3. **Liturgy → Rosary Contemplation Bridge ([liturgy_page.dart](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/lib/features/liturgy/liturgy_page.dart)):**
   - Quiet end-of-Gospel card (*"Continuar em oração · Rezar os Mistérios de hoje"*) connecting daily Scripture reading directly to the Rosary.

---

## Phase D — Native OS Boot Alarms, Home-Screen Widget & Store Readiness

1. **Android Reboot & Update Reminder Persistence (`BootReceiver.kt` + [AndroidManifest.xml](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/src/main/AndroidManifest.xml)):**
   - Persist active reminder parameters in native `SharedPreferences` and register `BootReceiver` for `ACTION_BOOT_COMPLETED` and `ACTION_MY_PACKAGE_REPLACED` so `AlarmManager` reminders survive device restarts without opening the app.
2. **Native Home-Screen Liturgical Widget (*Capela na Tela Inicial*):**
   - Silent, zero-badge Android AppWidget + iOS WidgetKit extension computing **Today's Liturgical Season & Mystery of the Day** offline (`America/Sao_Paulo`) with 1-tap launch into Sanctuary or Today's Rosary.
3. **CI/CD, Release Signing & Privacy Manifests:**
   - Add `.github/workflows/mobile-ci.yml` (domain parity + `flutter analyze` + a11y/320px widget gates + release APK/AAB build), env/keystore signing in [build.gradle.kts](file:///home/ximarelli/Work/EvangelizaeApp/evangelizae_app/android/app/build.gradle.kts), `ios/Runner/PrivacyInfo.xcprivacy` (declaring zero tracking & zero data collection), and `STORE_READINESS.md`.

---

## Ready to Execute

Click **Proceed** to start implementing **Phase A (Zero-Browser Purge, Native System Functions & Mobile UI Unification)** followed by **Phase B (100% Offline Liturgy)**, or let me know if you want to adjust the order of phases.
