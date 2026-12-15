# Evangelizae — pt-BR Copy & Tone Review Sheet (`11.1`–`11.4`)

**Exported from:** `lib/l10n/app_pt.arb`  
**Total user-facing strings:** 567  
**Last updated:** 2026-12-14

## Audit Summary (`11.2`, `11.3`)

- **Web leftovers removed (`11.3`):** Replaced `navegador`, `download`, `página`, and `cookie` in `onboardingPrivacy`, `liturgyContents`, `adminReflectionsTokenBody`, `settingsExportSuccess`, `settingsPublicHome`, `privacyLocalBody`, `privacyEssentialTitle`, `privacyEssentialBody`, and `mobileFeedbackSheetSubtitle`.
- **Tone check:** Warm second-person (`você`), calm liturgical phrasing, zero guilt-inducing streak or failure copy (broken streak reads `"Que bom te ver de volta."`).
- **200% text-scale wrapping:** Long labels stay inside `TextOverflow.ellipsis` / `Wrap` / scrollable sheets; buttons stack cleanly via `ChapelOptionGroup` and `tightBar`.
- **Liturgical terms (`11.2`):** Mystery names (`Mistérios Gozosos/Luminosos/Dolorosos/Gloriosos`) always appear alongside weekday context (`RosaryPage`, `WelcomePage` peek sheet) and are explained in `RosaryGuideSheet` (`"Conhecer o Rosário"`).

## Reader Sign-Off (`11.4`)

- [ ] Native pt-BR reader (young adult target range): ________________________________
- [ ] Older reader (accessibility / low-tech comfort): ______________________________

---

## Common / Navigation / Brand (84)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `commonLoading` | Carregando… | 11 | Concise CTA/label |
| `commonRetry` | Tentar novamente | 16 | Concise CTA/label |
| `commonBack` | Voltar | 6 | Concise CTA/label |
| `commonContinue` | Continuar | 9 | Concise CTA/label |
| `commonSave` | Salvar alterações | 17 | Concise CTA/label |
| `commonCancel` | Cancelar | 8 | Concise CTA/label |
| `commonClose` | Fechar | 6 | Concise CTA/label |
| `commonBeta` | Beta público | 12 | Concise CTA/label |
| `commonBetaChip` | beta | 4 | Concise CTA/label |
| `betaEyebrow` | Beta público | 12 | Concise CTA/label |
| `betaTitle` | Um caminho em construção. | 25 | Concise CTA/label |
| `betaBody` | O Evangelizae está em beta: o núcleo de oração funciona por completo, mas recursos seguem chegando e detalhes podem mudar com o tempo. | 134 | Wrap-checked (200%) |
| `betaComingTitle` | O que vem aí | 12 | Concise CTA/label |
| `betaItemAccounts` | Contas com sincronização entre dispositivos | 43 | OK |
| `betaItemCommunion` | Intenções comunitárias, com moderação | 37 | OK |
| `betaItemFormation` | Formação catequética com fontes verificáveis | 44 | OK |
| `betaDismiss` | Entendi | 7 | Concise CTA/label |
| `betaFeedback` | Enviar feedback | 15 | Concise CTA/label |
| `brandAriaLabel` | Evangelizae — início | 20 | Concise CTA/label |
| `brandTagline` | oração para a vida cotidiana | 28 | Concise CTA/label |
| `navigationPrimaryLabel` | Navegação principal | 19 | Concise CTA/label |
| `navigationMobileLabel` | Navegação do aplicativo | 23 | Concise CTA/label |
| `navigationDrawerLabel` | Menu de navegação | 17 | Concise CTA/label |
| `navigationMenu` | Abrir menu | 10 | Concise CTA/label |
| `navigationCloseMenu` | Fechar menu | 11 | Concise CTA/label |
| `navigationTheme` | Tema | 4 | Concise CTA/label |
| `navigationThemeToLight` | Mudar para o tema claro | 23 | Concise CTA/label |
| `navigationThemeToDark` | Mudar para o tema escuro | 24 | Concise CTA/label |
| `navigationHome` | Início | 6 | Concise CTA/label |
| `navigationToday` | Hoje | 4 | Concise CTA/label |
| `navigationRosary` | Rosário | 7 | Concise CTA/label |
| `navigationLiturgy` | Liturgia | 8 | Concise CTA/label |
| `navigationSettings` | Ajustes | 7 | Concise CTA/label |
| `navigationAbout` | A missão | 8 | Concise CTA/label |
| `navigationBegin` | Começar | 7 | Concise CTA/label |
| `navigationLeavePrayer` | Sair da oração | 14 | Concise CTA/label |
| `navigationBackToSanctuary` | Voltar ao santuário | 19 | Concise CTA/label |
| `navigationPrivacy` | Privacidade | 11 | Concise CTA/label |
| `navigationSource` | Código aberto | 13 | Concise CTA/label |
| `navigationFeedback` | Enviar feedback | 15 | Concise CTA/label |
| `navigationFooterMission` | Uma companhia gratuita para a oração diária, feita para conduzir de volta à vida concreta da Igreja. | 100 | Wrap-checked (200%) |
| `navigationInstallTitle` | Leve o Rosário com você e abra-o sem conexão. | 45 | OK |
| `navigationInstallAction` | Instalar aplicativo | 19 | Concise CTA/label |
| `navigationInstallLater` | Depois | 6 | Concise CTA/label |
| `homeEyebrow` | Oração católica, sem ruído | 26 | Concise CTA/label |
| `homeTitle` | Um lugar simples para voltar a Deus todos os dias. | 50 | OK |
| `homeSubtitle` | Reze o Rosário com calma, acompanhe a Palavra do dia e construa uma rotina interior — sem anúncios, rankings ou distrações. | 123 | Wrap-checked (200%) |
| `homePrimaryAction` | Preparar meu espaço | 19 | Concise CTA/label |
| `homeSanctuaryAction` | Ir para o meu santuário | 23 | Concise CTA/label |
| `homeSecondaryAction` | Conhecer a missão | 17 | Concise CTA/label |
| `homeQuote` | A oração é a elevação da alma a Deus ou o pedido a Deus dos bens convenientes. | 78 | Wrap-checked (200%) |
| `homeQuoteSource` | São João Damasceno, citado no Catecismo da Igreja Católica, §2559 | 65 | OK |
| `homeSectionEyebrow` | O essencial primeiro | 20 | Concise CTA/label |
| `homeSectionTitle` | O aplicativo desaparece para que a oração aconteça. | 51 | OK |
| `homeSectionBody` | Evangelizae não quer prender sua atenção. Cada escolha conduz a uma ação clara, respeita o silêncio e recorda que a vida cristã floresce nos sacramentos, na família e na comunidade. | 181 | Wrap-checked (200%) |
| `homeRosaryTitle` | Rosário guiado completo | 23 | Concise CTA/label |
| `homeRosaryBody` | Setenta e três passos, mistérios do dia, meditações bíblicas, retomada automática e acesso offline. | 99 | Wrap-checked (200%) |
| `homeLiturgyTitle` | Liturgia diária legível | 23 | Concise CTA/label |
| `homeLiturgyBody` | As leituras chegam por uma fonte identificada, sem conteúdo fictício quando o serviço está indisponível. | 104 | Wrap-checked (200%) |
| `homePersonalTitle` | Um ritmo que é só seu | 21 | Concise CTA/label |
| `homePersonalBody` | Nome opcional, horário de oração, tamanho de leitura e histórico privado guardados apenas neste dispositivo. | 108 | Wrap-checked (200%) |
| `homeFreeTitle` | Gratuito e aberto, para sempre | 30 | OK |
| `homeFreeBody` | Sem publicidade, assinaturas premium ou comércio da fé. O código permanece público e o progresso espiritual nunca vira competição. | 130 | Wrap-checked (200%) |
| `homeTodayMysteryLabel` | Mistério de hoje | 16 | Concise CTA/label |
| `homeTodaySeasonLabel` | Tempo litúrgico | 15 | Concise CTA/label |
| `homeTodayLiturgyLabel` | Liturgia de hoje | 16 | Concise CTA/label |
| `homeTodayLiturgyLink` | Ler a Palavra | 13 | Concise CTA/label |
| `homeHowEyebrow` | O caminho | 9 | Concise CTA/label |
| `homeHowTitle` | Três gestos, um hábito. | 23 | Concise CTA/label |
| `homeStep1Title` | Prepare o espaço | 16 | Concise CTA/label |
| `homeStep1Body` | Um minuto basta: seu nome, seu horário e o tamanho de leitura. Sem conta e sem cadastro. | 88 | Wrap-checked (200%) |
| `homeStep2Title` | Reze com calma | 14 | Concise CTA/label |
| `homeStep2Body` | Setenta e três contas no ritmo do seu silêncio — dê pausa, retome e volte quando a vida apertar. | 96 | Wrap-checked (200%) |
| `homeStep3Title` | Volte à vida | 12 | Concise CTA/label |
| `homeStep3Body` | A oração amadurece fora da tela: na mesa, no trabalho, na paróquia. Aqui dentro, o aplicativo fica quieto. | 106 | Wrap-checked (200%) |
| `homeCommitmentsEyebrow` | Compromissos inegociáveis | 25 | Concise CTA/label |
| `homeCommitFree` | Gratuito e open source para sempre | 34 | OK |
| `homeCommitAds` | Sem anúncios, paywalls ou versão premium | 40 | OK |
| `homeCommitData` | Histórico de oração guardado apenas no seu dispositivo | 54 | OK |
| `homeCommitRank` | Sem rankings nem competição espiritual | 38 | OK |
| `homeFinalTitle` | Comece com alguns minutos de silêncio. | 38 | OK |
| `homeFinalBody` | Configure seu ritmo agora ou entre diretamente no Rosário. Você pode mudar tudo depois. | 87 | Wrap-checked (200%) |
| `homeDirectRosary` | Rezar agora | 11 | Concise CTA/label |
| `commonUndo` | Desfazer | 8 | Concise CTA/label |

## Editorial / Admin (30)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `adminReflectionsEyebrow` | Área editorial | 14 | Concise CTA/label |
| `adminReflectionsTitle` | Reflexões da liturgia | 21 | Concise CTA/label |
| `adminReflectionsSubtitle` | Escreva e revise as reflexões publicadas junto à liturgia diária. | 65 | OK |
| `adminReflectionsTokenLabel` | Chave de importação | 19 | Concise CTA/label |
| `adminReflectionsTokenBody` | Área restrita à equipe editorial. A chave fica apenas nesta sessão local. | 73 | Wrap-checked (200%) |
| `adminReflectionsTokenSubmit` | Entrar | 6 | Concise CTA/label |
| `adminReflectionsTokenForget` | Sair e esquecer a chave | 23 | Concise CTA/label |
| `adminReflectionsTokenInvalid` | A chave não foi aceita. Confira e tente novamente. | 50 | OK |
| `adminReflectionsTokenNetworkError` | Não foi possível alcançar o servidor. Verifique sua conexão. | 60 | OK |
| `adminReflectionsLoadError` | Não foi possível carregar as reflexões. Tente novamente. | 56 | OK |
| `adminReflectionsPreviousDay` | Dia anterior | 12 | Concise CTA/label |
| `adminReflectionsNextDay` | Próximo dia | 11 | Concise CTA/label |
| `adminReflectionsDateLabel` | Data | 4 | Concise CTA/label |
| `adminReflectionsHasReflection` | com reflexão | 12 | Concise CTA/label |
| `adminReflectionsGospelOfTheDay` | Evangelho de hoje: {reference} | 30 | OK |
| `adminReflectionsTextLabel` | Texto da reflexão | 17 | Concise CTA/label |
| `adminReflectionsAttributionLabel` | Atribuição (autor e fonte) | 26 | Concise CTA/label |
| `adminReflectionsReferenceLabel` | Referência (opcional) | 21 | Concise CTA/label |
| `adminReflectionsRequiredHint` | Texto e atribuição são obrigatórios. | 36 | OK |
| `adminReflectionsPreview` | Pré-visualização | 16 | Concise CTA/label |
| `adminReflectionsPreviewEmpty` | A pré-visualização aparece aqui enquanto você escreve. | 54 | OK |
| `adminReflectionsSave` | Salvar reflexão | 15 | Concise CTA/label |
| `adminReflectionsDelete` | Excluir | 7 | Concise CTA/label |
| `adminReflectionsDeleteConfirm` | Excluir a reflexão de {date}? | 29 | OK |
| `adminReflectionsSaved` | Reflexão salva. | 15 | Concise CTA/label |
| `adminReflectionsDeleted` | Reflexão excluída. | 18 | Concise CTA/label |
| `adminReflectionsSaveError` | Não foi possível salvar. Tente novamente. | 41 | OK |
| `adminReflectionsDeleteError` | Não foi possível excluir. Tente novamente. | 42 | OK |
| `adminReflectionsValidationError` | O servidor recusou o conteúdo. Verifique texto e atribuição. | 60 | OK |
| `adminReflectionsLoading` | Carregando… | 11 | Concise CTA/label |

## Liturgy & Offline (46)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `dayContextGreetingsDawn` | Boa madrugada | 13 | Concise CTA/label |
| `dayContextGreetingsMorning` | Bom dia | 7 | Concise CTA/label |
| `dayContextGreetingsAfternoon` | Boa tarde | 9 | Concise CTA/label |
| `dayContextGreetingsNight` | Boa noite | 9 | Concise CTA/label |
| `dayContextSeasonsAdvent` | Advento | 7 | Concise CTA/label |
| `dayContextSeasonsChristmas` | Natal | 5 | Concise CTA/label |
| `dayContextSeasonsLent` | Quaresma | 8 | Concise CTA/label |
| `dayContextSeasonsEaster` | Páscoa | 6 | Concise CTA/label |
| `dayContextSeasonsOrdinary` | Tempo Comum | 11 | Concise CTA/label |
| `dayContextMysteryOfTheDay` | Mistério de hoje | 16 | Concise CTA/label |
| `liturgyEyebrow` | Liturgia diária | 15 | Concise CTA/label |
| `liturgyTitle` | A Palavra de hoje | 17 | Concise CTA/label |
| `liturgySubtitle` | Textos apresentados para leitura orante, com a fonte e a atualização sempre identificadas. | 90 | Wrap-checked (200%) |
| `liturgyLoading` | Preparando as leituras de hoje… | 31 | OK |
| `liturgyUnavailableTitle` | A liturgia não está disponível agora. | 37 | OK |
| `liturgyUnavailableBody` | Não exibiremos uma leitura antiga como se fosse a de hoje. Tente novamente ou consulte a Liturgia Diária da CNBB. | 113 | Wrap-checked (200%) |
| `liturgyOfficialLink` | Consultar a CNBB | 16 | Concise CTA/label |
| `liturgyRetry` | Tentar novamente | 16 | Concise CTA/label |
| `liturgyCachedNotice` | Exibindo a cópia de hoje guardada neste dispositivo. | 52 | OK |
| `liturgyEmbeddedNotice` | Edição provisória local para 25 de agosto a 1º de setembro de 2026. As referências seguem o calendário da Igreja no Brasil; os textos usam a tradução católica da Vulgata do Pe. António Pereira de Figueiredo, identificada abaixo. | 228 | Wrap-checked (200%) |
| `liturgySource` | Fonte: {provider}. Liturgia de {date}. Atualizada em {time} ({timeZone}). Estado: {freshness}. | 94 | Wrap-checked (200%) |
| `liturgyFreshnessLive` | conteúdo atualizado agora | 25 | Concise CTA/label |
| `liturgyFreshnessCached` | cópia local de hoje | 19 | Concise CTA/label |
| `liturgyFreshnessEmbedded` | edição local provisória | 23 | Concise CTA/label |
| `liturgyContents` | Nesta celebração | 16 | Concise CTA/label |
| `liturgyFIRSTREADING` | Primeira leitura | 16 | Concise CTA/label |
| `liturgyPSALM` | Salmo responsorial | 18 | Concise CTA/label |
| `liturgySECONDREADING` | Segunda leitura | 15 | Concise CTA/label |
| `liturgyGOSPEL` | Evangelho | 9 | Concise CTA/label |
| `liturgyEXTRA` | Outros textos | 13 | Concise CTA/label |
| `liturgyCollect` | Oração da coleta | 16 | Concise CTA/label |
| `liturgyOfferings` | Sobre as oferendas | 18 | Concise CTA/label |
| `liturgyCommunion` | Depois da comunhão | 18 | Concise CTA/label |
| `liturgyPrayersEyebrow` | Orações presidenciais | 21 | Concise CTA/label |
| `liturgyRefrainLabel` | Refrão | 6 | Concise CTA/label |
| `liturgyWordOfTheLord` | Palavra do Senhor. | 18 | Concise CTA/label |
| `liturgyThanksBeToGod` | Graças a Deus. | 14 | Concise CTA/label |
| `liturgyWordOfSalvation` | Palavra da Salvação. | 20 | Concise CTA/label |
| `liturgyGloryToYouLord` | Glória a vós, Senhor. | 21 | Concise CTA/label |
| `liturgyReflection` | Reflexão | 8 | Concise CTA/label |
| `liturgyReflectionLink` | Ler a reflexão do dia | 21 | Concise CTA/label |
| `offlineEyebrow` | Sem conexão | 11 | Concise CTA/label |
| `offlineTitle` | O silêncio continua disponível. | 31 | OK |
| `offlineBody` | Se você já abriu o Rosário neste dispositivo, pode continuar a oração normalmente. A liturgia depende de uma conexão ou de uma cópia do mesmo dia já carregada neste dispositivo. | 177 | Wrap-checked (200%) |
| `offlineRosaryAction` | Abrir o Rosário | 15 | Concise CTA/label |
| `offlineSanctuaryAction` | Voltar ao santuário | 19 | Concise CTA/label |

## Mobile UX / Sanctuary / Share / Sheets (188)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `mobileOsReminderEnabled` | Lembrete diário por notificação | 31 | OK |
| `mobileOsReminderHint` | Uma única notificação local por dia, sem contadores nem cobranças. | 66 | Wrap-checked (200%) |
| `mobileOsReminderDenied` | Permissão de notificação não concedida nas configurações do sistema. | 68 | Wrap-checked (200%) |
| `mobileHapticsLabel` | Toque tátil discreto na oração | 30 | OK |
| `mobileHapticsHint` | Vibrações suaves ao rezar | 25 | Concise CTA/label |
| `mobileFocusPromptTitle` | Silenciar interrupções durante a oração? | 40 | OK |
| `mobileFocusPromptBody` | Você pode ativar Não Perturbar nas configurações do aparelho antes de começar. | 78 | Wrap-checked (200%) |
| `mobileFocusOpenSettings` | Configurar Não Perturbar | 24 | Concise CTA/label |
| `mobileFocusActiveBadge` | Modo Não Perturbar ativo | 24 | Concise CTA/label |
| `mobileImmersiveLabel` | Ocultar barras do sistema durante a oração | 42 | OK |
| `mobileHistoryOpen` | Abrir histórico privado | 23 | Concise CTA/label |
| `mobileExportSaveFile` | Salvar arquivo .json | 20 | Concise CTA/label |
| `mobileWelcomePeekMysteries` | Ver os 5 mistérios de hoje | 26 | Concise CTA/label |
| `mobileWelcomeHideMysteries` | Ocultar os mistérios de hoje | 28 | Concise CTA/label |
| `mobileOnboardingLocalBadge` | Guardado apenas neste aparelho · Sem conta | 42 | OK |
| `mobileOnboardingGreetingPreviewLabel` | Prévia do seu santuário | 23 | Concise CTA/label |
| `mobileOnboardingFamiliarityLabel` | Como é sua caminhada com o Rosário hoje? | 40 | OK |
| `mobileOnboardingFamiliarityHint` | Isso adapta apenas as orientações iniciais. Todos os recursos continuam abertos. | 80 | Wrap-checked (200%) |
| `mobileOnboardingFamiliarityBeginnerTitle` | Estou começando ou conhecendo agora | 35 | OK |
| `mobileOnboardingFamiliarityBeginnerBody` | Quero seguir passo a passo, com todas as orações escritas na tela e breves explicações. | 87 | Wrap-checked (200%) |
| `mobileOnboardingFamiliarityReturningTitle` | Estou retomando o hábito aos poucos | 35 | OK |
| `mobileOnboardingFamiliarityReturningBody` | Já conheço a oração e busco um espaço silencioso para retomar com constância. | 77 | Wrap-checked (200%) |
| `mobileOnboardingFamiliarityRegularTitle` | Já rezo com frequência | 22 | Concise CTA/label |
| `mobileOnboardingFamiliarityRegularBody` | Conheço bem a estrutura, aprecio o latim opcional ou outras devoções tradicionais. | 82 | Wrap-checked (200%) |
| `mobileOnboardingStep2LiturgicalTitle` | A Igreja reza em um só ritmo. | 29 | OK |
| `mobileOnboardingStep2LiturgicalSubtitle` | A cada dia, o Evangelizae acompanha o tempo litúrgico e destaca os mistérios correspondentes. Toque nos números para contemplar os mistérios de hoje. | 149 | Wrap-checked (200%) |
| `mobileOnboardingDecadeTapHint` | Toque em uma dezena de 1 a 5 | 28 | Concise CTA/label |
| `mobileOnboardingDevotionLabel` | Devoção preferida para começar | 30 | OK |
| `mobileOnboardingDevotionHint` | O Santo Rosário e outras duas devoções tradicionais estão completas e disponíveis sem conexão. | 94 | Wrap-checked (200%) |
| `mobileOnboardingStep3RehearsalTitle` | Experimente o gesto da oração. | 30 | OK |
| `mobileOnboardingStep3RehearsalSubtitle` | Toque nas contas ou no botão abaixo para sentir como o aplicativo guia cada dezena em silêncio. | 95 | Wrap-checked (200%) |
| `mobileOnboardingStep3BeginnerNote` | Não é preciso saber nenhuma oração de cor: cada passo exibe o texto completo, do Sinal da Cruz à Salve-Rainha. | 110 | Wrap-checked (200%) |
| `mobileOnboardingRehearsalNode1Badge` | 1 · Contemplação | 16 | Concise CTA/label |
| `mobileOnboardingRehearsalNode2Badge` | 2 · Conta de Ave-Maria | 22 | Concise CTA/label |
| `mobileOnboardingRehearsalNode3Badge` | 3 · Pausa tranquila | 19 | Concise CTA/label |
| `mobileOnboardingRehearsalAdvance` | Avançar conta de ensaio | 23 | Concise CTA/label |
| `mobileOnboardingRehearsalReset` | Voltar à 1ª conta | 17 | Concise CTA/label |
| `mobileOnboardingRehearsalDoneBadge` | Ensaio concluído | 16 | Concise CTA/label |
| `mobileOnboardingRehearsalLangPt` | Português | 9 | Concise CTA/label |
| `mobileOnboardingRehearsalLangLa` | Latim | 5 | Concise CTA/label |
| `mobileOnboardingRehearsalPauseTitle` | A vida chamou no meio da dezena? | 32 | OK |
| `mobileOnboardingRehearsalPauseBody` | Basta fechar ou tocar em Pausar. Cada conta fica salva neste aparelho para você retomar de onde parou. | 102 | Wrap-checked (200%) |
| `mobileOnboardingRehearsalSimulatePause` | Simular pausa na conta 12 | 25 | Concise CTA/label |
| `mobileOnboardingRehearsalSimulateResume` | Voltar à demonstração | 21 | Concise CTA/label |
| `mobileOnboardingHapticsTrialHint` | Ative para sentir agora o toque sutil usado apenas na abertura de cada mistério. | 80 | Wrap-checked (200%) |
| `mobileOnboardingStep4ComfortTitle` | Prepare a luz, a leitura e o silêncio. | 38 | OK |
| `mobileOnboardingStep4ComfortSubtitle` | Escolha a aparência da capela e o tamanho de letra que descansa os seus olhos, de dia ou à noite. | 97 | Wrap-checked (200%) |
| `mobileOnboardingSpecimenPrayerTab` | Oração | 6 | Concise CTA/label |
| `mobileOnboardingSpecimenGospelTab` | Palavra | 7 | Concise CTA/label |
| `mobileOnboardingSpecimenGospelQuote` | «Permanecei em mim, e eu permanecerei em vós. Como o ramo não pode dar fruto por si mesmo, se não permanecer na videira, assim também vós.» — João 15, 4 | 152 | Wrap-checked (200%) |
| `mobileOnboardingSilenceTitle` | Território de silêncio | 22 | Concise CTA/label |
| `mobileOnboardingSilenceBody` | Durante o Rosário, as barras do sistema se recolhem e a tela permanece acesa para você rezar sem pressa. | 104 | Wrap-checked (200%) |
| `mobileOnboardingStep5RhythmTitle` | Qual é o seu momento de oração? | 31 | OK |
| `mobileOnboardingStep5RhythmSubtitle` | Um horário reservado ajuda a fidelidade cotidiana — sem cobranças quando o dia apertar. | 87 | Wrap-checked (200%) |
| `mobileOnboardingMorningSubtitle` | Consagrar as primeiras horas · sugere 07:00 | 43 | OK |
| `mobileOnboardingAfternoonSubtitle` | Uma pausa serena no meio do dia · sugere 12:30 | 46 | OK |
| `mobileOnboardingEveningSubtitle` | Recolher o coração antes do descanso · sugere 20:30 | 51 | OK |
| `mobileOnboardingReminderPreviewLabel` | Como o convite aparece | 22 | Concise CTA/label |
| `mobileOnboardingStep6IntentionTitle` | Traga uma intenção ao seu santuário. | 36 | OK |
| `mobileOnboardingStep6IntentionSubtitle` | Antes de entrar, você pode confiar até cinco intenções particulares para sua próxima oração. Elas nunca saem deste aparelho. | 124 | Wrap-checked (200%) |
| `mobileOnboardingIntentionChipFamily` | Pela minha família | 18 | Concise CTA/label |
| `mobileOnboardingIntentionChipChurch` | Pela Santa Igreja | 17 | Concise CTA/label |
| `mobileOnboardingIntentionChipSick` | Por quem está enfermo | 21 | Concise CTA/label |
| `mobileOnboardingIntentionChipPeace` | Pela paz no mundo | 17 | Concise CTA/label |
| `mobileOnboardingIntentionChipThanks` | Em ação de graças | 17 | Concise CTA/label |
| `mobileOnboardingSummaryEyebrow` | Resumo da preparação | 20 | Concise CTA/label |
| `mobileOnboardingSummaryReady` | Seu santuário está pronto para acolher sua oração. | 50 | OK |
| `mobileOnboardingSummaryIntentionsCount` | {count, plural, =0 {Nenhuma intenção registrada agora} one {{count} intenção guardada para rezar} other {{count} intenções guardadas para rezar}} | 145 | Wrap-checked (200%) |
| `mobileOnboardingPrayNowWithIntentions` | Rezar o Rosário agora | 21 | Concise CTA/label |
| `mobileSanctuaryPreparedIntentions` | {count, plural, one {{count} intenção guardada para esta oração} other {{count} intenções guardadas para esta oração}} | 118 | Wrap-checked (200%) |
| `mobileSettingsReopenWelcome` | Rever tela de boas-vindas | 25 | Concise CTA/label |
| `mobilePrivacyLocalBody` | Você pode salvar um arquivo de cópia (.json), restaurá-lo ou apagar tudo em Ajustes. Desinstalar o aplicativo também remove todos os dados deste aparelho. | 154 | Wrap-checked (200%) |
| `mobileExportSheetTitle` | Cópia de segurança local | 24 | Concise CTA/label |
| `mobileExportSheetBody` | Guarde seus dados em um arquivo .json nas pastas do aparelho ou compartilhe pelos aplicativos nativos do sistema. | 113 | Wrap-checked (200%) |
| `mobileExportSavedSnack` | Cópia .json salva no aparelho. | 30 | OK |
| `mobileExportShareAction` | Compartilhar arquivo .json | 26 | Concise CTA/label |
| `mobileImportAction` | Restaurar cópia .json do aparelho | 33 | OK |
| `mobileImportSuccess` | Dados locais restaurados com sucesso. | 37 | OK |
| `mobileImportInvalid` | O arquivo selecionado não é uma cópia válida do Evangelizae. | 60 | OK |
| `mobileOpenSourceEyebrow` | Transparência e licença | 23 | Concise CTA/label |
| `mobileOpenSourceTitle` | Código aberto a serviço da Igreja. | 34 | OK |
| `mobileOpenSourceBody` | O Evangelizae é um projeto católico gratuito e de código aberto. Nenhuma oração, intenção ou histórico sai deste aparelho, e nenhum rastreador comercial existe no binário. | 171 | Wrap-checked (200%) |
| `mobileOpenSourceArchitectureTitle` | Arquitetura nativa local | 24 | Concise CTA/label |
| `mobileOpenSourceArchitectureBody` | Motor canônico do Santo Rosário (73 passos), cálculo do dia litúrgico em America/Sao_Paulo, liturgia offline com fontes identificadas e armazenamento privado local em Isar. | 172 | Wrap-checked (200%) |
| `mobileOpenSourceVersionLabel` | Versão instalada | 16 | Concise CTA/label |
| `mobileOpenSourceRepoLabel` | Identificador público do código | 31 | OK |
| `mobileOpenSourceShareAction` | Compartilhar informações do projeto | 35 | OK |
| `mobileFeedbackSheetTitle` | Enviar feedback | 15 | Concise CTA/label |
| `mobileFeedbackSheetSubtitle` | Escreva sua mensagem aqui mesmo e envie pelo aplicativo nativo de e-mail ou compartilhamento do seu aparelho — sem abrir outros sites e sem criar conta. | 152 | Wrap-checked (200%) |
| `mobileFeedbackTopicLabel` | Assunto | 7 | Concise CTA/label |
| `mobileFeedbackTopicSuggestion` | Sugestão | 8 | Concise CTA/label |
| `mobileFeedbackTopicContent` | Texto ou liturgia | 17 | Concise CTA/label |
| `mobileFeedbackTopicBug` | Problema técnico | 16 | Concise CTA/label |
| `mobileFeedbackMessagePlaceholder` | Conte com detalhes o que observou ou o que ajudaria sua oração… | 63 | OK |
| `mobileFeedbackSendAction` | Continuar no aplicativo do sistema | 34 | OK |
| `mobileFeedbackSentSnack` | Encaminhado para o aplicativo do sistema. | 41 | OK |
| `mobileLiturgySectionsLabel` | Seções da celebração | 20 | Concise CTA/label |
| `mobileLiturgyShareGospel` | Compartilhar Evangelho | 22 | Concise CTA/label |
| `mobileLiturgyPrayBridgeEyebrow` | Continuar em oração | 19 | Concise CTA/label |
| `mobileLiturgyPrayBridgeTitle` | Levar a Palavra de hoje ao Rosário | 34 | OK |
| `mobileLiturgyPrayBridgeBody` | Após a leitura orante do Evangelho, recolha o coração nas dezenas dos mistérios de hoje. | 88 | Wrap-checked (200%) |
| `mobileLiturgyOfflinePackNotice` | Modo sem conexão — exibindo o pacote anual integrado para {date}, com referências do calendário litúrgico no Brasil e texto católico em domínio público (Pe. António Pereira de Figueiredo, Vulgata). | 197 | Wrap-checked (200%) |
| `mobileLiturgySyncOnlineAction` | Atualizar pela internet | 23 | Concise CTA/label |
| `mobileSettingsOfflineTitle` | Disponibilidade sem conexão | 27 | Concise CTA/label |
| `mobileSettingsOfflineBody` | Santo Rosário, Terço de São José e Coroa das Lágrimas funcionam 100% offline. A liturgia conta com pacote anual integrado ({range}) e {cachedCount, plural, =0 {nenhum dia extra em cache recente} one {{cachedCount} dia sincronizado em cache} other {{cachedCount} dias sincronizados em cache}}. | 292 | Wrap-checked (200%) |
| `mobileSettingsLiturgyWeeklyStatus` | Liturgia em cache para os próximos {cachedCount} de {windowDays} dias. | 70 | Wrap-checked (200%) |
| `mobileSettingsLiturgyLastSync` | Última sincronização: {formatted} | 33 | OK |
| `mobileSettingsLiturgyNeverSynced` | Ainda não sincronizada neste aparelho. | 38 | OK |
| `mobileSettingsLiturgySyncHint` | O aplicativo verifica a API automaticamente a cada 7 dias enquanto houver conexão, mantendo a liturgia salva no aparelho. | 121 | Wrap-checked (200%) |
| `mobileSettingsLiturgySyncAction` | Sincronizar próximos 7 dias | 27 | Concise CTA/label |
| `mobileSettingsLiturgySyncing` | Sincronizando… | 14 | Concise CTA/label |
| `mobileSettingsLiturgySyncSuccess` | {count, plural, one {{count} dia de liturgia salvo neste aparelho.} other {{count} dias de liturgia salvos neste aparelho.}} | 124 | Wrap-checked (200%) |
| `mobileSettingsLiturgySyncFailed` | Não foi possível sincronizar agora. Os dias já salvos continuam disponíveis. | 76 | Wrap-checked (200%) |
| `mobileSanctuaryRhythmMorning` | Seu momento da manhã aguarda você em silêncio. | 46 | OK |
| `mobileSanctuaryRhythmAfternoon` | Uma pausa serena no meio do dia para recolher o coração. | 56 | OK |
| `mobileSanctuaryRhythmEvening` | Recolha o dia em paz antes do descanso. | 39 | OK |
| `mobileSanctuaryRhythmCompleted` | Sua oração de hoje já repousa no santuário. | 43 | OK |
| `mobileSanctuaryBrowseDevotions` | Ver todos os mistérios e devoções | 33 | OK |
| `mobileSanctuaryFirstMysteryPreview` | 1º Mistério: {name} | 19 | Concise CTA/label |
| `mobileSanctuaryMysteryFruit` | Fruto espiritual: {fruit} | 25 | Concise CTA/label |
| `mobileSanctuaryBeginnerGuidePill` | Como rezar passo a passo | 24 | Concise CTA/label |
| `mobileSanctuaryReturningWhisper` | Sem pressa — retome no seu ritmo. | 33 | OK |
| `mobileSanctuaryBeginDevotionTitle` | Rezar {devotion} | 16 | Concise CTA/label |
| `mobileSanctuaryBeginDevotionAction` | Começar oração | 14 | Concise CTA/label |
| `mobileIntentionsBookTitle` | Caderno de Intenções | 20 | Concise CTA/label |
| `mobileIntentionsBookEyebrow` | Intenções guardadas | 19 | Concise CTA/label |
| `mobileIntentionsBookEmptyBody` | Guarde intenções particulares neste aparelho para levá-las às suas orações. | 75 | Wrap-checked (200%) |
| `mobileIntentionsBookOpenAction` | Abrir caderno | 13 | Concise CTA/label |
| `mobileIntentionsBookPinnedLabel` | Intenção fixada | 15 | Concise CTA/label |
| `mobileIntentionsBookCountSummary` | {count, plural, =0 {Nenhuma intenção salva.} one {{count} intenção guardada neste aparelho} other {{count} intenções guardadas neste aparelho}} | 143 | Wrap-checked (200%) |
| `mobileIntentionsBookAddHint` | Escreva uma intenção pessoal… | 29 | OK |
| `mobileIntentionsBookAddAction` | Adicionar ao caderno | 20 | Concise CTA/label |
| `mobileIntentionsBookFullSnack` | O caderno atingiu o limite de 12 intenções. | 43 | OK |
| `mobileIntentionsBookEditTitle` | Editar intenção | 15 | Concise CTA/label |
| `mobileIntentionsBookPinTooltip` | Fixar intenção | 14 | Concise CTA/label |
| `mobileIntentionsBookUnpinTooltip` | Desfixar intenção | 17 | Concise CTA/label |
| `mobileIntentionsBookEditTooltip` | Editar intenção | 15 | Concise CTA/label |
| `mobileIntentionsBookRemoveTooltip` | Remover intenção | 16 | Concise CTA/label |
| `mobileIntentionsBookFromBookLabel` | Do seu caderno | 14 | Concise CTA/label |
| `mobileSettingsPersonalizationTitle` | Personalização | 14 | Concise CTA/label |
| `mobileSettingsWidgetPaletteLabel` | Paleta dos widgets | 18 | Concise CTA/label |
| `mobileSettingsWidgetPaletteChapelGreen` | Capela Verde | 12 | Concise CTA/label |
| `mobileSettingsWidgetPaletteWarmPaper` | Papel Marfim | 12 | Concise CTA/label |
| `mobileSettingsWidgetPaletteAuto` | Automático | 10 | Concise CTA/label |
| `mobileSettingsClearErrorSnack` | Não foi possível apagar tudo. Tente novamente. | 46 | OK |
| `mobileOfflineLiturgyNotice` | Sem conexão agora — a liturgia de hoje está guardada no aparelho. | 65 | OK |
| `mobileOfflineChipLabel` | Offline | 7 | Concise CTA/label |
| `mobileGenericErrorBody` | Não conseguimos carregar. Tente de novo em instantes. | 53 | OK |
| `mobileEmptyIntentionsTitle` | Seu caderno está em branco | 26 | Concise CTA/label |
| `mobileEmptyIntentionsCta` | Escrever sua primeira intenção | 30 | OK |
| `mobileEmptyHistoryCta` | Rezar seu primeiro terço | 24 | Concise CTA/label |
| `mobileSanctuaryPersonalizeEyebrow` | No seu ritmo | 12 | Concise CTA/label |
| `mobileSanctuaryPersonalizeTitle` | Personalize seu santuário | 25 | Concise CTA/label |
| `mobileSanctuaryPersonalizeBody` | Ajuste a aparência, o tamanho de leitura e um lembrete diário suave quando quiser. | 82 | Wrap-checked (200%) |
| `mobileSanctuaryPersonalizeAction` | Personalizar agora | 18 | Concise CTA/label |
| `mobileSanctuaryPersonalizeDismiss` | Agora não | 9 | Concise CTA/label |
| `mobilePrayerTapToAdvanceHint` | Toque para avançar | 18 | Concise CTA/label |
| `mobilePrayerNextBeadAction` | Próxima conta | 13 | Concise CTA/label |
| `mobilePrayerPreviousBeadAction` | Conta anterior | 14 | Concise CTA/label |
| `mobilePrayerExitPauseSave` | Pausar e sair | 13 | Concise CTA/label |
| `mobilePrayerExitDiscard` | Descartar | 9 | Concise CTA/label |
| `mobilePrayerShareCompletionAction` | Compartilhar | 12 | Concise CTA/label |
| `mobilePrayerShareCompletionSubject` | Rezei o terço hoje | 18 | Concise CTA/label |
| `mobilePrayerShareCompletionBody` | Rezei hoje os {mysteries} no Evangelizae. | 41 | OK |
| `mobilePrayerShareDevotionBody` | Rezei hoje {devotion} no Evangelizae. | 37 | OK |
| `mobilePrayerCompletedMysteriesTitle` | Mistérios rezados | 17 | Concise CTA/label |
| `mobileResumeButtonLabel` | Continuar — {position} | 22 | Concise CTA/label |
| `mobileResumeMysteryBead` | {decade}º mistério, {bead}ª Ave | 31 | OK |
| `mobileResumeMysteryOnly` | {decade}º mistério | 18 | Concise CTA/label |
| `mobileResumeOpeningBead` | Abertura, {bead}ª Ave | 21 | Concise CTA/label |
| `mobileResumeOpening` | Abertura | 8 | Concise CTA/label |
| `mobileResumeClosing` | Encerramento | 12 | Concise CTA/label |
| `mobileIntentionSavedSnack` | Intenção guardada no caderno. | 29 | OK |
| `mobileIntentionRemovedSnack` | Intenção removida do caderno. | 29 | OK |
| `mobileSanctuaryCompletedEyebrow` | Oração de hoje | 14 | Concise CTA/label |
| `mobileSanctuaryCompletedTitle` | Você rezou hoje | 15 | Concise CTA/label |
| `mobileSanctuaryCompletedGospelCta` | Ler o Evangelho de hoje | 23 | Concise CTA/label |
| `mobileSanctuaryPrayAgainAction` | Rezar outro terço | 17 | Concise CTA/label |
| `mobileSanctuaryWelcomeBack` | Que bom te ver de volta. | 24 | Concise CTA/label |
| `mobileShareCardEyebrow` | Cartão para compartilhar | 24 | Concise CTA/label |
| `mobileShareCardTitle` | Compartilhar cartão | 19 | Concise CTA/label |
| `mobileShareCardGospelEyebrow` | Evangelho de hoje | 17 | Concise CTA/label |
| `mobileShareCardRosaryEyebrow` | Oração concluída | 16 | Concise CTA/label |
| `mobileShareCardRosaryTitle` | Rezei o terço hoje | 18 | Concise CTA/label |
| `mobileShareCardImageAction` | Compartilhar imagem | 19 | Concise CTA/label |
| `mobileShareCardTextAction` | Compartilhar apenas texto | 25 | Concise CTA/label |
| `mobileShareCardPrivacyNote` | Suas intenções pessoais nunca entram no cartão. | 47 | OK |
| `mobileResumeDevotionGroup` | {group}º grupo, {bead}ª conta | 29 | OK |

## Onboarding (35)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `onboardingEyebrow` | Seu espaço de oração | 20 | Concise CTA/label |
| `onboardingTitle` | Prepare uma rotina leve. | 24 | Concise CTA/label |
| `onboardingSubtitle` | Tudo é opcional e fica neste dispositivo. Não é preciso criar uma conta. | 72 | Wrap-checked (200%) |
| `onboardingStepOf` | Etapa {current} de {total} | 26 | Concise CTA/label |
| `onboardingAlreadyEyebrow` | Tudo pronto | 11 | Concise CTA/label |
| `onboardingAlreadyTitle` | {name}, seu espaço já está preparado. | 37 | OK |
| `onboardingAlreadyTitleNoName` | Seu espaço já está preparado. | 29 | OK |
| `onboardingAlreadyBody` | Você pode ir direto ao santuário ou refazer esta preparação. | 60 | OK |
| `onboardingSanctuaryAction` | Ir para o meu santuário | 23 | Concise CTA/label |
| `onboardingRedoAction` | Refazer preparação | 18 | Concise CTA/label |
| `onboardingBack` | Voltar | 6 | Concise CTA/label |
| `onboardingNext` | Continuar | 9 | Concise CTA/label |
| `onboardingStep1Title` | Quem vai rezar aqui? | 20 | Concise CTA/label |
| `onboardingStep2Title` | Qual é o seu momento de oração? | 31 | OK |
| `onboardingStep3Title` | Ajuste a leitura ao seu conforto. | 33 | OK |
| `onboardingNameLabel` | Como podemos chamar você? | 25 | Concise CTA/label |
| `onboardingNamePlaceholder` | Primeiro nome (opcional) | 24 | Concise CTA/label |
| `onboardingWindowLabel` | Em que parte do dia você costuma rezar? | 39 | OK |
| `onboardingMorning` | Manhã | 5 | Concise CTA/label |
| `onboardingAfternoon` | Tarde | 5 | Concise CTA/label |
| `onboardingEvening` | Noite | 5 | Concise CTA/label |
| `onboardingTimeLabel` | Horário do seu aviso interno | 28 | Concise CTA/label |
| `onboardingReminderEnabled` | Ativar o aviso interno de oração | 32 | OK |
| `onboardingTimeHint` | É só um aviso dentro do aplicativo, não uma notificação do celular. | 67 | Wrap-checked (200%) |
| `onboardingReaderLabel` | Tamanho do texto | 16 | Concise CTA/label |
| `onboardingReaderNormal` | Normal | 6 | Concise CTA/label |
| `onboardingReaderLarge` | Grande | 6 | Concise CTA/label |
| `onboardingReaderXl` | Muito grande | 12 | Concise CTA/label |
| `onboardingThemeLabel` | Aparência | 9 | Concise CTA/label |
| `onboardingThemeSystem` | Do sistema | 10 | Concise CTA/label |
| `onboardingThemeLight` | Clara | 5 | Concise CTA/label |
| `onboardingThemeDark` | Escura | 6 | Concise CTA/label |
| `onboardingSubmit` | Entrar no meu santuário | 23 | Concise CTA/label |
| `onboardingSkip` | Pular por enquanto | 18 | Concise CTA/label |
| `onboardingPrivacy` | O nome, o horário, as intenções, as reflexões e o histórico não saem deste aparelho. | 84 | Wrap-checked (200%) |

## Rosary & Prayer (93)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `rosaryProgress` | Passo {current} de {total} | 26 | Concise CTA/label |
| `rosaryShowLatin` | Mostrar latim | 13 | Concise CTA/label |
| `rosaryHideLatin` | Ocultar latim | 13 | Concise CTA/label |
| `rosaryPrevious` | Voltar | 6 | Concise CTA/label |
| `rosaryNext` | Próxima oração | 14 | Concise CTA/label |
| `rosaryFinish` | Concluir o Rosário | 18 | Concise CTA/label |
| `rosaryCompletedEyebrow` | Oração concluída | 16 | Concise CTA/label |
| `rosaryCompletedTitle` | Permaneça um instante em silêncio. | 34 | OK |
| `rosaryCompletedBody` | Seu Rosário foi guardado neste dispositivo. Que esta oração acompanhe o restante do seu dia. | 92 | Wrap-checked (200%) |
| `rosaryReflectionPrompt` | Como esta oração ressoou em você? | 33 | OK |
| `rosaryReflectionPlaceholder` | Um pensamento, uma graça recebida, uma intenção especial… (opcional) | 68 | Wrap-checked (200%) |
| `rosaryReturnSanctuary` | Voltar ao santuário | 19 | Concise CTA/label |
| `rosaryPrayAgain` | Iniciar outro Rosário | 21 | Concise CTA/label |
| `rosaryChooseMystery` | Escolher os mistérios | 21 | Concise CTA/label |
| `rosaryExitTitle` | Encerrar esta oração? | 21 | Concise CTA/label |
| `rosaryExitBody` | Você pode guardar o caminho percorrido para retomar depois, ou descartar esta sessão por completo. | 98 | Wrap-checked (200%) |
| `rosaryExitSave` | Salvar e sair | 13 | Concise CTA/label |
| `rosaryExitDiscard` | Descartar esta sessão | 21 | Concise CTA/label |
| `rosaryExitKeep` | Continuar rezando | 17 | Concise CTA/label |
| `rosaryGateEyebrow` | Preparar a oração | 17 | Concise CTA/label |
| `rosaryGateSubtitle` | Os mistérios de hoje já vêm destacados. Você pode rezá-los ou escolher outro conjunto. | 86 | Wrap-checked (200%) |
| `rosaryPrayTodayAction` | Rezar os mistérios de hoje | 26 | Concise CTA/label |
| `rosaryGateOtherTitle` | Escolher outro mistério | 23 | Concise CTA/label |
| `rosaryTodayBadge` | Mistérios de hoje | 17 | Concise CTA/label |
| `rosaryIntentionsTitle` | Intenções desta oração | 22 | Concise CTA/label |
| `rosaryIntentionsHint` | Estas palavras ficam somente neste dispositivo. | 47 | OK |
| `rosaryIntentionPlaceholder` | Escreva uma intenção | 20 | Concise CTA/label |
| `rosaryIntentionLimit` | Você pode registrar até cinco intenções nesta oração. | 53 | OK |
| `rosaryAddIntention` | Adicionar | 9 | Concise CTA/label |
| `rosaryRemoveIntention` | Remover intenção {index} | 24 | Concise CTA/label |
| `rosaryFruit` | Fruto | 5 | Concise CTA/label |
| `rosaryPhaseOpening` | Abertura | 8 | Concise CTA/label |
| `rosaryPhaseClosing` | Encerramento | 12 | Concise CTA/label |
| `rosaryDecadeLabel` | {number}º mistério | 18 | Concise CTA/label |
| `rosaryHailMaryOf` | Ave Maria {current} de {total} | 30 | OK |
| `rosaryOpeningHailMaryOf` | Ave Maria {current} de 3 | 24 | Concise CTA/label |
| `rosaryRingLabel` | Mapa do Rosário | 15 | Concise CTA/label |
| `rosaryRingCrossLabel` | Voltar ao início da oração | 26 | Concise CTA/label |
| `rosaryRingDecadeLabel` | {number}º mistério — {name} | 27 | Concise CTA/label |
| `rosaryBeadsLabel` | Contas desta dezena | 19 | Concise CTA/label |
| `rosaryOptionsTitle` | Opções da oração | 16 | Concise CTA/label |
| `rosaryMapEyebrow` | O caminho inteiro | 17 | Concise CTA/label |
| `rosaryMapTitle` | Mapa do Rosário | 15 | Concise CTA/label |
| `rosaryMapCurrent` | Agora | 5 | Concise CTA/label |
| `rosaryMapComplete` | Rezada | 6 | Concise CTA/label |
| `rosaryStartDecade` | Iniciar a década | 16 | Concise CTA/label |
| `rosaryPauseAction` | Pausar | 6 | Concise CTA/label |
| `rosaryAutosaveHint` | O progresso fica salvo neste dispositivo. | 41 | OK |
| `rosaryKeyboardHint` | Você também pode avançar com as setas ← → do teclado. | 53 | OK |
| `rosaryFinishConfirmTitle` | Concluir o Rosário? | 19 | Concise CTA/label |
| `rosaryFinishConfirmBody` | Você chegou à última oração. Ao concluir, este Rosário fica registrado no seu histórico, neste dispositivo. | 107 | Wrap-checked (200%) |
| `rosaryFinishConfirmAction` | Concluir o Rosário | 18 | Concise CTA/label |
| `rosaryFinishCancelAction` | Ainda não | 9 | Concise CTA/label |
| `rosaryJoyful` | Mistérios Gozosos | 17 | Concise CTA/label |
| `rosaryLuminous` | Mistérios Luminosos | 19 | Concise CTA/label |
| `rosarySorrowful` | Mistérios Dolorosos | 19 | Concise CTA/label |
| `rosaryGlorious` | Mistérios Gloriosos | 19 | Concise CTA/label |
| `rosaryGuideTrigger` | O que é o Rosário? | 18 | Concise CTA/label |
| `rosaryGuidePromptEyebrow` | Primeiros passos | 16 | Concise CTA/label |
| `rosaryGuidePromptTitle` | Primeira vez rezando o Rosário? | 31 | OK |
| `rosaryGuidePromptBody` | Você pode abrir uma breve introdução sobre o sentido e a importância desta oração, ou seguir diretamente para o silêncio. | 121 | Wrap-checked (200%) |
| `rosaryGuidePromptAccept` | Conhecer o Rosário | 18 | Concise CTA/label |
| `rosaryGuidePromptDismiss` | Agora não | 9 | Concise CTA/label |
| `rosaryGuideEyebrow` | Tradição e contemplação | 23 | Concise CTA/label |
| `rosaryGuideTitle` | O que é o Santo Rosário e por que rezá-lo? | 42 | OK |
| `rosaryGuideSubtitle` | Uma oração bíblica e contemplativa que nos conduz a Jesus Cristo pelo coração de Maria. | 87 | Wrap-checked (200%) |
| `rosaryGuideWhatTitle` | Um compêndio do Evangelho | 25 | Concise CTA/label |
| `rosaryGuideWhatBody` | O Santo Rosário é uma das mais belas orações da tradição católica. Enquanto os dedos percorrem as contas na repetição serena do Pai-Nosso e da Ave-Maria, o coração medita os principais mistérios da vida, paixão, morte e glória de Jesus Cristo. | 243 | Wrap-checked (200%) |
| `rosaryGuideQuote` | O Rosário, embora caracterizado pela sua fisionomia mariana, é uma oração de coração cristológico. Na sobriedade dos seus elementos, concentra a profundidade de toda a mensagem evangélica, da qual é quase um compêndio. | 218 | Wrap-checked (200%) |
| `rosaryGuideQuoteSource` | São João Paulo II, Carta Apostólica Rosarium Virginis Mariae, §1 | 64 | OK |
| `rosaryGuideWhyTitle` | A importância para a vida interior | 34 | OK |
| `rosaryGuideWhyBody` | A Igreja recorda que a meditação empenha o pensamento, a imaginação, a emoção e o desejo para aprofundar a fé e converter o coração (Catecismo da Igreja Católica, §2708). O ritmo cadenciado das Ave-Marias aquieta o ruído interior, guarda a memória de Cristo no cotidiano e devolve a pessoa à vida concreta da família, da caridade e dos sacramentos. | 348 | Wrap-checked (200%) |
| `rosaryGuideHowTitle` | Como rezar neste aplicativo | 27 | Concise CTA/label |
| `rosaryGuideStep1Title` | Abertura (Passos 1 a 7) | 23 | Concise CTA/label |
| `rosaryGuideStep1Body` | Sinal da Cruz e Oferecimento de Montfort; Credo dos Apóstolos; um Pai-Nosso; três Ave-Marias pelas virtudes da fé, esperança e caridade; e Glória ao Pai com a Oração de Fátima. | 176 | Wrap-checked (200%) |
| `rosaryGuideStep2Title` | Cinco dezenas (Passos 8 a 72) | 29 | OK |
| `rosaryGuideStep2Body` | Em cada um dos cinco mistérios do dia: contempla-se o episódio bíblico e seu fruto espiritual, reza-se um Pai-Nosso, dez Ave-Marias, o Glória e a Oração de Fátima. | 163 | Wrap-checked (200%) |
| `rosaryGuideStep3Title` | Conclusão (Passo 73) | 20 | Concise CTA/label |
| `rosaryGuideStep3Body` | Agradecimento final com a oração da Salve-Rainha e um momento de silêncio pessoal. | 82 | Wrap-checked (200%) |
| `rosaryGuideWelcomeTitle` | Para quem está começando ou visitando | 37 | OK |
| `rosaryGuideWelcomeBody` | Se você é novo na fé católica ou ainda está conhecendo a Igreja, não é preciso saber nenhuma oração de cor. Todos os textos são exibidos integralmente na tela, passo a passo, sem pressa. | 186 | Wrap-checked (200%) |
| `rosaryGuideCloseAction` | Entendi, voltar à oração | 24 | Concise CTA/label |
| `rosaryChooseDevotion` | Escolher a devoção | 18 | Concise CTA/label |
| `rosaryDevotionRosario` | Rosário | 7 | Concise CTA/label |
| `rosaryDevotionSaoJose` | Terço de São José | 17 | Concise CTA/label |
| `rosaryDevotionLagrimas` | Coroa de Nossa Senhora das Lágrimas | 35 | OK |
| `rosaryComingSoon` | Em breve | 8 | Concise CTA/label |
| `rosaryComingSoonBody` | Esta devoção ainda não está disponível. Estamos preparando o texto com fontes autorizadas antes de liberá-la. | 109 | Wrap-checked (200%) |
| `rosaryGroupLabel` | Grupo {number} | 14 | Concise CTA/label |
| `rosaryDevotionSubtitle` | Uma devoção para rezar com calma e constância. | 46 | OK |
| `rosaryPrayDevotionAction` | Rezar esta devoção | 18 | Concise CTA/label |
| `rosaryDevotionSaoJoseDescription` | Um terço em honra de São José, com cinco dezenas meditando os momentos da Sagrada Família: a anunciação a José, o nascimento de Jesus, a fuga para o Egito, o retorno e a morada em Nazaré. Cada conta pequena repete "São José, valei-me!" e cada conta grande traz a contemplação e o pedido "Meu glorioso São José, ... valei-me, São José!". | 336 | Wrap-checked (200%) |
| `rosaryDevotionLagrimasDescription` | A Coroa de Nossa Senhora das Lágrimas, entregue à Irmã Amália em Campinas (1930), aprovada pela Igreja com imprimatur. Sete grupos de sete contas meditam as lágrimas de Maria ao pé da Cruz, seguidos de três contas finais e duas jaculatórias na medalha. | 252 | Wrap-checked (200%) |

## Sanctuary (33)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `sanctuaryEyebrow` | Seu dia de oração | 17 | Concise CTA/label |
| `sanctuarySubtitle` | Hoje há um próximo passo simples. O restante pode esperar. | 58 | OK |
| `sanctuaryResumeEyebrow` | Retomar | 7 | Concise CTA/label |
| `sanctuaryBeginEyebrow` | Mistérios de hoje | 17 | Concise CTA/label |
| `sanctuaryResumeTitle` | Continue de onde parou | 22 | Concise CTA/label |
| `sanctuaryBeginTitle` | Rezar os {mystery} | 18 | Concise CTA/label |
| `sanctuaryStepProgress` | Passo {current} de {total} | 26 | Concise CTA/label |
| `sanctuaryRosaryDescription` | Uma oração completa, guiada conta por conta, com meditações sobre as Escrituras. | 80 | Wrap-checked (200%) |
| `sanctuaryResumeAction` | Continuar oração | 16 | Concise CTA/label |
| `sanctuaryBeginAction` | Rezar o terço de hoje | 21 | Concise CTA/label |
| `sanctuaryLiturgyEyebrow` | Palavra do dia | 14 | Concise CTA/label |
| `sanctuaryLiturgyTitle` | Liturgia diária | 15 | Concise CTA/label |
| `sanctuaryLiturgyBody` | Leia as leituras da celebração de hoje em um formato feito para atenção e silêncio. | 83 | Wrap-checked (200%) |
| `sanctuaryLiturgyAction` | Ler completo | 12 | Concise CTA/label |
| `sanctuaryReminderTitle` | Este é o horário que você reservou para rezar. | 46 | OK |
| `sanctuaryReminderBody` | Se agora não for um bom momento, tudo bem. O lembrete ficará em silêncio pelo restante do dia. | 94 | Wrap-checked (200%) |
| `sanctuaryDismissReminder` | Agora não | 9 | Concise CTA/label |
| `sanctuaryStatsTitle` | Seu caminho, em particular | 26 | Concise CTA/label |
| `sanctuaryWeekDotsLabel` | Últimos sete dias | 17 | Concise CTA/label |
| `sanctuaryDotPrayed` | rezado | 6 | Concise CTA/label |
| `sanctuaryDotMissed` | sem registro | 12 | Concise CTA/label |
| `sanctuaryOfferTodayMystery` | Começar o mistério de hoje | 26 | Concise CTA/label |
| `sanctuaryReplaceSessionConfirm` | Você já tem uma oração em andamento. Começar o mistério de hoje substituirá o caminho atual. Deseja continuar? | 110 | Wrap-checked (200%) |
| `sanctuaryTotalSummary` | {count, plural, =0 {Nenhum terço registrado ainda} one {{count} terço concluído} other {{count} terços concluídos}} | 115 | Wrap-checked (200%) |
| `sanctuaryStreakSummary` | {count, plural, one {{count} dia seguido} other {{count} dias seguidos}} | 72 | Wrap-checked (200%) |
| `sanctuaryLastLabel` | Última oração | 13 | Concise CTA/label |
| `sanctuaryNever` | Ainda não registrado | 20 | Concise CTA/label |
| `sanctuaryCompletedToday` | O Rosário de hoje foi concluído. | 32 | OK |
| `sanctuarySettingsHint` | Você pode ajustar horário, leitura e aparência a qualquer momento. | 66 | Wrap-checked (200%) |
| `sanctuaryEmptyTitle` | Seu santuário está pronto. | 26 | Concise CTA/label |
| `sanctuaryEmptyBody` | Comece rezando o Rosário de hoje. O histórico aparecerá aqui, em particular. | 76 | Wrap-checked (200%) |
| `sanctuaryEmptyAction` | Rezar o primeiro Rosário | 24 | Concise CTA/label |
| `sanctuaryLoading` | Preparando seu santuário… | 25 | Concise CTA/label |

## Settings & Info (58)

| Key | Text (pt-BR) | Chars | Audit Note |
|---|---|---:|---|
| `settingsEyebrow` | Ajustes locais | 14 | Concise CTA/label |
| `settingsTitle` | Seu espaço, do seu jeito. | 25 | Concise CTA/label |
| `settingsSubtitle` | Preferências e histórico permanecem neste dispositivo enquanto você quiser. | 75 | Wrap-checked (200%) |
| `settingsProfileTitle` | Rotina e leitura | 16 | Concise CTA/label |
| `settingsDataTitle` | Seus dados | 10 | Concise CTA/label |
| `settingsSaveSuccess` | Alterações salvas. | 18 | Concise CTA/label |
| `settingsExportSuccess` | A cópia JSON foi preparada para salvar. | 39 | OK |
| `settingsExportError` | Não foi possível preparar a cópia JSON. | 39 | OK |
| `settingsClearError` | Não foi possível apagar todos os dados. Tente novamente. | 56 | OK |
| `settingsExport` | Exportar uma cópia em JSON | 26 | Concise CTA/label |
| `settingsClear` | Apagar todos os dados locais | 28 | Concise CTA/label |
| `settingsClearAction` | Apagar tudo | 11 | Concise CTA/label |
| `settingsClearConfirm` | Apagar preferências, intenções, reflexões e histórico deste dispositivo? | 72 | Wrap-checked (200%) |
| `settingsClearDone` | Os dados locais foram apagados. | 31 | OK |
| `settingsPublicHome` | Ver a tela inicial | 18 | Concise CTA/label |
| `settingsPrivacyLink` | Entender a privacidade | 22 | Concise CTA/label |
| `settingsFeedback` | Enviar feedback do beta | 23 | Concise CTA/label |
| `settingsNameLabel` | Nome opcional | 13 | Concise CTA/label |
| `settingsTimeLabel` | Horário do seu aviso interno | 28 | Concise CTA/label |
| `settingsReminderEnabled` | Ativar o aviso interno de oração | 32 | OK |
| `settingsTimeHint` | É só um aviso dentro do aplicativo, não uma notificação do celular. | 67 | Wrap-checked (200%) |
| `settingsReaderLabel` | Tamanho do texto de leitura | 27 | Concise CTA/label |
| `settingsThemeLabel` | Aparência | 9 | Concise CTA/label |
| `settingsReaderNormal` | Normal | 6 | Concise CTA/label |
| `settingsReaderLarge` | Grande | 6 | Concise CTA/label |
| `settingsReaderXl` | Muito grande | 12 | Concise CTA/label |
| `settingsThemeSystem` | Do sistema | 10 | Concise CTA/label |
| `settingsThemeLight` | Clara | 5 | Concise CTA/label |
| `settingsThemeDark` | Escura | 6 | Concise CTA/label |
| `aboutEyebrow` | A missão | 8 | Concise CTA/label |
| `aboutTitle` | Tecnologia a serviço da fé — e não o contrário. | 47 | OK |
| `aboutIntro` | Evangelizae existe para ajudar católicos a rezar com constância, escutar a Palavra e retornar à vida sacramental e comunitária. | 127 | Wrap-checked (200%) |
| `aboutMottoTruth` | Veritas | 7 | Concise CTA/label |
| `aboutMottoCommunion` | Communio | 8 | Concise CTA/label |
| `aboutMottoMission` | Missio | 6 | Concise CTA/label |
| `aboutTruthTitle` | Verdade | 7 | Concise CTA/label |
| `aboutTruthBody` | Orações e formação devem permanecer fiéis às Escrituras, à Tradição e ao Magistério, sem especulação apresentada como doutrina. | 127 | Wrap-checked (200%) |
| `aboutSilenceTitle` | Silêncio | 8 | Concise CTA/label |
| `aboutSilenceBody` | Sem feed infinito, recompensas artificiais ou notificações invasivas. A melhor sessão termina quando a pessoa deixa a tela e vive a fé. | 135 | Wrap-checked (200%) |
| `aboutCommunionTitle` | Comunhão | 8 | Concise CTA/label |
| `aboutCommunionBody` | O produto não substitui sacerdote, direção espiritual, paróquia, família ou sacramentos. | 88 | Wrap-checked (200%) |
| `aboutGiftTitle` | Dom | 3 | Concise CTA/label |
| `aboutGiftBody` | A plataforma é gratuita, sem publicidade ou paywalls, e seu código é aberto. | 76 | Wrap-checked (200%) |
| `aboutRoadmapTitle` | Depois do núcleo de oração | 26 | Concise CTA/label |
| `aboutRoadmapBody` | Contas, sincronização, intenções comunitárias, planos espirituais e formação assistida só entrarão no produto quando contarem com dados reais, moderação e limites claros. | 170 | Wrap-checked (200%) |
| `aboutAction` | Preparar meu espaço | 19 | Concise CTA/label |
| `privacyEyebrow` | Privacidade | 11 | Concise CTA/label |
| `privacyTitle` | Sua oração não é matéria-prima. | 31 | OK |
| `privacyIntro` | O beta funciona sem conta. Nome, horário, intenções, reflexões, andamento e histórico ficam guardados no armazenamento local deste dispositivo. | 143 | Wrap-checked (200%) |
| `privacyLocalTitle` | Dados locais | 12 | Concise CTA/label |
| `privacyLocalBody` | Você pode exportar ou apagar tudo em Ajustes. Desinstalar o aplicativo também remove essas informações. | 103 | Wrap-checked (200%) |
| `privacyLiturgyTitle` | Liturgia | 8 | Concise CTA/label |
| `privacyLiturgyBody` | A liturgia é solicitada ao serviço de leituras do Evangelizae para a data de hoje em São Paulo. Se a conexão falhar, usamos apenas uma cópia do mesmo dia já guardada neste dispositivo; nunca apresentamos uma leitura antiga como a de hoje. | 238 | Wrap-checked (200%) |
| `privacyTelemetryTitle` | Erros e desempenho | 18 | Concise CTA/label |
| `privacyTelemetryBody` | Quando configurado pelo operador, o monitoramento recebe somente erros técnicos e desempenho amostrado. Não enviamos nome, intenções, textos de oração ou histórico. | 164 | Wrap-checked (200%) |
| `privacyEssentialTitle` | Registro local | 14 | Concise CTA/label |
| `privacyEssentialBody` | Um registro local guarda que a configuração inicial foi concluída para abrir o santuário nas próximas visitas. | 110 | Wrap-checked (200%) |
| `privacySettingsAction` | Abrir ajustes | 13 | Concise CTA/label |
