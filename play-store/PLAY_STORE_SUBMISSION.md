# Evangelizae — Google Play submission kit

Primary listing language: **Português (Brasil) — pt-BR**  
Package name: `dev.ximarelli.evangelizae`  
Version currently in `pubspec.yaml`: `1.0.3+11`

This kit contains store copy and a submission checklist. It does not certify
policy compliance or replace the developer's declarations in Play Console.

## Store listing copy

**App name** (30-character limit)  
`Evangelizae`

**Short description** (80-character limit; 76 characters)  
`Santo Rosário guiado e Liturgia Diária em português, privado e sem anúncios.`

**Full description**  
```text
O Evangelizae é um companheiro católico gratuito e de código aberto para a oração cotidiana, feito em português do Brasil com sobriedade e silêncio.

O QUE VOCÊ ENCONTRA

• Santo Rosário guiado: acompanhe os Mistérios do dia, com orações na tela, citações bíblicas, frutos espirituais e opção de latim. O aplicativo salva seu progresso para você continuar quando puder.
• Devoções tradicionais: Terço de São José e Coroa de Nossa Senhora das Lágrimas, disponíveis sem conexão.
• Liturgia Diária: leituras, salmo e Evangelho apresentados com indicação da fonte e da atualização. Quando o conteúdo do dia não estiver disponível, o aplicativo informa com clareza.
• Santuário pessoal e Caderno de Intenções: mantenha suas intenções e seu ritmo de oração neste aparelho.
• Widgets: leve atalhos e informações devocionais para a tela inicial.

PRIVACIDADE E SIMPLICIDADE

Sem conta, anúncios ou rastreadores. Suas intenções, reflexões e histórico ficam armazenados localmente no aparelho. Você pode exportar uma cópia dos seus dados ou apagá-los nas configurações.

O Rosário e as devoções funcionam sem internet. A conexão é usada para buscar a Liturgia Diária quando disponível; a disponibilidade e a atualização são identificadas no aplicativo.

O Evangelizae é um auxílio devocional. Não substitui a Santa Missa, a Confissão, o acompanhamento pastoral nem o cuidado médico ou psicológico quando necessário.
```

**Category suggestion**  
Lifestyle (or Books & Reference if that better matches the available Play Console
options for the account). Choose the final category in Play Console.

**Tags suggestion**  
Oração, Católico, Rosário, Liturgia, Bíblia. Select only tags that are actually
available in Play Console.

## Required graphics and screenshots

| Asset | Play Console requirement | Status / location |
|---|---|---|
| App icon | 512 × 512 px, PNG, up to 1 MB; full-bleed square, no rounded mask baked in | Ready: `play-store/graphics/app-icon-512.png` (512 × 512 px, opaque sRGB PNG, ~208 KB; `AM-2` Marian chapel icon, matching `ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png`). |
| Feature graphic | 1024 × 500 px, 24-bit PNG/JPEG (no alpha) | Ready: `play-store/graphics/feature-graphic.png` (1024 × 500 px, 24-bit sRGB PNG, ~588 KB; source: `feature-graphic.webp`). |
| Phone screenshots | At least 2 (up to 8); 16:9 or 9:16; each side 320–3840 px | Ready: 8 screenshots in `play-store/screenshots/phone/` (all 1080 × 1920 px, 9:16, 24-bit sRGB PNG, no alpha):<br>`01_welcome.png`, `02_sanctuary.png`, `03_guided_rosary.png`, `04_rosary_hub.png`, `05_daily_liturgy.png`, `06_intentions_book.png`, `07_guided_rosary_dark.png`, `08_settings_widgets.png`. |
| Tablet screenshots | Optional unless tablet distribution is advertised | Capture only if the layouts have been checked on a tablet. |
| Promo video | Optional YouTube URL | Not prepared. |

Ready-to-paste `pt-BR` store listing text and release notes are also saved under:
- `play-store/metadata/pt-BR/title.txt` (11 / 30 chars)
- `play-store/metadata/pt-BR/short_description.txt` (76 / 80 chars)
- `play-store/metadata/pt-BR/full_description.txt` (1,405 / 4,000 chars)
- `play-store/metadata/pt-BR/changelogs/11.txt` (435 / 500 chars)

Signed release bundle verified:
- `build/app/outputs/bundle/release/app-release.aab` (~84.6 MB / 80.7 MiB, `version: 1.0.3+11`, signed with `CN=Evangelizae, O=Evangelizae, L=Sao Paulo, ST=SP, C=BR` / `SHA256withRSA`).

All 8 phone screenshots were captured directly from the `v1.0.0+6` release APK running on `Medium_Phone_API_37.0` with no personal names or private intentions. Local audit captures in `Docs/audit_screenshots/` are superseded by `play-store/screenshots/phone/`.

## Console declarations — confirm against the exact release build

These are preparation notes, **not an authoritative Data safety submission**:

- The app has no account, ads, analytics SDK, or commercial trackers according
  to the project release notes.
- Prayer intentions, preferences, and history are stored on-device. Users can
  export a JSON backup through the OS picker/share flow. Explain this accurately
  in the Data safety form, including whether any exported/shared file is
  considered data collected or shared under the current Play definitions.
- The app requests internet access to fetch daily liturgy. Verify the endpoint,
  transport security, any server logs, and whether requests include identifiers
  before answering collection/sharing questions.
- Notifications are optional local prayer reminders; `POST_NOTIFICATIONS` is
  requested only when the user enables the reminder.
- Android also declares `RECEIVE_BOOT_COMPLETED` to restore an opted-in
  reminder and refresh widgets after reboot.
- Complete the content rating questionnaire truthfully. The app is a Catholic
  devotional aid; do not imply official Church/CNBB endorsement.
- Publish a publicly accessible privacy policy and enter its URL in Play
  Console. **Owner action required:** the canonical URL is not supplied in this
  repository. The in-app privacy explanation is not a substitute for the
  required public policy URL.
- Supply a working support email and developer contact details in Play Console.

Review current Play Console prompts and Google Play policies at submission time;
requirements can change.

## Release checklist

- [ ] Confirm legal developer name, support email, public privacy-policy URL,
  target countries, price (free), and distribution details.
- [x] Verify `applicationId` remains `dev.ximarelli.evangelizae`; never change
  it after publishing.
- [ ] Increase `version`/Android version code in `pubspec.yaml` for each upload.
- [x] Build and upload a **signed Android App Bundle** (`.aab`), signed with the
  permanent upload key; keep key material and passwords out of source control. (Built & verified at `build/app/outputs/bundle/release/app-release.aab`; upload still required in Play Console.)
- [x] Confirm release signing is active; do not submit an AAB signed with the
  debug key. Follow `STORE_READINESS.md` §3. (Verified `CN=Evangelizae`, `SHA256withRSA`.)
- [ ] Run automated tests and complete the physical-device checks in
  `STORE_READINESS.md` §5, including offline behavior, widgets, accessibility,
  backup/restore, and deletion.
- [x] Verify all listing graphics and screenshots are from the final release. (Icon `512×512`, feature graphic `1024×500`, and 8 phone screenshots `1080×1920` verified.)
- [ ] Complete App content, Data safety, content rating, target audience,
  ads, app access, and any other Play Console declarations for the actual app.
- [ ] Test an internal/closed track release before production rollout; inspect
  pre-launch report and resolve blocking issues.
- [ ] Obtain human pastoral/editorial review of the prayers, Scripture
  references, liturgy sources, and pt-BR listing text.

## Current known blockers / owner inputs

1. A public privacy-policy URL and support email are not established here.
2. Data safety and content-rating answers require developer review in Play
   Console; do not copy assumptions blindly.
3. Upload the verified `build/app/outputs/bundle/release/app-release.aab` and
   complete final physical-device checks (`STORE_READINESS.md` §5) plus pastoral
   review of copy/liturgy sources.

Related engineering runbook: `STORE_READINESS.md`.
