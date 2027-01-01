# Evangelizae Mobile — Store Readiness & Release Runbook

Release preparation guide for **Google Play Store** and **Apple App Store**, governed by [MOBILE_PORT_GUIDE.md](MOBILE_PORT_GUIDE.md) §9–§12 (*Veritas • Communio • Missio*).

---

## 1. Store Listing Copy (`pt-BR`)

- **App Name:** `Evangelizae`
- **Subtitle (App Store, ≤30 chars):** `Rosário e Liturgia Diária`
- **Short Description (Google Play, ≤80 chars):** `Santo Rosário guiado e Liturgia Diária em português, privado e sem anúncios.` (77 chars)
- **Category:** Lifestyle / Books & Reference (no competitive/gamified framing)
- **Full Description (`pt-BR`):**
  > O Evangelizae é um companheiro católico gratuito e de código aberto para a oração cotidiana, feito em português do Brasil com sobriedade e silêncio.
  >
  > **O que você encontra:**
  > • **Santo Rosário guiado (75 passos):** Do Sinal da Cruz à Salve-Rainha, com os Mistérios do dia, citações bíblicas, frutos espirituais, cordão visual das dezenas e latim opcional.
  > • **Devoções tradicionais completas:** Terço de São José e Coroa de Nossa Senhora das Lágrimas disponíveis 100% sem conexão.
  > • **Liturgia Diária:** Leituras e Evangelho do dia com indicação transparente de fonte e atualização, suporte a cache local de 7 dias e cópia integrada de datas selecionadas em domínio público.
  > • **Caderno de Intenções & Santuário pessoal:** Guarde suas intenções particulares neste aparelho, acompanhe seu ritmo silencioso e leve a oração para a tela inicial com widgets nativos.
  >
  > **Privacidade por princípio:**
  > Sem conta, sem anúncios, sem rastreadores e sem pressão de sequências ou notificações invasivas. Seu nome, intenções, reflexões e histórico ficam guardados exclusivamente neste dispositivo, com exportação e restauração em arquivo `.json` e opção de apagar tudo a qualquer momento.
  >
  > **Aviso pastoral:** O Evangelizae é um auxílio devocional e não substitui a Santa Missa, a Confissão, o acompanhamento pastoral ou o cuidado médico e psicológico quando necessário.
- **No Endorsement Claims:** Never claim official diocesan or CNBB endorsement unless explicitly granted in writing.

---

## 2. Privacy, Permissions & Store Data Safety Matrix

### Data Collection & Third-Party Sharing
- **Accounts / Telemetry / Ads / Crash Replay:** None.
- **Data Collected:** None (`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`).
- **Data Shared with Third Parties:** None.
- **Local-Only Ownership:** All persisted state (`evangelizae-*` keys in Isar) remains on-device unless the user explicitly exports a `.json` file via the OS document picker or share sheet. Deleting all data in *Ajustes → Apagar todos os dados locais* wipes all `evangelizae-*` keys, cancels scheduled reminders, and clears native widget snapshots.

### iOS Privacy Manifests (`PrivacyInfo.xcprivacy`)
Declared in both `ios/Runner/PrivacyInfo.xcprivacy` and `ios/EvangelizaeWidgets/PrivacyInfo.xcprivacy`:
- `NSPrivacyTracking`: `false`
- `NSPrivacyCollectedDataTypes`: empty array
- `NSPrivacyAccessedAPITypes`:
  - `NSPrivacyAccessedAPICategoryFileTimestamp` → `C617.1` (opt-in `.json` document picker export/restore in host app)
  - `NSPrivacyAccessedAPICategoryUserDefaults` → `CA92.1` (shared App Group `group.dev.ximarelli.evangelizae` local snapshot read by `EvangelizaeWidgets`)

### Android Permissions (`android/app/src/main/AndroidManifest.xml`)
| Permission | Purpose | Runtime Prompt? |
|---|---|---|
| `INTERNET` | Fetches daily liturgy from `api.evangelizae.com` when online | Install-time only |
| `POST_NOTIFICATIONS` | Single opt-in daily local prayer reminder (plain text, zero badges) | Only if user enables reminder in Settings |
| `RECEIVE_BOOT_COMPLETED` | Re-arms opt-in reminder & refreshes widgets after reboot/update | Install-time only (no-op if not opted in) |

---

## 3. Android Production Signing & Google Play Release

### 3.1 Generate Upload Keystore (one-time, kept offline/secure)
```bash
keytool -genkeypair -v \
  -keystore evangelizae-release.jks \
  -alias evangelizae \
  -keyalg RSA -keysize 2048 -validity 10000
```
> Store `evangelizae-release.jks` and its passwords in a secure password manager. Never commit keystores or `android/key.properties` (both are gitignored).

### 3.2 Local Signed Release Build
1. Copy `android/key.properties.example` to `android/key.properties` and fill in your local path/credentials.
2. Build a signed Android App Bundle (`.aab`) with mandatory signing verification enabled:
   ```bash
   EVANGELIZAE_REQUIRE_RELEASE_SIGNING=true flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab`.

### 3.3 GitHub Actions CI Secrets (`.github/workflows/mobile-ci.yml`)
Configure these repository secrets in GitHub Settings → Secrets and variables → Actions:
- `ANDROID_KEYSTORE_BASE64`: output of `base64 -w 0 evangelizae-release.jks` (Linux) or `base64 -i evangelizae-release.jks` (macOS)
- `ANDROID_KEYSTORE_PASSWORD`: keystore password
- `ANDROID_KEY_ALIAS`: `evangelizae`
- `ANDROID_KEY_PASSWORD`: key password

When configured, pushes to `main` or `v*` tags automatically build and upload signed `app-release.aab` and `app-release.apk` artifacts.

---

## 4. iOS Xcode, WidgetKit & App Store Connect Setup

1. **Apple Developer Portal Identifiers & App Group:**
   - Register App ID `dev.ximarelli.evangelizae` (Runner) and `dev.ximarelli.evangelizae.EvangelizaeWidgets` (Widget Extension).
   - Enable the **App Groups** capability on both IDs and attach `group.dev.ximarelli.evangelizae`.
2. **Xcode Signing (`ios/Runner.xcworkspace`):**
   - Select your Apple Developer **Team** under *Signing & Capabilities* for both `Runner` and `EvangelizaeWidgets`.
   - Confirm `Runner/Runner.entitlements` and `EvangelizaeWidgets/EvangelizaeWidgets.entitlements` both list `group.dev.ximarelli.evangelizae`.
   - Confirm `Runner/Info.plist` retains `CFBundleURLTypes` with scheme `evangelizae`.
3. **Build & Archive on macOS:**
   ```bash
   flutter pub get
   flutter gen-l10n
   flutter build ipa --release
   ```
   Upload via Xcode Organizer or Transporter to TestFlight / App Store Connect.

---

## 5. Pre-Submission Human & Real-Device Release Gates (`MOBILE_PORT_GUIDE.md` §12)

Automated CI (`dart test`, `flutter analyze`, `flutter test`, `./gradlew assembleDebug`) must pass before release, and the following manual checks must be signed off on real Android & iOS hardware:

- [ ] **Offline Fresh Install Smoke Test:** Install on clean device → complete 6-stage onboarding → start Rosary → switch to Airplane Mode → force-close app → reopen → verify exact step & intentions resume and offline liturgy/devotions work honestly.
- [ ] **Native Widgets & Deep Links (Android + iOS):** Add all 4 widgets (*Capela Diária*, *Mistério & Tempo Litúrgico*, *Evangelho do Dia*, *Ritmo Silencioso & Intenção*) plus iOS Lock Screen widgets; verify *Capela Verde*, *Papel Marfim*, and *Automático* in light/dark mode; verify `evangelizae://pray`, `sanctuary`, `liturgy`, and `intentions` taps; verify midnight rollover.
- [ ] **Data Ownership Round-Trip:** Export `.json` via OS document picker, delete all data (*Apagar todos os dados locais*), confirm widgets clear, then restore `.json` and verify state + widgets return.
- [ ] **Accessibility & Quiet Tech:** Smoke-test TalkBack (Android) and VoiceOver (iOS) across Welcome, Onboarding, Sanctuary, Guided Rosary, Liturgy, *Caderno de Intenções*, and Settings; verify OS reduced-motion and `1.6x` font scaling.
- [ ] **Pastoral & Editorial Sign-Off:** Human review of all Rosary prayers, mystery fruits, Scripture citations, offline liturgy attributions, and `pt-BR` store listing copy.
