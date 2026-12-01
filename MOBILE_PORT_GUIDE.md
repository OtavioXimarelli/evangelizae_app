# Evangelizae Mobile Port — Product & Design Guide

> Status: **planning document**. Native mobile apps sit outside the current public-beta
> boundary (see `AGENTS.md`). This guide records the owner's decision to open that
> scope, the recommended technology path, and the non-negotiable product, content,
> design, privacy, and accessibility rules the mobile app must follow.
>
> It does not authorize weakening any existing guardrail. Everything here inherits
> from `AGENTS.md`, `README.md`, and `contracts/evangelizae-v1.openapi.yaml`.

---

## 1. Platform decision (decided)

**Flutter (Dart)** — owner decision, 2026-11-30, overriding the earlier React Native
recommendation in favor of Flutter's advantages: pixel-consistent rendering across
devices (Impeller), a single compiled codebase with no JS bridge, first-class
offline behavior, mature tooling and hot reload, an accessibility layer built
into the framework, and a long-term path to desktop targets from one codebase.

Accepted consequences and their mitigations:

1. **The domain logic is rewritten in Dart.** `rosaryEngine`, `rosaryProgress`,
   `dayContext`, `date`, `liturgyFormat`, and the API client are re-implemented
   from the TypeScript sources. *Mitigation:* port the existing Vitest fixtures
   and expected outputs into a Dart **parity harness**; the 73-step sequence,
   mystery selection, and completion semantics must be proven equivalent before
   any UI work merges. This is the single highest-risk item of the port.
2. **State and persistence are new.** Use Riverpod (or another declared standard)
   and a versioned local store (Hive/Isar or a `shared_preferences` wrapper) with
   explicit migrations. Persisted keys remain a **public data contract**: either
   keep web-compatible keys/migration semantics or document the divergence
   explicitly — never drift silently.
3. **Strings are ported, not retranslated.** `src/messages/pt.json` stays the
   canonical copy source; move its strings verbatim into Flutter ARB files.
   Divergent paraphrases are treated as copy bugs.
4. **The API contract does not change.** The app consumes the same
   `evangelizae-v1` OpenAPI contract. No backend or scraper coordination needed.
5. **No visible Material defaults.** Theme via `ThemeExtension` carrying the
   chapel tokens (§6.1); every Material 3 component is re-skinned to the
   "modern chapel" language. If a widget looks like a default Flutter app,
   it is a bug.

Architecture target:

- A pure-Dart `domain` package (no Flutter imports) inside the mobile repo owns
  rosary sequence construction, day/mystery calculation (`America/Sao_Paulo`),
  liturgy formatting, the API client, and the persisted-state schema — unit-tested
  in isolation so it can later serve a desktop target unchanged.
- The mobile repo is a separate deployable unit with its own CI, tests, and store
  submission pipeline — mirroring the web/backend/scraper independence model.
- The owner-only `/pt/admin/reflexoes` route **stays web-only**. No admin surface
  ships inside the app binary.

PWA-first sequencing: the installable PWA already delivers offline Rosary on phones.
The native app earns its place through (a) store presence and trust, (b) OS-level
quiet integration (focus/DND during prayer), (c) stronger offline storage guarantees,
(d) local reminders done respectfully (§7). Do not ship a thin webview wrapper.

---

## 2. Core ideas — the north star

Evangelizae is a **free, open-source Catholic companion for everyday prayer**.
The app is a means, not the destination: it must lead people back to concrete
Christian life — family, parish, charity, the sacraments, and the Church.

The three identity words govern every feature decision:

- **Veritas** — fidelity to Scripture, Tradition, and the Magisterium; clear
  sources; no invented devotional content.
- **Communio** — prayer leads toward fraternity and ecclesial life, never
  isolation or spiritual comparison.
- **Missio** — the digital experience sends the person back into ordinary life
  and Christian witness.

The test before any feature ships:

> *How does this help someone pray with greater fidelity, encounter Christ,
> and return to life in the Church?*

If the answer is unclear, the feature does not belong in the app.

**Quiet technology.** The product becomes quiet once prayer begins. No streaks,
coins, rewards, leaderboards, badges, infinite feeds, engagement traps, urgency
mechanics, or vanity metrics. The weekly history is a gentle rhythm of seven
discreet marks — nothing more.

---

## 3. Core scope the mobile app must have

Port parity with the web beta — nothing missing, nothing added:

1. **Public introduction & mission** — Portuguese presentation of what the app
   is, who it serves, and what it deliberately refuses to be.
2. **Optional local onboarding** — name (optional), prayer window, appearance;
   three steps, no account, no network calls.
3. **Personal daily sanctuary (home)** — greeting by time of day, today's
   mystery, invitation to pray, resume of an interrupted step, the seven-day
   rhythm strip. Prepared users land here directly.
4. **The complete guided Rosary** — all four mysteries, the full 73-step
   sequence with its exact semantics, day-specific mystery selection, session
   persistence and resume, illuminated completion, offline access, in-progress
   map/guide without losing state.
5. **Daily liturgy** — from the Java/Spring API, with source, date, and update
   state declared honestly; validated responses; cache marked as cache;
   failures shown as failures. Never simulate or fabricate today's readings.
6. **Weekly history** — local, quiet, seven-day view.
7. **Preferences** — reading comfort, theme (light/dark/system), prayer window.
8. **Data ownership** — working JSON export and complete deletion of all local
   Evangelizae data from inside the app.
9. **Privacy, feedback, institutional pages** — pt-BR, consistent with web copy
   (`src/messages/pt.json` is the source of truth; reuse, don't retranslate).

Explicitly **not** in scope: authentication, cloud sync, public intentions or
community feeds, theological AI, parishes, spiritual plans, comments, social
metrics, advertising, paywalls, premium tiers.

---

## 4. Protect the Rosary (hard rules)

The guided Rosary is the spiritual and technical heart of the product.

- Preserve the complete sequence and its **73-step semantics**. Never remove
  prayers or steps to simplify implementation.
- Preserve day-specific mystery calculation, session resume, completion
  behavior, history, and offline access.
- Persisted state and storage keys are a **public data contract**. Any schema
  or key change requires an explicit migration and tests — on both platforms.
- The prayer screen must have **no accidental navigation**: no swipe-away
  gestures that discard progress, no interactive elements that interrupt the
  decade, back-button presses ask before discarding an in-progress session.
- Visual refactors must never reset progress, cover controls, or inject
  motion into the prayer itself.
- Add or update tests whenever sequence construction, navigation, completion,
  persistence, or mystery selection changes. The Dart domain suite must pass the
  parity fixtures ported from the TypeScript tests before any UI work is merged.

---

## 5. Catholic content integrity

- Primary sources only: Scripture with documented translation/license, the
  Catechism, official Holy See documents, canon law when relevant, episcopal
  conference publications, clearly attributed saints or Doctors of the Church.
- Liturgical texts follow the decided sourcing policy (CNBB / Edições CNBB —
  Igreja em Oração, with Vatican News as best-effort validation). See
  `LITURGY_CONTENT_SOURCES.md`. Do not re-litigate; do not copy the CNBB trade
  edition, logo, or brand; never claim institutional endorsement.
- Distinguish doctrine, discipline, devotion, pastoral advice, and private
  revelation. Prefer precise attribution over inspirational copy.
- If a reliable source is unavailable, **state the limitation**. Never fill
  the gap with generated text.
- Any change to prayers, mysteries, fruits, biblical references, or theological
  copy requires authoritative sourcing **and human pastoral/editorial review**
  before release.
- The liturgical day follows `America/Sao_Paulo` semantics unless user time
  zones are explicitly introduced as product scope.

---

## 6. Design language — "modern chapel"

Quiet editorial sacredness: deep chapel green, warm ivory, oxblood, restrained
antique gold (brass), serif display type, generous space, subtle ornament.
No dashboard styling, no glossy religious clip art, no visual noise, no
excessive cards, no gratuitous gradients, no decorative motion during prayer.

### 6.1 Color tokens (must match web exactly)

| Token | Light | Dark | Use |
|---|---|---|---|
| `paper` | `#f3ecdf` | `#171916` | App background |
| `paper-raised` | `#fffaf0` | `#22241f` | Raised panels/cards |
| `paper-deep` | `#e8ddca` | `#2b2b24` | Recessed areas |
| `ink` | `#211c18` | `#f6efe2` | Primary text |
| `muted-ink` | `#655d55` | `#b9afa2` | Secondary text |
| `oxblood` | `#812638` | `#c96f7d` | Primary action, accents |
| `oxblood-deep` | `#5f1726` | `#e3939e` | Button depth/hover |
| `brass` | `#765521` | `#d0a85f` | Antique gold accents |
| `brass-pale` | `#e7d4a7` | `#68552f` | Pale gold ornament |
| `chapel` | `#1d2927` | `#101513` | Deep chapel green surfaces |
| `chapel-soft` | `#293835` | `#1d2623` | Soft green panels |
| `rule` | `#d8cbb8` | `#454239` | Hairlines, dividers |
| `success` | `#3f5a49` | `#89a592` | Confirmation states |
| `danger` | `#8d3037` | `#df858a` | Destructive actions |
| `season-accent` | `brass` (default) | — | Liturgical season tint (see 6.4) |

Dark theme is a first-class citizen, not an inversion: oxblood and brass are
**lightened** in dark mode for contrast; the dark primary button keeps the
light oxblood (`#812638`) on purpose.

### 6.2 Typography

- **Display/serif:** Source Serif 4 (`--font-serif`) — titles, prayer text,
  editorial voice. **UI/sans:** Source Sans 3 (`--font-sans`) — body, controls,
  labels. Both are SIL OFL; bundle via `google_fonts` or as `.ttf` assets —
  never allow a fallback to Roboto or a platform default.
- Display sizes (web reference, scale for device): display ≈ `clamp(3.7rem, 7.2vw, 7rem)`,
  weight ~590, `letter-spacing -0.056em`, `line-height 0.91`, balanced wrapping;
  page ≈ `clamp(3.1rem, 6vw, 5.8rem)`; section ≈ `clamp(2.35rem, 4.2vw, 4.25rem)`;
  lede ≈ `1.06–1.25rem`.
- **Eyebrow** labels: ~`0.7rem`, weight 800, `letter-spacing 0.19em`,
  preceded by a short rule (1.25rem × 1px at 62% opacity).
- Body line-height 1.6. Prayer text gets extra measure and leading — it is
  read aloud, slowly.
- Reading measure: max ~`800px` equivalent; prayer/reading screens are
  single-column, never multi-column.

### 6.3 Space, depth, and form

- Spacing scale: `0.5 / 1 / 1.5 / 2 / 3 / 4rem` (`xs…2xl`). Generous whitespace
  is part of the identity — when in doubt, add space, not elements.
- Radii: `0.25 / 0.35 / 1 / 1.35rem` (`sm…xl`); **buttons are full pills**
  (`999px`), min height `3.35rem`.
- Buttons have tactile depth: a hard offset shadow
  (`0 5px 0` of `oxblood-deep`) that collapses on press (translate `5px` on
  active) — a physical, reverent press, not a glow.
- Soft ambient shadows only: `0 24px 70px` at 11% (light) / 28% (dark);
  soft variant `0 12px 32px`. Never heavy drop shadows, never neon glow.
- **Paper grain:** subtle fractal-noise texture over the whole surface
  (light ~3.5% multiply, dark ~5% soft-light). Reproduce natively with a tiled
  noise image at low opacity; it is what makes digital feel like paper.
- Hairline rules (`--rule`) separate sections; ornament (✣, ring motifs,
  SacredOrnament) is used sparingly and never animates during prayer.

### 6.4 Liturgical seasons

Season accent overrides the brass default via season state:
Advent `#5c4a72` / dark `#a99bc4`; Christmas `#7a5c12` / dark `#d9b96a`;
Easter `#3f6b52` / dark `#89a592`. Applied to accents and ornament only —
never to primary actions.

### 6.5 Motion

- One easing only: `--ease-sacred` = `cubic-bezier(0.22, 1, 0.36, 1)` — calm,
  decisive, no bounce, no overshoot.
- Transitions 120–200ms. Motion communicates state changes; it never decorates.
- **No motion on the prayer screen while praying.** Step transitions may be a
  gentle crossfade at most. Completion illumination is the single allowed
  celebratory moment, and it is brief.
- Respect OS reduced-motion settings: reduce to opacity changes or none.
- Haptics: at most a feather-light tick on step completion — never on every
  bead, never as feedback noise. Off by default with the system setting.

### 6.6 Icon and identity

- Preserve the final doorway-and-decade Rosary icon
  (`public/evangelizae-icon-v5.svg`) and its generated variants as the app
  identity. Generate store icons and adaptive/splash assets from it; no new
  identity iteration without an explicit owner request.

---

## 7. Mobile-specific UX rules

1. **One-handed reach:** primary actions (advance bead, next step, resume) live
   in the bottom third of the screen; destructive and secondary actions do not.
2. **Sanctuary is home:** deep links and the launcher icon land the prepared
   user in the sanctuary, not in marketing or a tab bar.
3. **Tab/navigation model:** minimal — Sanctuary, Rosary, Liturgy, Settings.
   No hamburger menus hiding prayer.
4. **The prayer screen is sacred territory:** status-bar and system chrome
   minimized, no floating banners, no snackbar/toast over the prayer text,
   back gesture asks before discarding a session.
5. **Quiet integration:** entering prayer may offer to enable DND/focus mode
   (opt-in, per session, never forced). The app never fights for attention.
6. **Reminders:** at most a single daily local reminder, opt-in, plain text,
   no badges-as-pressure, no re-engagement copy ("we miss you" is banned).
   No push infrastructure in v1.
7. **Offline honesty:** the previously loaded Rosary works offline; liturgy
   offline shows the cached date clearly marked as cache with its source and
   `fetchedAt`. Never present stale content as today.
8. **System back button** (Android) must never silently destroy an in-progress
   Rosary session — confirm, then persist-and-exit or discard explicitly.

---

## 8. Accessibility (part of the mission)

- Semantic structure and useful labels on every control; screen-reader basics
  verified on TalkBack and VoiceOver.
- Visible focus; sufficient contrast in light, dark, and system themes.
- Dynamic type support (respect OS font scaling; prayer text scales first).
- Reduced-motion respect at the OS level.
- Coherent at 320px-equivalent widths, one-handed and tablet layouts.
- Automated accessibility checks in CI; no serious violations.
- Every icon-only control keeps its accessible name (web pattern: label
  collapses, name remains).

---

## 9. Privacy and safety (local-first, account-free)

- Name, intentions, preferences, Rosary sessions, and history stay **on the
  device** unless the user explicitly exports them.
- No devotional content or prayer behavior in analytics, logs, Sentry, or
  third parties. Sentry (if used) stays optional and privacy-filtered: no
  replay, PII, prayer text, intentions, profile data, or storage payloads.
- Preserve working JSON export and **complete deletion** of all app data,
  reachable in Settings, tested in CI.
- No remote write, account dependency, identifier, or tracking SDK enters the
  binary without explicit scope change and privacy-copy updates. Crash
  reporting must be scrutinized against this rule before store submission.
- New OS permissions require explicit justification: v1 should need **none**
  beyond notifications (opt-in reminders). No contacts, location, photos,
  microphone, clipboard, or analytics SDKs.
- Never present Evangelizae as a replacement for Mass, Confession, pastoral
  care, medical care, or urgent human support; keep the pastoral disclaimers
  and crisis-adjacent copy consistent with web.

---

## 10. Language and voice

- Exposed language is **Brazilian Portuguese (`pt-BR`)**, natural, concise,
  reverent, welcoming, grammatically correct.
- Reuse `src/messages/pt.json` as the canonical copy source; port its strings
  verbatim into Flutter ARB files. Do not retranslate or paraphrase — a
  divergent paraphrase is treated as a copy bug.
- Avoid guilt, fear, triumphalism, sentimentality, corporate growth language,
  and exaggerated promises. Ecclesial terms are used consistently and precisely.

---

## 11. Non-negotiables (quick reference)

Never add: advertising, paywalls, premium tiers, leaderboards, competitive
streaks, coins, rewards, infinite feeds, engagement traps, invasive
notifications, generated prayers or theology, spiritual comparison, tracking.

Never remove: the 73-step Rosary semantics, session persistence, honest
liturgy source states, export, total deletion, offline Rosary, dark theme,
accessibility.

Never change silently: the API contract, persisted storage keys, the identity
icon, sourcing policy, privacy posture.

---

## 12. Definition of done for the mobile port

- [ ] Pure-Dart `domain` package passes the parity suite ported from the
      TypeScript fixtures (73-step sequence, mystery selection, completion,
      persistence schema).
- [ ] Onboarding, sanctuary, Rosary (start/resume/complete), liturgy, history,
      export, deletion all at parity with web.
- [ ] Offline: fresh install → onboarding → Rosary → airplane mode → reopen
      → resume works.
- [ ] Liturgy shows source, date, freshness, and failure states honestly.
- [ ] Light/dark/system themes and reduced-motion verified on device.
- [ ] TalkBack/VoiceOver smoke test plus automated a11y checks pass.
- [ ] No new permissions beyond opt-in notifications; privacy copy updated.
- [ ] Pastoral review of prayer text, mystery fruits, and biblical references
      completed before store submission.
- [ ] Store listing copy in pt-BR, consistent with web mission language; no
      endorsement claims.
- [ ] Data contract: mobile persisted keys documented and migration-tested.

A passing local suite is necessary, not sufficient. Real-device smoke tests,
store review, and pastoral sign-off remain release gates, exactly as
`BETA_LAUNCH_CHECKLIST.md` governs the web release.
