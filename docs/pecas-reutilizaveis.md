# Peças reutilizáveis

O que já existe pronto no COMPY, por "do que você precisa". **Leia a seção do seu pacote antes de escrever um widget, uma função de apoio, uma consulta ou uma Function.**

- Já existe: use. O link leva ao arquivo, e o comentário da peça explica os detalhes.
- Quase serve: acrescente um parâmetro à peça, em vez de criar uma irmã.
- Não existe, e um segundo lugar vai precisar: crie na pasta compartilhada e acrescente aqui, no mesmo commit.

Dois testes cuidam disso (veja [Como a trava funciona](#como-a-trava-funciona)).

- [App](#app-lib)
- [Painel administrativo](#painel-administrativo-adminlibcore)
- [Cloud Functions](#cloud-functions-functionssrc)
- [Painel do Local](#painel-do-local-gestorlibcore)

## App (`lib/`)

### Avisos, diálogos e estados da tela

| Você precisa de | Use |
|---|---|
| Aviso curto no rodapé | [`showNotice` e `showError`](../lib/shared/widgets/app_messages.dart), em `ScaffoldMessenger.of(context)` (`AppMessages`) |
| Perguntar "tem certeza?" | [`confirmAction`](../lib/shared/widgets/confirm_dialog.dart), com o peso do botão em `ConfirmTone` |
| Folha que sobe de baixo | [`showAppSheet`](../lib/shared/widgets/app_sheet.dart) |
| Escolher um item numa folha | [`pickFromSheet`](../lib/shared/widgets/app_sheet.dart), com uma `SheetOption` por linha |
| Recado no lugar do conteúdo, com ou sem "Tentar novamente" | [`CenteredMessage`](../lib/shared/widgets/centered_message.dart) |
| Tela vazia com ícone, dica e próximo passo | [`EmptyState`](../lib/shared/widgets/empty_state.dart) |
| Destino do que ainda não foi feito | [`UnderConstructionPage`](../lib/shared/pages/under_construction_page.dart) |
| Buscar mais ao chegar no fim da lista | [`LoadMoreOnScroll`](../lib/shared/widgets/load_more.dart) e, na ponta, `LoadMoreFooter` |

### Botões, campos e textos

| Você precisa de | Use |
|---|---|
| Botão principal, inclusive esperando (`busy: true`) | [`PrimaryButton`](../lib/shared/widgets/primary_button.dart) |
| Botão secundário | [`SecondaryButton`](../lib/shared/widgets/secondary_button.dart) |
| Botões com ícone lado a lado | [`ActionButton`](../lib/shared/widgets/action_button.dart), com `ActionTone` |
| Campo de formulário | [`RoundedTextField`](../lib/shared/widgets/rounded_text_field.dart) |
| Título de seção | [`SectionTitle`](../lib/shared/widgets/section_title.dart) ou `SectionTitle.small` |
| Etiqueta em pílula | [`PillTag`](../lib/shared/widgets/pill_tag.dart) |
| Texto da interface | [`AppStrings`](../lib/core/constants/app_strings.dart), sempre |
| Cor, estilo de texto, tema | [`AppColors`](../lib/core/theme/app_colors.dart), [`AppTextStyles`](../lib/core/theme/app_text_styles.dart), [`AppTheme`](../lib/core/theme/app_theme.dart) |

### Fotos e avatares

| Você precisa de | Use |
|---|---|
| Foto da internet | [`AppNetworkImage`](../lib/shared/widgets/app_network_image.dart), que baixa no tamanho da tela (`photoUrlFor` e `decodeWidthFor` são as contas dela) |
| Avatar de outra pessoa | [`UserAvatar`](../lib/shared/widgets/user_avatar.dart) |
| Avatar de quem usa o app, com a inicial | [`InitialAvatar`](../lib/shared/widgets/initial_avatar.dart) |
| Escolher a foto de perfil | [`AvatarPicker`](../lib/shared/widgets/avatar_picker.dart) ou só o fluxo, `pickAvatarPhoto` |
| Validar e reduzir a foto | [`AvatarImage`](../lib/core/utils/avatar_image.dart) |
| Enviar ou apagar fotos de perfil | [`AvatarStorage`](../lib/core/services/avatar_storage.dart) |
| Imagem provisória | [`AppAssets`](../lib/core/constants/app_assets.dart) |

### Esportes, eventos e locais

| Você precisa de | Use |
|---|---|
| Lista de modalidades e níveis | [`Sport`](../lib/shared/models/sport.dart) e [`SkillLevel`](../lib/shared/models/skill_level.dart) |
| Ícone de uma modalidade | [`SportIcon`](../lib/shared/widgets/sport_icon.dart); os desenhos próprios estão em [`CompySportIcons`](../lib/core/theme/compy_sport_icons.dart) |
| Mostrar modalidades em etiquetas | [`SportChips`](../lib/shared/widgets/sport_chips.dart) |
| Escolher uma ou mais modalidades | [`SportGrid`](../lib/shared/widgets/sport_select_tile.dart) (o ladrilho é `SportSelectTile`) |
| Card de evento | [`EventCard`](../lib/shared/widgets/event_card.dart) |
| Linha de ícone e texto dos detalhes | [`EventInfoRow`](../lib/shared/widgets/event_info_row.dart) |
| Selo da fase do evento | [`EventStatusChip`](../lib/shared/widgets/event_status_chip.dart); para redesenhar só quando a fase muda, `EventStatusBuilder` |
| Selo de nível | [`EventSkillLevelChip`](../lib/shared/widgets/event_skill_level_chip.dart) |
| Data e horário por extenso, numa folha | [`showEventScheduleSheet`](../lib/shared/widgets/event_schedule_sheet.dart) |
| Saber a fase de um evento | [`EventLifecycle`](../lib/shared/models/event_status.dart), que devolve um `EventStatus` |
| Tirar os encerrados de uma lista | [`withoutEnded`](../lib/shared/models/event_status.dart); na consulta, `openEventsNotBefore` |
| Folga e duração máxima do evento | [`kEventEndTolerance` e `kMaxEventDurationMinutes`](../lib/shared/models/event_status.dart) |
| Entidades | [`Event`](../lib/shared/models/event.dart), [`EventPlaceSnapshot`](../lib/shared/models/event_place_snapshot.dart), [`UserSummary`](../lib/shared/models/user_summary.dart), [`SportPlace`](../lib/shared/models/sport_place.dart) (com `PlaceAddress`, `SportPlaceImage`, `PlaceStatus` e `PlaceAccessType`) |
| Página de uma consulta paginada | [`PagedResult`](../lib/shared/models/paged_result.dart) |
| Mostrar ou receber estrelas | [`StarRating`](../lib/shared/widgets/star_rating.dart); a média "4,8" é [`RatingFormat`](../lib/core/utils/rating_format.dart) |

### Mapa e localização

| Você precisa de | Use |
|---|---|
| Fundo de um mapa | [`osmTileLayer`](../lib/shared/widgets/osm_map.dart) e, logo depois, `OsmAttribution`; os quadros ficam no aparelho pelo `StoredTileProvider` |
| Pino de um local | [`CustomSportMarker`](../lib/shared/widgets/custom_sport_marker.dart) |
| Pedir a localização | [`requestLocationWithDisclosure`](../lib/shared/widgets/location_disclosure.dart), nunca o pedido direto; o cartão da Home é `LocationPromptCard` |
| Posição de quem usa | [`userPositionProvider`](../lib/core/providers/location_providers.dart); a permissão é `locationAccessProvider`, com `LocationAccess` |
| Centro e limites de Taquara | [`AppGeo`](../lib/core/constants/app_geo.dart) |
| Busca por raio | [`Geohash`](../lib/core/utils/geohash.dart) |

### Datas, textos e regras

| Você precisa de | Use |
|---|---|
| "Agora" numa regra ou gravação | [`clockProvider`](../lib/core/providers/clock_providers.dart), nunca `DateTime.now()` |
| "Agora" para desenhar | [`currentTimeProvider`](../lib/core/providers/clock_providers.dart); o tique é `nowProvider`, a cada `kNowRefreshInterval` |
| "Hoje", "Ontem" ou a data; saber se é o mesmo dia | [`DayLabel`](../lib/core/utils/day_label.dart) |
| "há 12 min" | [`RelativeTime`](../lib/core/utils/relative_time.dart) |
| "1h30" e "15:00 – 16:00" | [`DurationFormat`](../lib/core/utils/duration_format.dart) |
| Primeira letra maiúscula | [`capitalize`](../lib/core/utils/capitalize.dart) |
| Comparar sem acento nem maiúscula | [`TextNormalizer`](../lib/core/utils/text_normalizer.dart) |
| Regras do username e do nome | [`UsernameRules` e `kMaxDisplayNameLength`](../lib/core/utils/username_rules.dart) |
| Data de nascimento e idade mínima | [`AgeRules`](../lib/core/utils/age_rules.dart) |
| Faixa etária que a Play informa | [`AgeSignalsService`](../lib/core/services/age_signals_service.dart), por `ageSignalsServiceProvider`; devolve `AgeSignal` |
| Abrir um site ou o e-mail de privacidade | [`openExternalLink` e `openPrivacyEmail`](../lib/core/utils/external_links.dart); os endereços estão em [`AppLinks`](../lib/core/constants/app_links.dart) |

### Firebase, sessão e navegação

| Você precisa de | Use |
|---|---|
| Consulta por começo de texto ou a partir de uma data | [`startingWith` e `since`](../lib/core/utils/firestore_queries.dart) (`FirestoreQueries`) |
| Saber se a falha foi falta de conexão; registrar uma falha | [`FirebaseErrors`](../lib/core/utils/firebase_errors.dart) |
| Trocar de stream a cada valor, cancelando o anterior | [`StreamSwitch`](../lib/core/utils/stream_switch.dart) |
| Instâncias do Firebase; saber se ele abriu | [`FirebaseService` e `firebaseEnabled`](../lib/core/services/firebase_service.dart) |
| Escolher entre Firebase, mock e emulador; região | [`AppFlags`](../lib/core/constants/app_flags.dart), `kUseFirebaseRepos`, `kUseFirebaseEmulators`, `kFunctionsRegion` |
| Uid de quem está na sessão | [`currentUserIdProvider`](../lib/features/profile/presentation/providers/profile_providers.dart), que não espera o perfil carregar |
| Perfil de quem está na sessão | [`currentProfileProvider`](../lib/features/profile/presentation/providers/profile_providers.dart); para gravar num documento, `currentUserSummaryProvider` |
| Outra pessoa, pelo uid | [`publicProfileProvider` e `publicUserSummaryProvider`](../lib/features/profile/presentation/providers/profile_providers.dart) |
| Caminho de uma tela | [`AppRoutes`](../lib/core/routes/app_router.dart); quem pode entrar é decidido só em `authRedirect`, dentro do `appRouterProvider` |
| Barra das cinco abas | [`AppBottomNav`](../lib/shared/widgets/app_bottom_nav.dart) |

### Peças que moram numa feature

| Você precisa de | Use |
|---|---|
| Botão de mensagem para alguém | [`OpensConversation`](../lib/features/chat/presentation/open_conversation.dart), que já trava o toque duplo |
| A pessoa como está hoje, e não como foi gravada no evento | [`watchShownUser`](../lib/features/profile/presentation/shown_user.dart) |
| Preencher um formulário com o perfil da sessão | [`onFirstProfile`](../lib/features/profile/presentation/first_profile.dart) |
| Avisar falha de login, cadastro ou exclusão de conta | [`showAuthErrors`](../lib/features/auth/presentation/auth_errors.dart) |
| Tela de formulário da entrada no app | [`AuthFormPage`](../lib/features/auth/presentation/widgets/auth_form_page.dart), com [`PhotoAndNameFields` e `UsernameField`](../lib/features/auth/presentation/widgets/registration_fields.dart), [`AuthTextField`](../lib/features/auth/presentation/widgets/auth_text_field.dart), [`BirthDateField` e `LegalAcceptanceField`](../lib/features/auth/presentation/widgets/legal_consent_fields.dart) |
| Excluir a conta | [`DeleteAccountButton`](../lib/features/auth/presentation/widgets/delete_account_dialog.dart) ou só o fluxo, `confirmAndDeleteAccount` |
| Excluir o próprio evento | [`confirmAndDeleteOwnEvent`](../lib/features/events/presentation/widgets/delete_event_dialog.dart) |
| Filtros de eventos | [`showEventsFilterSheet`](../lib/features/events/presentation/widgets/events_filter_sheet.dart) |
| Andamento de um evento ao vivo | [`LiveProgress`](../lib/features/events/presentation/widgets/live_progress.dart) |
| Fileira de participantes | [`ParticipantsAvatars`](../lib/features/events/presentation/widgets/participants_avatars.dart) |
| Pedir, aceitar ou desfazer amizade | [`runFriendshipAction` e `FriendshipActions`](../lib/features/friends/presentation/widgets/friendship_actions.dart) |
| Denunciar e bloquear | [`UserSafetyMenu` e `toggleBlock`](../lib/features/safety/presentation/widgets/safety_menu.dart), [`showReportSheet`](../lib/features/safety/presentation/widgets/report_sheet.dart) |

## Painel administrativo (`admin/lib/core/`)

| Você precisa de | Use |
|---|---|
| Lista com busca, "carregar mais" e nova tentativa | [`AdminPagedController`](../admin/lib/core/lists/admin_paged_list.dart), com `AdminPagedState`, `AdminListPage` e `AdminPageCursor`; o corpo é [`AdminPagedListBody`](../admin/lib/core/lists/admin_paged_list_body.dart) |
| Consulta por começo de texto e por página | [`AdminQueryPaging` e `AdminSnapshotPaging`](../admin/lib/core/lists/admin_firestore_paging.dart) |
| Ler ao entrar na página e atualizar ao voltar | [`AdminPageVisits`](../admin/lib/core/shell/admin_page_visits.dart) |
| Filtros | [`AdminFilterBar`](../admin/lib/core/widgets/admin_filters.dart), `AdminFilterField`, `AdminSearchField` (espera a pessoa parar de digitar) e `AdminSportFilter` |
| Linha de lista e página de detalhes | [`AdminListTile`](../admin/lib/core/widgets/admin_details.dart), `AdminDetailsHeader`, `AdminDetailLine`, `AdminTag`, `AdminAvatar` |
| Estado em cor e em palavra | [`AdminStatusPill`](../admin/lib/core/widgets/admin_status_pill.dart), com `AdminStatusTone` |
| Vazio ou falha no lugar do conteúdo | [`AdminMessageCard`](../admin/lib/core/widgets/admin_feedback.dart) e `AdminLoadError`; registro que não existe mais, `AdminGoneCard` |
| Falha ou aviso acima do conteúdo | [`AdminInlineError`](../admin/lib/core/widgets/admin_feedback.dart), `AdminNotice`, `AdminOfflineBanner` |
| Esqueleto enquanto carrega | [`AdminListSkeleton`](../admin/lib/core/widgets/admin_feedback.dart) e `AdminSkeletonBar` |
| Perguntar antes de agir | [`confirmAdminAction`](../admin/lib/core/widgets/admin_dialogs.dart); exclusão definitiva, `confirmAdminDeletion` |
| Chamar uma Function | [`AdminCallables`](../admin/lib/core/operations/admin_callables.dart) (nos testes, um `AdminCallableInvoker`); a resposta de uma exclusão é `AdminDeletionResult` |
| Operação que exige motivo | [`AdminReasonedOperation`](../admin/lib/core/operations/admin_reasoned_operation.dart), com `AdminReasonField` e `AdminBusyIcon` |
| Regras do motivo e do id que evita repetição | [`normalizeAdminReason`, `isValidAdminReason`, `newAdminOperationId` e `isTerminalAdminOperationFailure`](../admin/lib/core/operations/admin_operations.dart) |
| Explicar a falha de uma operação | [`describeAdminFailure`](../admin/lib/core/operations/admin_operations.dart) |
| Data e hora | [`adminDateTimeLabel` e `adminTimeLabel`](../admin/lib/core/text/admin_dates.dart) |
| Modalidades | [`adminSportLabels` e `adminSportLabel`](../admin/lib/core/constants/admin_sports.dart) |
| Textos, cores e tema | [`AdminStrings`](../admin/lib/core/constants/admin_strings.dart), [`AdminColors`](../admin/lib/core/theme/admin_colors.dart), [`AdminTheme`](../admin/lib/core/theme/admin_theme.dart) |
| Moldura da página | [`AdminShell`](../admin/lib/core/shell/admin_shell.dart), `adminPagePadding`, `usesDesktopAdminNavigation`; a quadra azul é [`AdminCourtSurface`, com `AdminWordmark`](../admin/lib/core/theme/admin_court.dart) |
| Rotas e quem pode entrar | [`createAdminRouter`, `redirectForAdminRoute` e `adminInitialLocationFromUrl`](../admin/lib/core/routing/admin_router.dart) |
| Inicialização do Firebase | [`AdminFirebaseInitializer`](../admin/lib/core/firebase/admin_firebase_initializer.dart), [`AdminAppCheckConfiguration`](../admin/lib/core/firebase/admin_app_check_configuration.dart), [`configureFirebaseAppCheckDebugToken`](../admin/lib/core/firebase/admin_app_check_debug_token.dart) |

## Cloud Functions (`functions/src/`)

| Você precisa de | Use |
|---|---|
| Validar o que chegou | [`requirePlainObject`, `requireOnlyKeys`, `requireDocumentId` e `invalid`](../functions/src/callable_input.ts) |
| Callable do painel | [`administrativeCallableOptions` e `requireAdministrator`](../functions/src/admin_callable.ts), mais `requireUid`, `requireReason` e `requireOperationId` |
| Operação registrada, que pode ser repetida sem duplicar | [`runAdminOperation`](../functions/src/admin_operations.ts), com `createFirestoreAdminOperationsGateway`; para recusar, `refuseOperation`; id já usado em outra, `OperationConflictError` |
| Exclusão pelo painel | [`parseDeletionInput` e `deletionMessages`](../functions/src/admin_deletion.ts) |
| Fazer o mesmo para vários itens | [`mapInParallel`](../functions/src/parallel.ts), até `maxAtOnce` por vez, em vez de um laço com espera |
| Criar só se não existir; apagar vários | [`createIfAbsent` e `deleteDocuments`](../functions/src/firestore_writes.ts) |
| Reconhecer erros do SDK | [`isAlreadyExists` e `isAccountNotFound`](../functions/src/sdk_errors.ts) |
| Apagar o que é de um perfil | [`deleteProfileDocuments` e `deleteProfilePhotos`](../functions/src/profile_data.ts) |
| Participantes e criador de um evento | [`participantIdsOf`, `creatorIdOf` e `toStringList`](../functions/src/event_documents.ts) |
| Notificação de evento cancelado | [`eventCancelledNotification` e `eventCancelledNotificationId`](../functions/src/event_notifications.ts) |
| Prazo para um documento expirar | [`notificationExpiresAt`, `moderationRecordExpiresAt` e `expiresAfterDays`](../functions/src/retention.ts); os prazos são `notificationRetentionDays` e `moderationRecordRetentionYears` |
| Região | [`administrativeFunctionsRegion`](../functions/src/config.ts) |

## Painel do Local (`gestor/lib/core/`)

| Você precisa de | Use |
|---|---|
| Datas | [`shortDate`, `weekdayShort`, `longDate` e `friendlyDate`](../gestor/lib/core/format.dart); o "hoje" da demonstração é `Demo` |
| Horas e duração | [`hhmm`, `timeRange`, `timeSpan` e `duration`](../gestor/lib/core/format.dart) |
| Dinheiro, quadras, iniciais e maiúscula | [`money`, `courtsLabel`, `initials` e `capitalize`](../gestor/lib/core/format.dart) |
| Abrir, trocar e fechar um formulário | [`openForm`, `replaceForm` e `closeForm`](../gestor/lib/core/layout.dart), que usam `panelProvider`, `PanelController` e `PanelScope`; a moldura é [`FormFrame`](../gestor/lib/core/shell/page_scaffold.dart) |
| Avisar que deu certo; saber se é computador | [`showDone` e `isDesktop`](../gestor/lib/core/layout.dart) |
| Página do painel | [`PageScaffold`, com `VenueHeader`](../gestor/lib/core/shell/page_scaffold.dart) |
| Menu e papéis | [`GestorShell`, `Destination`, `destinations`, `switchRole` e `signOut`](../gestor/lib/core/shell/gestor_shell.dart); as rotas são [`routerProvider` e `ownerRoutes`](../gestor/lib/core/routing/gestor_router.dart) |
| Cartões, títulos e linhas | [`SectionCard`, `SectionTitle`, `InfoRow` e `NoteBox`](../gestor/lib/core/widgets/common.dart) |
| Selos e iniciais | [`StatusPill`, `LaterPill`, `CompyBadge`, `Monogram` e `InitialsAvatar`](../gestor/lib/core/widgets/common.dart) |
| Borda tracejada e listras | [`DashedBorder` e `HatchPainter`](../gestor/lib/core/widgets/common.dart) |
| Campos | [`Field`, `FieldLabel`, `Choices`, `DayField`, `TimeField` e `AvailabilityNote`](../gestor/lib/core/widgets/form_fields.dart); abas, [`TabChips`](../gestor/lib/core/widgets/tab_chips.dart) |
| Cores, tema e quadras desenhadas | [`GestorColors`](../gestor/lib/core/theme/gestor_colors.dart), [`GestorTheme`](../gestor/lib/core/theme/gestor_theme.dart), [`VenueTheme`](../gestor/lib/core/theme/venue_theme.dart), [`CourtSurface`, `CourtPainter` e `CourtStyle`](../gestor/lib/core/theme/court_painter.dart) |

## Como a trava funciona

Os dois testes rodam no `flutter test` da raiz e, por isso, em todo PR.

**Código quase igual** (`test/tools/near_copies_test.dart`). Compara cada classe, método e função com as outras do mesmo pacote e falha quando duas são pelo menos 75% iguais (95% nos trechos curtos, em que a coincidência é fácil). Para ver só isso, em cerca de dois segundos:

```bash
dart tools/near-copies/near_copies.dart
```

Se falhar, use a peça que já existe ou junte as duas. Quando a semelhança for só de forma e juntar piorar o código, registre o par e o motivo em [accepted.dart](../tools/near-copies/accepted.dart). O teste também falha quando um par registrado deixa de existir, para a lista não acumular sobras.

Ela enxerga código copiado, não a mesma ideia escrita de outro jeito. Para isso serve este catálogo.

**Catálogo em dia** (`test/tools/reusable_pieces_test.dart`). Falha quando uma declaração pública de uma pasta compartilhada não está aqui, ou quando este arquivo cita algo que não existe mais. As pastas são `lib/core`, `lib/shared`, `admin/lib/core`, `gestor/lib/core` e os módulos de `functions/src` que não são, eles mesmos, uma Function.
