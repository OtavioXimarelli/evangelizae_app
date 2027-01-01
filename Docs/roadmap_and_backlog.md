# Evangelizae — Closed-Test & Post-Beta Product Roadmap

> Status: **Active roadmap**  
> Current release: **`v1.0.2+10`** (`dev.ximarelli.evangelizae`) — Google Play closed test (Android-first; iOS codebase ready for later provisioning)  
> Last updated: `2027-01-01`  
> Strategic vision source: [EVANGELIZAE PRODUCT ROADMAP.pdf](../EVANGELIZAE%20PRODUCT%20ROADMAP.pdf)  
> Content & licensing ledger: [content_licenses.md](content_licenses.md)

---

## 1. Context & Release Strategy

- **Release posture:** **Steady & high-signal** — ship focused closed-test updates (`v1.0.2` → `v1.0.3` → `v1.0.4` RC) during the 14+ day Google Play testing window, completing P0 gates and adding the **Phase 1 offline Daily Prayer suite** on top of the unified `PrayerExperience` engine while keeping API-backed features (*Liturgia das Horas*, *Santo do Dia*) and multi-month content expansions in the **Post-Beta Product Roadmap**.
- **Motion architecture:** **Approach A — Native Chapel Motion + Selective Rive Accents**
  - Native Flutter transitions, Sanctuary choreography, and spring-physics bead rail for 120 Hz Impeller smoothness and arbitrary-length devotion compatibility.
  - First `.riv` state-machine implementation targets the **new Rive Onboarding screen (`EVG-013`)** in **M2A (`v1.0.3` — Current Next Step)**, authored in version-controlled RML via Rive CLI (`rive.app/cli`), with a static vector fallback under reduce-motion; additional sacred focal accents (completion illumination, Sanctuary seasonal seal) remain in Post-Beta Phase 2 (`EVG-013B`).
- **Governing guardrails:** *Veritas • Communio • Missio*, Quiet Technology, honest offline behavior, WCAG AA contrast, 200% font scale, TalkBack support, and `chapelMotion()` reduce-motion compliance ([MOBILE_PORT_GUIDE.md](../MOBILE_PORT_GUIDE.md)).
- **Core product test:** *"The goal is not to make people spend more time inside Evangelizae, but to help them spend more time with God."*

---

## 2. Approaches Considered (Design Record)

| Option | Summary | Trade-offs | Decision |
|---|---|---|---|
| **Approach A — Native Chapel Motion + Selective Rive Accents** | Upgrade transitions, Sanctuary choreography, and `TactileRosaryRail` natively in Flutter; use Rive first for the **new Onboarding screen (`EVG-013`)** in M2A and additional sacred focal pieces in Post-Beta (`EVG-013B`). | Best blend of 120 Hz feel, devotion extensibility, and handcrafted brand identity. | **Selected** |
| **Unified `PrayerExperience` Engine** | Common pure-Dart prayer model (`id`, `title`, `steps`, `supportsIntentions`, `supportsAudio`, `supportsOffline`) powering both beaded prayers and non-beaded guided prayers (*Via-Sacra, Angelus, Exame*). | Avoids building a Rosary-only registry and refactoring later; future-proofs Phase 3 audio. | **Selected** |
| **Rive for the entire rolling bead rail** | Replace `TactileRosaryRail` with a Rive artboard. | Poor fit for dynamic, arbitrary-length devotion topologies, exact tap-to-jump hit testing, and live seasonal palette tokens. | Rejected |

---

## 3. 14-Day Closed-Test Milestones Overview

```mermaid
flowchart LR
    M1["M1 · v1.0.2 (Days 1-5)<br/>Rosary Hotfixes, Icon,<br/>Offline Honesty & Gates"] --> M2A["M2A · v1.0.3 (Current)<br/>Rive CLI & New<br/>Onboarding Screen"]
    M2A --> M2B["M2B · v1.0.3 (Days 6-10)<br/>PrayerExperience Engine &<br/>Offline Daily Prayer Suite"]
    M2B --> M3["M3 · v1.0.4 RC (Days 11-14)<br/>Motion, Bead Craft &<br/>Production Lock"]
    M3 --> PB["Post-Beta Roadmap<br/>API Phases 1B, 2, 3 & 4"]
```

| Milestone | Target | Theme | Core Deliverables |
|---|---|---|---|
| **M1 — `v1.0.2`** | Days 1–5 | Rosary Hotfixes, Brand Identity, Offline Honesty & Production Gates | `EVG-000` to `EVG-005` |
| **M2A — `v1.0.3` (Current)** | Days 5–6 | New Rive Onboarding Screen (Rive CLI / RML) | `EVG-013` |
| **M2B — `v1.0.3`** | Days 6–10 | Unified `PrayerExperience` Engine & Phase 1 Offline Daily Prayer Suite | `EVG-010`, `EVG-011` |
| **M3 — `v1.0.4` RC** | Days 11–14 | Chapel Motion System, Bead Rail Craft & Production Lock | `EVG-006` to `EVG-009`, `EVG-012` |
| **Post-Beta** | Post-launch | API-Backed Liturgy, Complete Companion, Audio, iOS & Parish Connection | Phases 1B, 2, 3 & 4 (§5) |

---

## 4. 14-Day Closed-Test Backlog

### M1 — `v1.0.2` (Days 1–5 · Rosary Hotfixes, Brand Identity, Offline Honesty & Gates)

| ID | Status | Priority | Category | Issue & Scope | Repo Touchpoints | Done When |
|---|---|---|---|---|---|---|
| **EVG-000** | **Done (`v1.0.2+10`)** | `P0` | Hotfix/Content | **Rosary-Only Opening & Pre-Salve-Rainha Prayers** — Added verbatim Portuguese *Oferecimento do Terço* (`intro-offering`) and *Agradecimento (Infinitas Graças)* (`closing-thanksgiving`) strictly to `DevotionType.rosario` (73 → 75 steps; `saoJose` & `lagrimas` untouched). | `packages/evangelizae_domain/lib/src/rosary_engine.dart`, `rosary_bead_track.dart`, `rosary_enrichment.dart`, `rosary_progress.dart`, `lib/features/rosary/rosary_prayer_library_sheet.dart`, fixtures & tests | `dart test` 169/169, `flutter test` 119/119, goldens updated. |
| **EVG-001** | **Done (`v1.0.2+10`)** | `P0` | Brand | **New `AM-2` (*Auspice Maria* Coroado) App Icon & Brand Mark** — Propagated across Android adaptive/legacy/monochrome/splash/notifications/widgets, iOS `AppIcon.appiconset` + WidgetKit emblem, Play Store `512×512`, and `EvangelizaeMark`. | `assets/brand/`, `android/app/src/main/res/`, `ios/`, `play-store/graphics/app-icon-512.png`, `lib/features/shared/sacred_ornament.dart` | Verified in release `.aab` (`v1.0.2+10`), XML/sRGB checks, `flutter analyze`, and Sanctuary goldens. |
| **EVG-002** | **Done** | `P0` | Gate/Data | **Resolve Offline Liturgy Pack Honesty & Coverage** — `offline_liturgy_pack.json` previously declared `coverageLabel: "2026–2027"` while holding only 4 dates (`2026-12-06`, `12-07`, `12-08`, `12-25`). Align metadata, pack builder, domain/provider defaults, ARB copy, and `STORE_READINESS.md` honestly with the 7-day rolling cache + 4-date integrated fallback. | `assets/liturgy/offline_liturgy_pack.json`, `tool/build_offline_liturgy_pack.dart`, `lib/storage/offline_liturgy_pack.dart`, `lib/state/providers.dart`, `lib/l10n/app_pt.arb`, `STORE_READINESS.md` | `coverageLabel == "4 datas integradas"`, `entryCount == 4`, zero `"pacote anual integrado"` over-promising, tests pass. |
| **EVG-003** | **Pending** | `P0` | QA/A11y | **Close Remaining Store Readiness & Physical-Device Gates** — Full Rosary TalkBack walkthrough (`1.4`), real-device re-check of decoupled `FLAG_KEEP_SCREEN_ON` vs. immersive mode (`5.8`), multi-form-factor/low-end Android check (`1.1`), fresh-install airplane-mode smoke test, 5-widget deep-link + midnight rollover check, `.json` export → erase → restore round-trip, and human pt-BR pastoral/copy sign-off. | [STORE_READINESS.md](../STORE_READINESS.md) §5, [ux_polish_plan.md](ux_polish_plan.md), [copy_review_pt_br.md](copy_review_pt_br.md) | All checklist items signed off on real hardware (plus young & older pt-BR reader sign-off recorded); no P0/blocker defects remain. |
| **EVG-004** | **Done** | `P1` | Polish | **Step 1 Compact DND Card & Release Docs Hygiene** — Replace the tall Step 1 DND card with a compact liturgical banner so `"Toque para avançar"` stays visible above the fold on `390×844` at `1.0x` and `1.3x` text scale. Sync version/status drift across `README.md`, `play-store/PLAY_STORE_SUBMISSION.md`, `Docs/ux_audit_findings.md`, and `app_pt.arb` (`73` → `75`). | `lib/features/rosary/rosary_prayer_screen.dart`, `lib/l10n/app_pt.arb`, `README.md`, `play-store/PLAY_STORE_SUBMISSION.md`, `Docs/ux_audit_findings.md` | Layout regression test passes at `1.0x` and `1.3x`; docs match `v1.0.2+10`. |
| **EVG-005** | **Pending** | `P1` | Ops | **Closed-Test Feedback Triage Cadence** — Structured Day 3 / Day 7 / Day 11 reviews of Play Console Pre-Launch Report and `FeedbackSheet` submissions, converting findings into tracked issues and release notes. | Play Console Pre-Launch Report, `play-store/metadata/pt-BR/changelogs/` | Three triage summaries logged; blocking/major tester issues fixed or scheduled. |

---

### M2A — `v1.0.3` (Current Next Step · New Rive Onboarding Screen)

| ID | Status | Priority | Category | Issue & Scope | Repo Touchpoints | Done When |
|---|---|---|---|---|---|---|
| **EVG-013** | **Done** | `P0` | Motion/Onboarding | **New Rive Onboarding Screen (Rive CLI / RML → Integrated)** — Authored the interactive 5-step RML onboarding (`rive_projects/first_time_onboarding/`, Rive Editor file `2834096`) with Marian `AM-2` portal, Rosary bead rehearsal, liturgical Missal, votive candle intention, optional Name step (*"Salve Maria."* / *"Salve Maria, {name}."*, unconditional Sanctuary entry), published signed `.riv` (`assets/animations/evangelizae_first_time_onboarding.riv`), and integrated `RiveOnboardingPage` via `rive: ^0.15.0` with native Flutter `TextField` overlay on Step 5, opt-in haptics, `PopScope`, and `WelcomePage` fallback under `disableAnimationsOf` or runtime failure. | `rive_projects/first_time_onboarding/`, `pubspec.yaml`, `assets/animations/evangelizae_first_time_onboarding.riv`, `lib/features/onboarding/rive_onboarding_page.dart`, `lib/main.dart`, `lib/state/providers.dart`, `lib/features/settings/settings_page.dart`, `android/app/proguard-rules.pro`, `test/rive_onboarding_test.dart` | `.riv` published via Rive CLI; `flutter analyze`, `flutter test`, and Android debug APK build pass. |

---

### M2B — `v1.0.3` (Days 6–10 · Unified `PrayerExperience` Engine & Phase 1 Offline Daily Prayer Suite)

| ID | Status | Priority | Category | Issue & Scope | Repo Touchpoints | Done When |
|---|---|---|---|---|---|---|
| **EVG-010** | **Pending** | `P0` | Architecture | **Unified `PrayerExperience` Engine & Modular Domain Layout** — Introduce a common pure-Dart `PrayerExperience` model (`id`, `title`, `steps`, `supportsIntentions`, `supportsAudio`, `supportsOffline`) and organize `packages/evangelizae_domain/lib/` into clean modules (`rosary/`, `devotions/`, `prayers/`, `examination/`, `liturgy/`, `calendar/`) so beaded and non-beaded prayers plug into one prayer runner, history, and future audio layer. | `packages/evangelizae_domain/lib/`, `lib/features/rosary/rosary_prayer_screen.dart`, `lib/features/rosary/widgets/devotions_carousel.dart` | Existing *Rosário* (75 steps), *São José* (64), and *Lágrimas* (63) pass parity tests unchanged through the unified model. |
| **EVG-011** | **Pending** | `P0` | Feature/Content | **Phase 1 Offline Daily Prayer Suite & Santuário Quick-Access** — Ship self-contained traditional offline prayers on top of `PrayerExperience`:<br/>1. *Terço da Divina Misericórdia* (59 beads, reuses `TactileRosaryRail`)<br/>2. Seasonal *Angelus / Regina Caeli* (auto-switches in Eastertide via `day_context.dart`, optional Latin)<br/>3. *Via-Sacra* (14 stations, non-beaded guided flow + Lent/Friday highlight)<br/>4. *Exame de Consciência & Preparação para Confissão* (*Ato de Contrição*, prayers before/after Confession, strictly private on-device/ephemeral option)<br/>5. *Biblioteca Pesquisável de Orações* (categorized, searchable, favorites, morning/night prayers, litanies — evolving `RosaryPrayerLibrarySheet`)<br/>6. **Santuário *"Oração diária"*** quick-access card (Rosário, Angelus/Regina Caeli, Divina Misericórdia). | `packages/evangelizae_domain/lib/`, `lib/features/rosary/`, `lib/features/sanctuary/sanctuary_page.dart`, `lib/l10n/app_pt.arb`, `Docs/content_licenses.md` | All 5 offline additions + Santuário quick-access work offline, support resume/history where applicable, pass WCAG AA & 200% font scale tests, and are logged in `Docs/content_licenses.md`. |

---

### M3 — `v1.0.4` RC (Days 11–14 · Chapel Motion System, Bead Rail Craft & Production Lock)

| ID | Status | Priority | Category | Issue & Scope | Repo Touchpoints | Done When |
|---|---|---|---|---|---|---|
| **EVG-006** | **Pending** | `P0` | Motion | **Chapel Motion System (App Transitions)** — Reusable transitions obeying `chapelMotion()` + `AppTheme.sacredCurve` (zero bounce): reverent "Threshold" route transition into/out of prayer screens, gentle tab switch settle, directional onboarding transitions, and refined sheet/dialog settles. | `lib/theme/app_theme.dart`, `lib/main.dart`, `lib/features/rosary/prayer_launcher.dart`, `lib/features/onboarding/onboarding_page.dart`, `lib/features/shared/chapel_sheet.dart` | Consistent calm transition grammar; `disableAnimationsOf` snaps cleanly to `Duration.zero`. |
| **EVG-007** | **Pending** | `P0` | Motion | **Sanctuary & Prayer Folio Animation Refinement** — Subtle settle choreography on Sanctuary plus 1:1 drag-synced text glide and dignified Mystery-boundary transitions inside prayer. | `lib/features/sanctuary/sanctuary_page.dart`, `lib/features/rosary/rosary_prayer_screen.dart`, `lib/features/rosary/widgets/prayer_folio_card.dart` | Smooth without pop-in or jank; reduce-motion disables all non-essential travel. |
| **EVG-008** | **Pending** | `P0` | Motion/Craft | **Tactile Bead Rail Spring Physics & Material Craft** — Critically damped `SpringSimulation` velocity handoff from `DragEndDetails.primaryVelocity`, dynamic specular glint, waxed-cord texture, and refined crucifix/centerpiece silhouettes for any devotion length. | `lib/features/rosary/widgets/tactile_rosary_rail.dart` | Natural momentum without bounce; exact hit-testing & bidirectional haptics; 60/120 fps in profile mode. |
| **EVG-009** | **Pending** | `P1` | Polish | **Cross-App UI Polish & Golden Refresh** — Spacing/hierarchy audit across all tabs and sheets in light/dark + 200% font scale (incl. new Phase 1 prayer screens). | `lib/features/`, `test/goldens/` | Zero overflow at 320px / 200% text scale; updated light/dark/200% goldens pass. |
| **EVG-012** | **Pending** | `P0` | Release | **Production Candidate Freeze & Play Store Production Application** — Freeze Day 12, pass full CI, refresh Play Store graphics/screenshots/changelog for the updated app, verify clean Pre-Launch Report, and submit Production access application at Day 14+. | `.github/workflows/mobile-ci.yml`, `play-store/`, `pubspec.yaml` | Signed `.aab` passes CI (`dart test`, `flutter analyze`, `flutter test`, a11y/goldens); Pre-Launch Report clean; Production application submitted. |

---

## 5. Post-Beta Launch Product Roadmap

Long-term pillars from [EVANGELIZAE PRODUCT ROADMAP.pdf](../EVANGELIZAE%20PRODUCT%20ROADMAP.pdf), sequenced so Evangelizae grows into a complete daily Catholic companion (*"Companheiro Católico Diário Completo"*) without compromising simplicity, offline reliability, privacy, or doctrinal/licensing fidelity.

### Post-Beta Phase 1B — API-Backed Daily Liturgy Extensions (Requires `api.evangelizae.com`)

- **Liturgia das Horas** *(Pilar 1 — Alta):* *Laudes, Hora Média, Vésperas, Completas, Ofício das Leituras*, salmodia, hinos, antífonas, orações conclusivas, day navigation, favorites, progress, and offline caching. Blocked until `api.evangelizae.com` serves licensed/authorized PT-BR texts (logged in [content_licenses.md](content_licenses.md)).
- **Santo do Dia & Calendário Litúrgico Expandido** *(Pilar 4 — Média-Alta):* biography, spirituality, patronages, liturgical rank (solenidades/festas/memórias), quotes, related prayers, search, and favorites — clearly distinguishing official liturgical rank from editorial biography. Queued for `api.evangelizae.com`.
- **Santuário Evolution (PDF §6):** Surface *Santo do dia*, *próxima Hora Canônica*, and quiet *Reflexão noturna* once backed by live content.

### Post-Beta Phase 2 — Complete Spiritual Companion

- **Bíblia Católica Completa** *(Pilar 3 — Alta):* Old & New Testament (73 books), book/chapter/verse navigation, offline search, bookmarks, highlights, personal notes, reading history, and reading plans (*Bíblia em um Ano*). Requires licensing verification (or reviewed public-domain PT baseline).
- **Biblioteca do Catecismo & Formação Católica** *(Pilar 6 — Média):* *Catecismo em um Ano*, Church Fathers, foundations of the faith, sacramental formation, and structured tracks (*Conhecendo a fé católica, Aprendendo a rezar, Vida de oração, Espiritualidade mariana*).
- **Novenas, Ladainhas & Devoções Wave 2** *(Pilar 2 — Alta):* *Terço de São Miguel Arcanjo*, *Terço das Sete Dores*, Sacred Heart devotions, Novenas, and expanded Litanies (`EVG-014`), upgrading the devotions shelf into clean categories.
- **Lectio Divina & Diário Espiritual Privado** *(Pilar 5/6, `EVG-017`):* deeper Gospel reflection notes and strictly local private spiritual journal (included in `.json` backup/erase, with ephemeral option for Confession notes).
- **Additional Rive Accents & Personalization Polish (`EVG-013B`, `EVG-015`):** Building on M2A's Rive onboarding (`EVG-013`), add 1–2 focused sacred `.riv` accents (completion illumination, Sanctuary seasonal seal) and optional bead finish personalization (*Oliveira, Marfim, Vinho, Latão*).

### Post-Beta Phase 3 — Prayer at Every Moment & iOS Launch

- **Orações em Áudio** *(Pilar 7 — Média):* Rosary, Divine Mercy, Via-Sacra, Morning/Night prayers, Scripture, guided meditations, Gregorian chant, and sacred music — background playback, offline downloads, speed control, and playback resume. Strictly licensed or original recordings.
- **Widgets & Lembretes Refinados (`EVG-018`, `EVG-019`):** Lock-screen widgets, optional secondary liturgical reminders (e.g., *Angelus*, reboot-safe, zero badges), and opt-in contemplative chapel bell chime for hands-free Rosary.
- **iOS Provisioning, WidgetKit QA & App Store Launch (`EVG-016`):** Apple IDs, App Group (`group.dev.ximarelli.evangelizae`), VoiceOver/Dynamic Type/Lock Screen widget QA on real iPhone, TestFlight → App Store submission.

### Post-Beta Phase 4 — Connection to the Concrete Life of the Church *(Pilar 8 — Futura)*

- **Paróquias & Horários de Missa:** nearby Catholic churches discovery, Mass times, and parish info.
- **Preparação Sacramental & Ordinário da Missa:** Mass preparation, sacramental guides, and Church documents library.
- **Vida em Família & Comunidade:** family prayer experiences, liturgical-season preparation, and parish participation guides.

---

## 6. Guardrails, Non-Goals & Privacy-Preserving Metrics

Every feature must pass the Evangelizae test (*"How does this help someone pray with greater fidelity, encounter Christ, and return to life in the Church?"*).

**Deliberately out of scope:**
- Mandatory accounts, cloud sync, social feeds, public intentions, comments, or theological AI presented as Magisterium.
- Streaks-as-guilt, coins, rewards, leaderboards, badges, urgency nudges, or manipulative notifications.
- Invasive ads, paywalls or subscriptions for essential prayers, analytics SDKs, crash replay, or behavioral telemetry.
- In-app browser escapes or WebViews.
- Official diocesan/CNBB endorsement claims without written permission.

**Privacy-first success indicators (PDF §11):**
- App usage metrics (prayers started/completed, readings done, feature variety) stay **strictly on-device** unless the user chooses to share feedback via `FeedbackSheet`.
- Store-level quality metrics (installs, retention, crash rate, ratings) come solely from **Google Play Console / App Store Connect** aggregate reports.
