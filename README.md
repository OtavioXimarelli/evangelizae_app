# Evangelizae

> _“Uma companhia gratuita para a oração diária, feita para conduzir de volta à
> vida concreta da Igreja.”_ — *“oração para a vida cotidiana”*

Evangelizae is a **free, open-source Catholic companion for everyday prayer**,
in Brazilian Portuguese (pt-BR), as a native mobile app (Flutter for Android
and iOS — currently Android-first, with iOS built from the same codebase).

Its purpose is simple: help a person **pray the Rosary calmly, hear the Word of
the day, and keep a quiet daily rhythm of prayer** — then get out of the way.
The app is a means, not a destination: it should lead people back to concrete
Christian life — family, parish, charity, the sacraments, and the Church
(*Veritas • Communio • Missio*).

There is no account, no advertising, no paywall, and no tracking. Your name,
intentions, reflections, and prayer history stay on your device.

## What you can do in the app

The app has four tabs:

- **Início (Santuário)** — your personal daily sanctuary. A greeting for the
  time of day, today's liturgical season and mysteries, one-tap prayer (or
  resume where you left off), a preview of today's Gospel, your private
  *Caderno de Intenções* (intentions book), and a discreet seven-day rhythm of
  your prayer — nothing more.
- **Rosário** — redesigned into two quiet tabs, *Rezar* and *Como rezar*:
  - *Rezar* highlights today's mysteries and brings together an interactive
    four-mystery explorer (Scripture, spiritual fruit, and optional meditation
    slots), a discreet prayer rhythm summary, your intentions card, and a
    horizontal devotions carousel for the *Terço de São José* and the *Coroa de
    Nossa Senhora das Lágrimas*.
  - *Como rezar* offers a step-by-step guide and an inline complete prayer
    library in Portuguese, complete Latin, and English.
  - Inside prayer, a new **Prayer Folio** experience pairs a persistent
    rotating **tactile bead rail** (tap any bead to jump directly back to a
    previous prayer or advance, 1:1 thumb-drag parallax, bidirectional haptic
    detents) with a tappable segmented progress bar, auto-dimming top chrome,
    inline language toggle (`PT` / `LA` / `PT+LA` with complete Latin prayers
    including *Oremus*, *Sub Tuum Praesidium*, and the full *Litaniae
    Lauretanae*), *Contemplative* mode, per-decade intention pairing, optional
    Hail Mary contemplative clauses, an optional Mystery silence cue, and
    automatic save/resume if life interrupts. No prayer needs to be memorized —
    every text is shown on screen.
- **Liturgia** — the daily liturgy (readings, psalm, and Gospel) presented for
  _lectio divina_, with its source and freshness always declared honestly.
  After the Gospel, a quiet bridge invites you to carry the Word into the
  Rosary.
- **Ajustes** — optional name, prayer window and gentle daily reminder,
  reading size, light/dark/system appearance, widget palette with a live
  preview and one-tap Android widget pinning, private prayer history, and full
  ownership of your data: export a `.json` backup, restore it on a new device,
  or erase everything — all from inside the app.

Five native home/lock-screen widgets for Android and iOS (*Capela Diária*,
*Terço Rápido*, *Mistério & Tempo Litúrgico*, *Evangelho do Dia*, and
*Ritmo Silencioso & Intenção*) feature layered chapel palettes, responsive
layouts, and multi-target `evangelizae://` deep links back into prayer.

## What it deliberately is not

Quiet technology: the product becomes quiet once prayer begins. Evangelizae
has — by design — **no streaks or guilt mechanics, rewards, leaderboards,
social feeds, engagement traps, notifications pressure, theological AI,
community intentions, advertising, or premium tiers**, and it never pretends
to replace a priest, spiritual direction, parish, family, or the sacraments.

## Privacy and offline behavior

- **Local-first, account-free.** Preferences, prayer progress, intentions, and
  history are stored only on the device (Isar, behind web-compatible storage
  keys). The only network use is fetching the daily liturgy. iOS declares
  zero data collection (`PrivacyInfo.xcprivacy`).
- **Prayer works fully offline.** The Rosary and both devotions carry their
  full texts in the app.
- **Liturgy is honest about freshness.** It is served `LIVE` from the API,
  from a 7-day rolling on-device cache (`CACHED`), or from a small bundled
  provisional pack for specific dates (`EMBEDDED`, public-domain Catholic
  Bible text, always labelled). If today's liturgy is unavailable offline,
  the app says so — it never presents old or invented readings as today's.
- **No browser escapes.** Backup/restore, sharing, feedback, and open-source
  information all use native OS file/share/mail mechanisms.
- An optional, once-a-day local reminder (plain text, no badges) can be
  enabled at the time you choose; it survives reboots and is off unless you
  turn it on.

## Getting started

Requires the Flutter SDK (Dart `^3.14.0`, see `pubspec.yaml`).

```bash
flutter pub get
flutter run          # Android or iOS device/emulator
```

Validate changes with:

```bash
flutter analyze
flutter test                                  # app
(cd packages/evangelizae_domain && dart test) # domain parity harness
```

## Project structure

- `packages/evangelizae_domain/` — pure-Dart domain (no Flutter imports):
  the canonical 75-step Rosary engine and devotions, enriched prayer sequences
  (`rosary_enrichment.dart`), generic bead topology (`rosary_bead_track.dart`),
  liturgical day/season calculation (`America/Sao_Paulo`), the hybrid liturgy
  client, prayer state, the intentions book, and schema-validated JSON
  backup/restore. Its tests are a parity harness against golden fixtures
  generated from the canonical TypeScript web code.
- `lib/features/` — onboarding (*O Limiar do Santuário*, 6 stages, skippable,
  with a direct “pray now” path), Sanctuary, two-tab Rosary with Prayer Folio
  and devotions, Daily Liturgy, and Settings (with live widget preview and
  pinning).
- `lib/theme/` — the “modern chapel” design language (`ChapelTokens`, WCAG AA
  light and dark contrast tokens including `onOxblood` and `onSeasonAccent`,
  bundled Source Serif 4 / Source Sans 3, paper grain, liturgical season
  accents).
- `lib/platform/`, `android/`, `ios/` — the native OS bridge: prayer chrome
  (immersive bars, keep-awake, optional Do-Not-Disturb shortcut, bidirectional
  haptics), document picker/share for `.json` backup, reboot-safe reminders,
  multi-target deep links, Android one-tap widget pinning, and the five native
  home/lock-screen widgets.
- `lib/l10n/app_pt.arb` — pt-BR strings ported verbatim from the web app's
  `src/messages/pt.json`, plus native-mobile copy. Never retranslate.
- `MOBILE_PORT_GUIDE.md` — the governing product/design guide inherited from
  the web repository; `STORE_READINESS.md` — release/signing runbook;
  `.github/workflows/mobile-ci.yml` — CI/CD.
- `Docs/` — planning documents (`roadmap_and_backlog.md`,
  `content_licenses.md`, personal Sanctuary & widgets, UX polish).

Decisions on record: **Flutter + Riverpod**, **Isar** behind a `KeyValueStore`
interface that keeps web-compatible keys/envelopes, hybrid LIVE/CACHED/EMBEDDED
liturgy, 100% browser-free native channels. The owner-only
`/pt/admin/reflexoes` route stays web-only.

## Status

At **`v1.0.3+12`**, Evangelizae is in **Google Play closed testing**
(`dev.ximarelli.evangelizae`): domain parity (75-step Rosary with *Oferecimento
do Terço* and *Agradecimento / Infinitas Graças*), unified `AM-2` Marian chapel
icon, interactive 5-step Rive onboarding (with optional name & *Salve Maria*
greeting, plus accessible `WelcomePage` fallback), Sanctuary, two-tab Rosary
and Prayer Folio UI with bidirectional tactile beads, complete Latin and
enriched prayers, app-wide WCAG AA light/dark contrast, offline-capable liturgy
(7-day rolling cache + 4-date integrated public-domain fallback), five native
Android/iOS home/lock-screen widgets with live Settings preview and Android
pinning, backup/restore, CI, and release signing setup.

While Production review, Apple provisioning, pastoral/editorial review, and
final physical-device checks (see `STORE_READINESS.md` §5) are completed,
signed Android builds are distributed via Google Play closed testing and
[GitHub Releases](https://github.com/OtavioXimarelli/evangelizae_app/releases).
