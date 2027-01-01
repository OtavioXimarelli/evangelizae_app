# Evangelizae — Registro de Licenças e Fontes de Conteúdo

> Governed by `EVANGELIZAE PRODUCT ROADMAP.pdf` §10 (*Princípios Editoriais e de Conteúdo*) and [MOBILE_PORT_GUIDE.md](../MOBILE_PORT_GUIDE.md).
> Last updated: `2027-01-01`

Every liturgical text, biblical translation, prayer, audio recording, visual asset, and typeface bundled in or served by Evangelizae must be tracked here. Automatically generated text must never be presented as official Church teaching.

---

## 1. Currently Bundled Content & Assets

| Category | Item / Source | Rights / License | Scope & Notes | Verification Status |
|---|---|---|---|---|
| **Bible (offline fallback)** | *Bíblia Sagrada*, Pe. António Pereira de Figueiredo (Vulgata) | Public domain (Catholic Portuguese edition) | Used in `assets/liturgy/offline_liturgy_pack.json` (4 bundled dates) and `embedded_liturgy.dart`. Always attributed in-app. | Verified public domain |
| **Liturgical calendar rules** | Roman Rite / Brazilian liturgical calendar calculations | Factual calendar logic implemented in `packages/evangelizae_domain` | Explicit pure-Dart calculations (Meeus Easter, Advent, Baptism, seasons, `America/Sao_Paulo`). No endorsement implied. | Internal code |
| **Rosary & traditional prayers (PT-BR)** | *Santo Rosário* (75 steps, incl. *Oferecimento do Terço* & *Agradecimento / Infinitas Graças*), *Terço de São José*, *Coroa de Nossa Senhora das Lágrimas* | Traditional Catholic prayers in the public domain | Private devotion texts distinct from official liturgical rites. Human pastoral/editorial review tracked in `STORE_READINESS.md` §5. | Pending final pastoral sign-off |
| **Latin prayers** | Traditional Latin liturgical/devotional prayers (`rosary_enrichment.dart`) | Traditional Church texts in the public domain | Unreviewed Latin is prohibited; fallback to PT-BR when Latin is unavailable (e.g., *Oferecimento* & *Agradecimento*). | Needs human pastoral verification |
| **Typography** | *Source Serif 4* & *Source Sans 3* (variable fonts) | SIL Open Font License 1.1 (OFL) | Bundled under `assets/fonts/`. | Verified OFL |
| **Icons & Brand Mark** | `AM-2` (*Auspice Maria* Coroado) icon, `evangelizae-icon-v5.svg`, `paper_grain.png`, adaptive/monochrome/widget emblems | Original project artwork (Evangelizae) | Generated and owned within this repository. | Verified original |
| **Live Daily Liturgy API** | `api.evangelizae.com` (`/api/v1`) | Owner-operated API endpoint | Source/provider metadata is displayed verbatim on the Liturgy screen alongside freshness (`LIVE` / `CACHED` / `EMBEDDED`). | Owner to confirm upstream licensing terms |

---

## 2. Planned / Future Sources (Do Not Ship Until Cleared)

| Planned Feature | Required Content | Licensing / Source Requirement | Status |
|---|---|---|---|
| **Liturgia das Horas** (Post-Beta Phase 1B) | *Laudes, Hora Média, Vésperas, Completas, Ofício das Leituras* | Official Brazilian CNBB texts are copyrighted. Requires authorized license or owner-cleared API source before shipping. | Queued for `api.evangelizae.com` |
| **Santo do Dia** (Post-Beta Phase 1B) | Daily saint biography, patronage, spirituality, liturgical rank | Needs curated/vetted PT-BR editorial dataset clearly distinguishing official rank vs. editorial biography. | Queued for `api.evangelizae.com` |
| **Bíblia Católica Completa** (Post-Beta Phase 2) | 73-book Old & New Testament | Modern PT-BR translations (CNBB, Ave-Maria, Jerusalém) require licensing. Public-domain Portuguese baselines (e.g., *Pe. Figueiredo*, *Pe. Matos Soares*) may be evaluated. | Pending source decision |
| **Catecismo da Igreja Católica** (Post-Beta Phase 2) | CIC / Compendium text | Copyrighted by Libreria Editrice Vaticana / CNBB in PT-BR. Requires explicit permission/license or authorized link/API. | Pending licensing |
| **Orações em Áudio & Canto Gregoriano** (Post-Beta Phase 3) | Recorded Rosary, Divine Mercy, Via-Sacra, Scripture, sacred music | Original recordings or explicitly licensed audio only. | Pending production/licensing |
| **Phase 1 Daily Prayer Additions** (Closed Test M2) | *Terço da Divina Misericórdia*, *Angelus / Regina Caeli*, *Via-Sacra*, *Exame de Consciência*, *Orações Cotidianas* | Traditional public-domain Catholic prayers; clearly distinguish traditional prayers from editorial examination prompts. | To be authored & reviewed in M2 |

---

## 3. Editorial Guardrails

1. Always label source and freshness (`LIVE`, `CACHED`, `EMBEDDED`) transparently in the UI.
2. Distinguish clearly between:
   - official liturgical texts,
   - traditional private devotions, and
   - original editorial reflections or prompts.
3. Never claim official diocesan or CNBB endorsement without written authorization.
4. Keep third-party licenses updated whenever a new font, audio asset, translation, or API source is added.
