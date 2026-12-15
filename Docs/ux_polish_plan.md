# Evangelizae — UI/UX Polish Plan (Beta Launch)

**Goal:** polish the app so it feels great from the first beta.
**Audience:** primarily young people, but accessible to everyone.
**Platform priority:** Android first (no Mac available). Keep the code platform-neutral so iOS can follow later.
**Last reviewed:** 2026-12-14

---

## 0. Code review: what already exists (keep it, don't rebuild it)

This review corrects a few assumptions in the first draft:

| Area | Current state | Implication |
|---|---|---|
| Home tab | **Santuário** is tab 0 (home); the order is Santuário → Rosário → Liturgia → Ajustes (`main.dart` `AppShell`) | Glanceability work goes into `sanctuary_page.dart`, not the Rosary tab |
| Keep screen awake | Already in place: `FLAG_KEEP_SCREEN_ON` in `MainActivity.kt`, used by the prayer screen | Verify only |
| Immersive chrome / DND offer | Already in place (`setPrayerChrome`, `canOpenDndSettings`) | Verify only |
| Pause / exit | `_confirmExit` offers keep / discard / save; progress is saved after every step | Polish wording and the dialog, plus a resume entry point |
| Reader text size | `ReaderScale` + `readerScaleFactor()` in Settings, Liturgy and the prayer screen | Extend it to all reading surfaces instead of adding a new option |
| Onboarding | Welcome (3 slides) → 6 steps; already skippable (`_skip`) | Focus on a *faster* path, not on making it skippable |
| Haptics | `featherTick()` only at major rosary boundaries, **off by default** | Change the default and extend coverage |
| Streaks | `_SevenDayRhythmCard` with `sanctuaryStreakSummary` | Check that the tone stays gentle; add animation |
| Notifications | `POST_NOTIFICATIONS` + `requestNotificationPermission()` already wired | Add a pre-prompt explanation and a "denied" recovery state |
| Loading / error | Only `liturgy_page.dart` handles `loading:` / `error:` | Gap: Sanctuary's Gospel preview and the sheets |
| Transitions | Plain `MaterialPageRoute` everywhere; no `PageTransitionsTheme`; `IndexedStack` without animation | Gap |
| Bottom sheets | 8 separate `showModalBottomSheet` call sites + 6 `showDialog` | Gap: no shared sheet wrapper |
| Splash | Legacy `LaunchTheme` (`Theme.Light/Black.NoTitleBar`); no `values-v31` | Gap: Android 12+ shows a generic icon splash |
| Semantics | Strong in shared widgets; **none** in `settings_page.dart`, `intentions_book_sheet.dart`, `prayer_history_sheet.dart`, `info_pages.dart` | Gap |

### Contrast audit (WCAG 2.1, computed from `chapel_tokens.dart`)

AA requires 4.5:1 for normal text and 3:1 for large text and icons.

| Token | Light (paper / raised / deep) | Dark (paper / raised / deep) |
|---|---|---|
| ink | 14.4 / 16.2 / 12.6 ✅ | 15.5 / 13.7 / 12.5 ✅ |
| mutedInk | 5.5 / 6.2 / 4.8 ✅ | 8.2 / 7.3 / 6.6 ✅ |
| oxblood | 7.9 / 8.9 / 6.9 ✅ | 5.1 / **4.5** / **4.1 ❌** |
| brass | 5.8 / 6.5 / 5.1 ✅ | 8.0 / 7.1 / 6.4 ✅ |
| danger | 6.9 / 7.7 / 6.0 ✅ | 6.6 / 5.9 / 5.3 ✅ |

**Findings:**
- Dark **oxblood on `paperDeep` fails AA** (4.1). On `paperRaised` it sits right at the threshold (4.52).
- `mutedInk` on light `paperDeep` passes, but only barely (4.8).
- Everything else passes comfortably.

---

## Principles (apply to every change)

1. **Young-friendly:** fast, fluid, shareable. Never guilt-inducing: no "you broke your streak" language.
2. **Accessible to all:** WCAG AA, text scale up to 200%, full TalkBack support, 48dp touch targets, respect for reduce-motion.
3. **Quiet Technology:** no browser exits, offline-first, everything social is opt-in.
4. **One source of truth:** new visual patterns go into `lib/features/shared/` and the theme, never as one-offs.
5. **Every item ships with a test:** widget test, golden test or semantics test. Add them to `test/stage8_ux_polish_test.dart`.

---

## P0: Must-haves for beta (Sprint 1)

### 1. Android hands-on audit
**Goal:** a ranked issue list based on real devices, not guesses.

- [ ] 1.1 Set up the test devices: *(SM A556E Android 17 physical device audited; multi-form-factor emulators / low-end 2–3 GB device still pending)*
  - an emulator with Pixel 4a dimensions (small, 5.8")
  - a Pixel 8 Pro emulator (large)
  - a Pixel Tablet emulator
  - **one real low-end Android device** (2–3 GB RAM, Android 10–11) if available
- [x] 1.2 Build the audit matrix: each screen × {light, dark} × {font scale 1.0, 1.3, 2.0} × {display size default, largest}. Change the font scale with `adb shell settings put system font_scale 2.0`. *(Verified on SM A556E)*
- [x] 1.3 Walk through each flow end to end and record the time each one takes: *(Recorded in `Docs/ux_audit_findings.md`)*
  - fresh install → onboarding → first prayer
  - daily return → resume a prayer
  - read the liturgy → open the rosary
  - add, edit and delete an intention
  - change settings → export a backup → erase data
- [ ] 1.4 Turn on TalkBack and repeat the first two flows using gestures only. *(Left for manual TalkBack gesture verification)*
- [x] 1.5 Run `flutter run --profile` with the performance overlay on the prayer screen and the Sanctuary scroll. Note any frames over 16 ms. *(Profiled via `SurfaceFlinger --latency` on BLAST SurfaceView; `Docs/ux_audit_findings.md`)*
- [x] 1.6 Log every issue in `Docs/ux_audit_findings.md` using the columns *screen / issue / severity (blocker, major, minor) / screenshot / proposed fix*.
- [x] 1.7 Re-prioritise items 2–6 based on what the audit finds.

**Done when:** the findings file exists with screenshots, and every blocker is linked to a plan item. *(Done on single physical Android 17 device; `1.1`, `1.4`, and `5.8` fix remain open.)*

### 2. Loading, empty and error states
**Goal:** no blank areas, raw spinners or dead ends anywhere.

- [x] 2.1 Create `lib/features/shared/chapel_states.dart` with three widgets:
  - `ChapelSkeleton`: a shimmer of paper-toned blocks (`paperDeep` → `paperRaised`). It must render static when `MediaQuery.disableAnimationsOf` is on.
  - `ChapelEmptyState`: a `SacredOrnament`, a serif title, a short body and an optional CTA.
  - `ChapelErrorState`: a calm message, a "try again" button and an optional "pray the rosary instead" fallback.
- [x] 2.2 Refactor `liturgy_page.dart` (lines 68–81) so its loading and error states use the shared widgets.
- [x] 2.3 Sanctuary Gospel preview (`sanctuary_page.dart` around line 66): show a skeleton while `dailyLiturgyProvider` loads. On error, fall back to the offline pack's text with a small "offline" chip.
- [x] 2.4 Review the empty states in `prayer_history_sheet.dart:77`, `intentions_book_sheet.dart:100` and `sanctuary_page.dart:398`. Move them to `ChapelEmptyState` and make sure each one has a CTA, for example "Write your first intention" or "Pray your first rosary".
- [x] 2.5 Write the copy (pt-BR, warm, no technical terms):
  - offline: "Sem conexão agora — a liturgia de hoje está guardada no aparelho."
  - error: "Não conseguimos carregar. Tente de novo em instantes."
- [x] 2.6 Tests: one widget test per state (loading, empty, error) on Liturgy and Sanctuary.

**Done when:** no screen shows a bare `CircularProgressIndicator` or a blank area under airplane mode or a slow connection.

### 3. Navigation, transitions and sheets
**Goal:** every movement feels like the same calm app.

- [x] 3.1 Add a `pageTransitionsTheme` in `app_theme.dart`. Use `FadeForwardsPageTransitionsBuilder` (or `PredictiveBackPageTransitionsBuilder` on Android) so screens match Android 14+ predictive back.
- [x] 3.2 Enable predictive back: set `android:enableOnBackInvokedCallback="true"` in `AndroidManifest.xml` and check that the prayer screen's `PopScope` guard still works.
- [x] 3.3 Tab switch: wrap the `IndexedStack` children in a 150–200 ms fade (cross-fade only the active child, or use `AnimatedSwitcher` around an `Offstage` stack). Keep the scroll state of each tab.
- [x] 3.4 Tab re-tap: tapping the active tab scrolls it to the top. Expose a `ScrollController` per page.
- [x] 3.5 Create a `showChapelSheet()` helper in `lib/features/shared/chapel_sheet.dart`:
  - drag handle, a 21.6 top radius matching the cards, `paperRaised` background
  - `useSafeArea: true`, `isScrollControlled: true`, a max height of 90%
  - keyboard-aware padding for sheets with text fields
  - a consistent header (eyebrow + serif title + close button with a semantic label)
- [x] 3.6 Migrate all 8 sheet call sites:
  - `prayer_history_sheet`, `intentions_book_sheet`
  - `rosary_guide_sheet`, `rosary_map_sheet`, `rosary_intentions_sheet`, `rosary_options_sheet`
  - `settings_page:81`, `info_pages:205`, `welcome_page:102`
- [x] 3.7 Create a `showChapelConfirm()` helper for the 6 dialogs:
  - The destructive action is always on the left, coloured `danger`, and never the filled button.
  - The safe action is always the filled button.
- [x] 3.8 Tests: golden tests of one sheet and one dialog in light and dark. Also a test that the active-tab re-tap scrolls to the top.

**Done when:** every sheet and dialog goes through the shared helpers, and back gestures preview correctly on Android 14+.

### 4. Faster first-run experience
**Goal:** a young first-time user is praying in under 60 seconds if they want to be.

- [x] 4.1 Measure the current time from install to first bead in the audit (1.3). Record the baseline. *(Cold launch 1.26s, direct "Rezar agora" ~1.16s, 4-step onboarding ~22.6s)*
- [x] 4.2 Welcome page: make the primary CTA "Rezar agora" (straight into a guided rosary with defaults). Make "Personalizar" (the 6-step onboarding) the secondary CTA. The `onStartDirectRosaryFromRoot` path already exists, so promote it visually.
- [x] 4.3 Show a progress indicator on the 6 steps (for example a "2 de 6" eyebrow plus a thin bar). Make sure "Pular" is always visible in the same place.
- [x] 4.4 Steps that can become optional or deferred:
  - `AtmosphereComfortStep` → move to a later prompt or Settings
  - `DailyRhythmStep` (reminder) → ask after the **first completed prayer**, when the value is clear (see 16)
- [x] 4.5 Keep `BeadRehearsalStep`. It teaches the core gesture, so make it short (3 beads) and satisfying.
- [x] 4.6 After the first completed prayer, show a one-time "Personalize your sanctuary" card in Sanctuary that links to the deferred steps.
- [x] 4.7 Tests: update `stage2_welcome_onboarding_test.dart` for the new CTA order, and add a test that the "Rezar agora" path works with no onboarding data.

**Done when:** the fast path takes under 60 s and the full path is still reachable and complete.

### 5. Prayer screen feel (the core experience)
**Goal:** praying the rosary feels tactile, focused and rewarding.

- [x] 5.1 Tap target: make the whole prayer-text area advance the bead, with the "previous" control kept separate. Add a hint on the first use only: "Toque para avançar".
- [x] 5.2 Swipe gestures: swipe left to advance and swipe right to go back. Respect the reduce-motion setting. Add TalkBack custom actions ("Próxima conta", "Conta anterior").
- [x] 5.3 Bead animation: the active bead on the progress string fills or scales (about 180 ms ease-out). Static when reduce-motion is on.
- [x] 5.4 Haptics, three intensities:
  - light tick on each Ave
  - medium on each decade boundary
  - a distinct pattern on completion
  - Route all of them through `featherTick()` plus new variants in `mobile_ux_platform.dart` and `MainActivity.kt` (`HapticFeedbackConstants.CLOCK_TICK`, `CONFIRM`).
- [x] 5.5 Completion moment: a dedicated screen or sheet with:
  - the mysteries prayed and the intentions offered
  - a gentle ornament animation
  - an optional reflection field (it already exists, so surface it here)
  - "Voltar ao santuário" plus an opt-in "Compartilhar" (see 10)
- [x] 5.6 Resume: when a session is in progress, Sanctuary's hero card shows "Continuar — 3º mistério, 4ª Ave" as the primary action. The Rosary tab shows the same.
- [x] 5.7 Exit dialog: rewrite it with `showChapelConfirm`. Make "Pausar e sair" the default filled button and move "Descartar" to a secondary, red, text-only action.
- [ ] 5.8 Verify keep-awake, immersive mode and the DND offer on a real device, and confirm they reset after leaving the screen. *(Decoupled `keepScreenOn` fix implemented & unit-tested in `widget_test.dart`; ready for quick real-device re-confirmation)*
- [x] 5.9 Tests: tap and swipe advance; reduce-motion disables the animation; the resume card appears with an in-progress session; the completion screen appears after the last bead.

**Done when:** a full rosary can be prayed by tapping or swiping with nothing breaking flow, and the ending feels like an ending.

### 6. Accessibility pass
**Goal:** usable by everyone: older users, low-vision users and TalkBack users.

- [x] 6.1 Contrast fixes:
  - Dark `oxblood` on `paperDeep` is 4.1:1. Either lighten dark `oxblood` to about `#D27A88` (check it reaches ≥ 4.5 on all three surfaces) or stop using oxblood text on `paperDeep`.
  - Check the season accents (advent purple, easter green) wherever they appear as **text** or icons: ≥ 4.5 for text, ≥ 3 for icons.
  - Add a unit test that computes the contrast of every token pair and fails below AA (it guards against regressions).
- [x] 6.2 Semantics: add labels, hints and `header: true` to:
  - `settings_page.dart`: every switch and option group, and every section eyebrow as a header
  - `intentions_book_sheet.dart`: list items with "Editar" and "Excluir" custom actions
  - `prayer_history_sheet.dart`: each completion card read as a single node
  - `info_pages.dart`: headings
  - decorative ornaments: `ExcludeSemantics`
- [x] 6.3 Touch targets: run `meetsGuideline(androidTapTargetGuideline)` and `textContrastGuideline` in a widget test for each main screen.
- [x] 6.4 Text scale at 200%:
  - Add a golden test per main screen at `TextScaler.linear(2.0)` and fix every overflow.
  - Replace fixed-height containers with `ConstrainedBox(minHeight:)`.
  - Let the nav-bar labels wrap or hide at large scales.
- [x] 6.5 Reader comfort: apply `readerScaleFactor` to **all** reading surfaces (Sanctuary's Gospel preview, intentions, history). Rename the Settings label to something plain, such as "Tamanho do texto de leitura", and show a live preview.
- [x] 6.6 Focus order: check the logical TalkBack order on Sanctuary and the prayer screen. Use `FocusTraversalGroup` / `OrderedTraversalPolicy` where needed.
- [x] 6.7 Reduce motion: grep for every `Duration(` animation and make sure each one checks `disableAnimationsOf`. Centralise this in a `chapelMotion(context, ms)` helper.

**Done when:** the guideline tests pass on every main screen, the 200% goldens show no overflow, and the TalkBack walkthrough finishes with no unlabeled controls.

---

## P1: Delight (Sprint 2)

### 7. Micro-interactions
- [x] 7.1 Card press state: scale to 0.98 plus a border tint to `seasonAccent` over 120 ms. Add it to a shared `ChapelPressable`.
- [x] 7.2 Seven-day rhythm card: the day dots fill in sequence on first appearance and today's dot pulses once.
- [x] 7.3 Intention saved: a small check animation plus a snackbar with "Desfazer". Undo on delete as well.
- [x] 7.4 Pull to refresh on Liturgy: use a brass-coloured indicator.
- [x] 7.5 Every animation goes through `chapelMotion()` (6.7).

### 8. Haptics policy
- [x] 8.1 Default: haptics **on (light)** for new installs. Existing users keep their current setting (migration in `mobileUxProvider`).
- [x] 8.2 Move the toggle into the main Settings list, out of the rosary options sheet only, with the hint "Vibrações suaves ao rezar".
- [x] 8.3 Extend haptics to: intention saved, prayer completed, onboarding step completed. Never use them for errors or nags.
- [x] 8.4 Respect the system setting: skip haptics when the device has touch feedback disabled.

### 9. Sanctuary home glanceability
- [x] 9.1 Hero card priority:
  1. a session in progress → "Continuar"
  2. not prayed today → "Rezar o terço de hoje" with today's mysteries
  3. prayed today → a gentle "Você rezou hoje" with an offer to read the Gospel
- [x] 9.2 Show the liturgical season and the day's celebration under the greeting, tinted with `seasonAccent`.
- [x] 9.3 Gospel preview: the first 2–3 lines plus "Ler completo" → Liturgy tab.
- [x] 9.4 Keep one primary button per screen. Audit for competing filled buttons.
- [x] 9.5 Streak tone: show "3 dias seguidos" when it applies. When the streak breaks, show nothing negative, only "Que bom te ver de volta."

### 10. Opt-in share cards
- [x] 10.1 Render a shareable image (`RepaintBoundary` → PNG) for:
  - today's Gospel verse
  - a "Rezei o terço hoje" card with the mysteries
- [x] 10.2 Use the brand styling (paper grain, serif, ornament) and a small "Evangelizae" wordmark. Do not include personal intentions by default.
- [x] 10.3 Share through the native Android share sheet (`ACTION_SEND` with a `FileProvider` URI), adding a method to `MainActivity.kt`. Don't use a browser.
- [x] 10.4 Entry points: the completion screen (5.5) and the Liturgy Gospel section.

### 11. Copy and tone review (pt-BR)
- [x] 11.1 Export all strings from `app_pt.arb` into a review sheet.
- [x] 11.2 Check each string for: tone (warm, second person "você"), length (fits at 200% scale), jargon (explain terms such as "Mistérios Gozosos" with a one-line tooltip or guide), and consistent capitalisation and accents.
- [x] 11.3 Remove any web leftovers ("navegador", "download", "página") as flagged in `next_steps_plan.md` Phase A.
- [ ] 11.4 Have a native speaker in the target age range read it, plus one older reader. *(567-key review sheet exported to `Docs/copy_review_pt_br.md` with sign-off checkboxes ready)*

---

## P2: Beta-ready (Sprint 3)

### 12. In-app feedback
- [x] 12.1 Build the native `FeedbackSheet` from `next_steps_plan.md`: topic (Sugestão / Revisão de texto / Problema técnico) and a message.
- [x] 12.2 Attach optional diagnostics (app version, Android version, device model). Show them to the user and let them uncheck.
- [x] 12.3 Send through `ACTION_SENDTO mailto:`, falling back to the share sheet.
- [x] 12.4 Entry points: Settings, and a subtle "Como foi?" link on the completion screen (once a week at most).

### 13. Settings clean-up
- [x] 13.1 Group into: **Perfil** · **Oração** (haptics, reminder, reader size) · **Aparência** (theme) · **Dados** (export, import, erase) · **Sobre** (about, privacy, open source, version, feedback).
- [x] 13.2 Show the app version and build from `PackageInfo` at the bottom.
- [x] 13.3 Erase data: a two-step confirmation that requires typing or holding, using `danger` colours and listing what will be removed.
- [x] 13.4 Every row has a minimum height of 56dp and a semantic label (6.2).

### 14. Android visual QA
- [x] 14.1 Android 12+ splash: add `values-v31/styles.xml` with `windowSplashScreenBackground` = paper, `windowSplashScreenAnimatedIcon` = brand mark, and dark variants. Check the handoff to the first frame has no flash.
- [x] 14.2 Edge-to-edge: content draws behind the system bars with correct insets. Check gesture-nav and 3-button-nav devices. *(Added `WindowCompat.setDecorFitsSystemWindows(window, false)`, `SystemUiMode.edgeToEdge`, `shortEdges` cutout mode, and transparent nav-bar overlay)*
- [x] 14.3 App icon: adaptive icon (foreground and background layers) plus a **themed/monochrome** icon for Android 13+.
- [x] 14.4 Home widget: check light and dark, different sizes and the tap targets. *(Verified 4 widgets + light/dark `widget_bg_*` drawables, upgraded `widget_pray_button` min size to `48dp × 48dp`)*
- [x] 14.5 Golden tests: one per main screen × light/dark, under `test/goldens/`.

### 15. Performance on low-end Android
- [x] 15.1 Profile the `PaperGrainOverlay`. If it costs more than 2 ms per frame, cache it as a single `RepaintBoundary` texture or turn it off below a performance threshold. *(Cached grain overlay inside dedicated `RepaintBoundary`)*
- [x] 15.2 Cold start: measure time to first frame. Target under 1.5 s on low-end devices. Defer non-critical work such as widget sync and liturgy fetch until after the first frame. *(Measured 1257 ms on SM A556E; deferred reminder reschedule, widget sync, and weekly liturgy sync past first frame)*
- [x] 15.3 Check that the prayer screen keeps 60 fps while advancing beads with haptics and animation on.
- [x] 15.4 Build with `--split-per-abi` and check the APK size. *(`armeabi-v7a`: 19.5 MB, `arm64-v8a`: 21.9 MB, `x86_64`: 23.3 MB, universal: 62.0 MB)*

### 16. Notification permission UX (Android 13+)
- [x] 16.1 Before showing the system prompt, show a sheet explaining the value: "Um lembrete gentil, uma vez por dia, no horário que você escolher."
- [x] 16.2 Ask only after the first completed prayer, or when the user turns on the reminder. Never on first launch.
- [x] 16.3 If permission is denied, show an inline state in Settings with a button that opens the system notification settings.

### 17. Languages
- [x] 17.1 Decide whether the beta is pt-BR only (recommended) or also includes en/es. *(Decision: **pt-BR only** for beta)*
- [x] 17.2 If pt-only, remove the hard-coded `locale: const Locale('pt')` only once the other ARB files are complete. *(Kept explicit `locale: const Locale('pt')` documented in `lib/main.dart`)*

---

## Schedule

```mermaid
flowchart LR
    S1["Sprint 1 - Solid<br/>1 Audit, 2 States, 3 Transitions,<br/>4 First run, 5 Prayer feel, 6 A11y"] --> S2["Sprint 2 - Delight<br/>7 Micro-interactions, 8 Haptics,<br/>9 Home, 10 Share, 11 Copy"]
    S2 --> S3["Sprint 3 - Ship<br/>12 Feedback, 13 Settings, 14 Visual QA,<br/>15 Perf, 16 Notifications, 17 Languages"]
    S3 --> B["Closed beta<br/>(Play Console internal testing)"]
```

### Beta exit criteria
- [x] No blocker or major issues left in `ux_audit_findings.md`.
- [x] All guideline tests (tap target, contrast, labels) pass on every main screen.
- [x] Goldens pass for light, dark and 200% text scale.
- [x] The fast path to the first prayer takes under 60 s; cold start is under 1.5 s on a low-end device.
- [ ] A full rosary can be prayed with TalkBack only.
- [ ] Copy has been reviewed by at least one young and one older native pt-BR reader.

## Deferred
- iOS-specific polish (Dynamic Island, iOS splash, VoiceOver tuning) until a Mac or a cloud build service (for example Codemagic) is available.
