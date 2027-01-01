# Evangelizae — Real-Device Android UX Audit Findings (Sprint 1)

**Date:** 2026-12-14  
**Device:** Samsung Galaxy A55 (`SM A556E`, serial `RQCX504VSJH`), Android 17 (API 37), 1080×2340 (physical 450 dpi)  
**Build:** `flutter build apk --profile` (`build/app/outputs/flutter-apk/app-profile.apk`, `com.evangelizae.app`)

> **Scope note:** Audited hands-on on the connected `SM A556E` (profile build). Multi-emulator form factors (`1.1`: Pixel 4a / Pixel 8 Pro / Pixel Tablet / 2–3 GB low-end Android 10–11) and the manual TalkBack gesture walkthrough (`1.4`) remain open. Original device settings (`font_scale=0.9`, `wm density 420`, `night mode=yes`) were restored and verified at the end of the session.

---

## 1. End-to-End Flow Timings (`1.3`, `4.1`)

| Flow | Measurement | Outcome |
|---|---|---|
| Fresh cold launch (`pm clear` → `am start -W`) | **1257 ms** `TotalTime` (1312 ms `WaitTime`); second cold launch **1106 ms** | Renders `WelcomePage` (`Rezar agora` primary CTA visible immediately) |
| Warm activity resume (`am start -W`) | **171 ms** `TotalTime` | Instant resume |
| **Flow A** (`4.1`): Welcome → tap `"Rezar agora"` → Step 1 of 73 | **~1.16 s** from tap (incl. 1 s settle) / **~2.4 s** from cold launch | Far under the 60 s target; swipe left and prayer-body tap advance cleanly |
| **Flow B** (`1.3`, `4.1`): Fresh install → `"Preparar meu espaço"` (4 steps) → `"Entrar no meu santuário"` | **~22.6 s** across steps 1–4 + intention selection | Rehearsal & quick-chip intention worked smoothly; ends on Sanctuary instead of launching prayer |
| **Flow C** (`1.3`): Liturgy → Rosary → Sanctuary Caderno → Settings | **~24.6 s** nav + sheet open; **~23.9 s** sheet edit/save/close | Clean tabs; 48 dp touch targets on intention actions (`135×135 px` at 450 dpi); Settings `"Seus dados"` is ~3 screen-scrolls down |

---

## 2. Keep-Awake, Immersive Chrome & DND Verification (`5.8`)

Measured via `adb shell dumpsys window windows` on `com.evangelizae.app.MainActivity`:

| State | `mAttrs.fl` | System UI (`vsysui` / `bhv`) | Result |
|---|---|---|---|
| Sanctuary (before Prayer) | `81810100` (`KEEP_SCREEN_ON` off) | `vsysui=2010`, `bhv=1` | Baseline |
| `RosaryPrayerScreen` (default entry) | `81810180` (**`FLAG_KEEP_SCREEN_ON` ON**) | `vsysui=3716`, `bhv=2` (immersive sticky, bars hidden) | Pass ([14_prayer_light_1.0.png](audit_screenshots/14_prayer_light_1.0.png)) |
| Prayer Options → `"Configurar Não Perturbar"` | — | Opened `Settings$ZenModeSettingsActivity`; `Back` returned cleanly | Pass |
| Prayer Options → toggle `"Ocultar barras do sistema"` **OFF** | `81810100` (**`FLAG_KEEP_SCREEN_ON` cleared!**) | `vsysui=2010` (bars restored) | **Defect** ([58_prayer_immersive.png](audit_screenshots/58_prayer_immersive.png)) |
| Exit Prayer (`"Pausar"`) → Sanctuary | `81810100` (`KEEP_SCREEN_ON` cleared) | `vsysui=2010`, `bhv=1` | Pass |

**Finding:** `5.8` stays unchecked until `MainActivity.kt` decouples `FLAG_KEEP_SCREEN_ON` from immersive bar visibility so toggling system bars visible during prayer does not allow the screen to sleep mid-rosary.

---

## 3. Frame Timing Profile (`1.5`)

Because Flutter renders via Impeller (`SurfaceView`), `dumpsys gfxinfo com.evangelizae.app` reports `Total frames rendered: 0` (HWUI View layer only). Surface presentation timestamps were sampled directly from `SurfaceFlinger --latency` on layer `SurfaceView[com.evangelizae.app/com.evangelizae.app.MainActivity]@0(BLAST)#20084`:

- **Sanctuary scroll (120 Hz display, `8.33 ms` refresh):** `127` valid frames (`126` intervals) → **p50 = `8.34 ms`**, **p90 = `16.67 ms`**, **p95 = `16.72 ms`**, **p99 = `16.83 ms`**, **max = `33.37 ms`** (`9 / 126` = `7.1%` > `16.7 ms`). Scroll felt smooth with no frame-drop blockers.
- **Prayer 15-bead advance (discrete `200 ms` taps):** display dropped to `16.67 ms` adaptive mode (`valid_frames=0` in `SurfaceFlinger --latency` between discrete single-frame bursts).

---

## 4. Ranked Issues Log (`1.6`)

| Screen | Issue | Severity | Screenshot | Status / Linked Plan Item |
|---|---|---|---|---|
| **RosaryPrayerScreen** (`MainActivity.kt`) | Toggling *"Ocultar barras do sistema durante a oração"* OFF clears `FLAG_KEEP_SCREEN_ON` (`81810180` → `81810100`) while still inside the prayer screen. | **Major** | [58_prayer_immersive.png](audit_screenshots/58_prayer_immersive.png) | **Fixed** (code + unit test): decoupled `keepScreenOn` from `immersive` in `setPrayerChrome` (`mobile_ux_platform.dart` & `RosaryPrayerScreen`). Linked: **5.8**. |
| **RosaryPrayerScreen** (Top bar at 200% + large display) | At `font_scale 2.0` (`wm density 540`), `"Pausar"` collapses completely to 0 width and the intention count badge (`1`) overlaps the heart icon ([52_prayer_dark_2.0_large.png](audit_screenshots/52_prayer_dark_2.0_large.png)); at standard `2.0x` it truncates to `"Pau..."` ([44_prayer_light_2.0.png](audit_screenshots/44_prayer_light_2.0.png)). | **Major** | [52_prayer_dark_2.0_large.png](audit_screenshots/52_prayer_dark_2.0_large.png), [44_prayer_light_2.0.png](audit_screenshots/44_prayer_light_2.0.png) | **Fixed** (code + golden + 320×700 @2.0x widget test): `tightBar` moves `"Pausar"` into row 2 `Wrap` with `progressBlock` and offsets `Badge` `(4, -4)`. Linked: **6.4** follow-up. |
| **SanctuaryPage** (`_SanctuaryHeroCard`) | At 21:46 the card reads `"Boa noite."`, yet the whisper directly underneath says `"Seu momento da manhã aguarda você em silêncio."` because the default preference period (`Manhã`) disagrees with the current hour. | **Major** | [10_sanctuary_light_1.0.png](audit_screenshots/10_sanctuary_light_1.0.png) | **Fixed** (code + night widget test): `rhythmWhisper` now follows `dayContext.daypart`. Linked: **9.1**, **11.2**. |
| **AndroidManifest / Backup** | `adb uninstall` + `adb install` silently restored an old in-progress rosary session (`Passo 20 de 73`) via Android Auto-Backup, conflicting with the app's privacy promise (`"permanecem apenas neste aparelho"`). | **Major** | — | **Fixed**: set `android:allowBackup="false"` in `AndroidManifest.xml`. Linked: **Sprint 3 Privacy**. |
| **RosaryPrayerScreen** (Step 1 + DND card) | When the first-run DND prompt card is shown (`Silenciar interrupções...`), it occupies the upper reading fold and pushes the `"Toque para avançar"` hint below the bottom dock. | **Minor** | [02_prayer_step1_light_1.0.png](audit_screenshots/02_prayer_step1_light_1.0.png) | **Fixed** (`EVG-004`): replaced tall `ChapelPanel` with a compact liturgical banner (`tokens.paperRaised`, compact icon/typography/buttons) placed below `PrayerFolioCard` on Step 1 so the opening prayer and `"Toque para avançar"` stay visible above the fold on `390×844` at `1.0x` and `1.3x`. Linked: **5.1**, **9**. |
| **SanctuaryPage** (`_SevenDayRhythmCard`) | Masculine `"Nenhum terço registrado ainda"` is paired on the right with feminine `"Ainda não registrada"`. | **Minor** | [10_sanctuary_light_1.0.png](audit_screenshots/10_sanctuary_light_1.0.png) | **Fixed**: updated `sanctuaryNever` in `app_pt.arb` to `"Ainda não registrado"`. Linked: **11.2**. |
| **SettingsPage / `showChapelConfirm`** | Confirmation dialog for `"Apagar todos os dados locais"` repeats the full 5-word title as the destructive button label, forcing the action row to wrap onto two lines above `"Cancelar"`. | **Minor** | [07_erase_dialog_light_1.0.png](audit_screenshots/07_erase_dialog_light_1.0.png) | **Fixed**: added concise `settingsClearAction` (`"Apagar tudo"`). Linked: **3.7**, **11.2**. |
| **RosaryPage** (`Primeiros Passos`) | When returning to the `Rosário` tab with an active paused session, the `"Primeiros Passos"` card sits above `"Retomar"`, pushing `"Mistérios de hoje"` down to the fold. | **Minor** | [21_rosary_dark_1.0.png](audit_screenshots/21_rosary_dark_1.0.png) | **Fixed**: ordered `"Retomar"` above `"Primeiros Passos"` in `rosary_page.dart`. Linked: **9.1**. |

---

## 5. Audit Re-Prioritization Notes (`1.7`)

1. **Fix immediately / before beta cut:**
   - **5.8 (`MainActivity.kt`)**: Keep `FLAG_KEEP_SCREEN_ON` independent from `immersive` bar visibility.
   - **6.4 follow-up (`rosary_prayer_screen.dart`)**: Prevent `"Pausar"` collapse and `Badge` overlap in the top bar at `font_scale 2.0` + large display density.
   - **Backup privacy (`AndroidManifest.xml`)**: Confirm intentionality of `allowBackup` vs local-only JSON backup promise.
2. **Fold into Sprint 2 (`Item 9` & `Item 11`):**
   - Resolve the `"Boa noite."` vs `"Seu momento da manhã..."` hero whisper contradiction in **Item 9 (Sanctuary glanceability)**.
   - Fix `"Ainda não registrada"` grammar and long dialog action labels in **Item 11 (pt-BR copy & tone review)**.
   - Move `"Primeiros Passos"` below `"Retomar"` on the `Rosário` tab.
3. **Remaining hardware coverage (`1.1`, `1.4`):**
   - Run the visual matrix on a Pixel Tablet emulator / small 5.8" / low-end 2–3 GB device when emulators are set up, and complete the hands-on TalkBack gesture walkthrough (`1.4`).
