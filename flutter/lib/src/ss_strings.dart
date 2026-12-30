// Textos dos componentes em pt (padrão), en e es. Arquivo escrito à mão a
// partir de uma tabela: ao criar texto novo, acrescente o campo nos três
// idiomas, no construtor e no copyWith.
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'format.dart' show two;
import 'v1120/br.dart';

/// Textos que os componentes `Ss*` mostram ou falam (leitor de tela). O
/// português é o padrão; [en] e [es] vêm prontos.
///
/// Como cada widget acha o idioma ([SsStrings.of]):
/// 1. um [SsStringsScope] acima dele (troca o objeto ou ajusta alguns textos);
/// 2. o [SsStrings] carregado pelo [SsStrings.delegate] nos
///    `localizationsDelegates` do app;
/// 3. o idioma do `Localizations` (pt, en ou es). Um app sem idioma
///    configurado (o Flutter assume en-US só com os textos padrão do Material)
///    fica em português;
/// 4. português.
///
/// Para trocar textos soltos: `SsStrings.en.copyWith(cancel: 'Dismiss')`,
/// [SsStringsScope.override] ou [SsStringsDelegate] com `apply`.
@immutable
class SsStrings {
  const SsStrings({
    required this.locale,
    required this.offlineError,
    required this.genericError,
    required this.retry,
    required this.tvAcknowledge,
    required this.tvBackHint,
    required this.tvConfirmTitle,
    required this.tvConfirmHint,
    required this.tvActionsHint,
    required this.loading,
    required this.loadingMore,
    required this.loadMore,
    required this.endOfList,
    required this.loadFailed,
    required this.progressOver,
    required this.moreOptions,
    required this.checked,
    required this.clearSelection,
    required this.selectedCount,
    required this.chatSending,
    required this.chatSent,
    required this.chatNotSent,
    required this.chatDelivered,
    required this.chatRead,
    required this.sideMenu,
    required this.sideMenuOpen,
    required this.sideMenuHint,
    required this.appearanceTheme,
    required this.appearanceOled,
    required this.appearanceOledHint,
    required this.appearanceColors,
    required this.appearanceAppColor,
    required this.helpTitle,
    required this.helpLearn,
    required this.helpLearnNote,
    required this.helpNews,
    required this.helpNewsNote,
    required this.helpNewsUnseen,
    required this.opensOutside,
    required this.achievementLabel,
    required this.achievementEarned,
    required this.achievementMissing,
    required this.qrLabel,
    required this.dayStripOk,
    required this.dayStripWarn,
    required this.dayStripBad,
    required this.dayStripNone,
    required this.chatThinking,
    required this.chatHint,
    required this.send,
    required this.confirm,
    required this.cancel,
    required this.save,
    required this.name,
    required this.irreversibleWord,
    required this.typeToConfirm,
    required this.pleaseWait,
    required this.cancelling,
    required this.discardTitle,
    required this.discardMessage,
    required this.discard,
    required this.keepEditing,
    required this.photo,
    required this.takePhoto,
    required this.opensCamera,
    required this.chooseFromGallery,
    required this.removePhoto,
    required this.done,
    required this.nothingFound,
    required this.search,
    required this.clear,
    required this.months,
    required this.weekdayInitials,
    required this.weekdaysShort,
    required this.weekdaysLong,
    required this.formatDate,
    required this.formatDayMonth,
    required this.longDatePattern,
    required this.previousMonth,
    required this.nextMonth,
    required this.backToCurrentMonth,
    required this.todaySuffix,
    required this.markersCount,
    required this.nothing,
    required this.less,
    required this.more,
    required this.close,
    required this.commandHint,
    required this.recent,
    required this.nothingFoundFor,
    required this.start,
    required this.next,
    required this.skip,
    required this.pageOf,
    required this.firstSteps,
    required this.countOf,
    required this.allDone,
    required this.planNames,
    required this.yourPlan,
    required this.monthly,
    required this.yearly,
    required this.yearlySavings,
    required this.comparePlans,
    required this.restorePurchases,
    required this.manageSubscription,
    required this.confirmingSubscription,
    required this.mostComplete,
    required this.currentPlan,
    required this.cheapestBadge,
    required this.cheapest,
    required this.wasPrice,
    required this.signInWithGoogle,
    required this.seePlans,
    required this.notNow,
    required this.paidPlanOnly,
    required this.thisMonth,
    required this.quotaUsed,
    required this.limitReached,
    required this.syncAllSaved,
    required this.syncPending,
    required this.syncSending,
    required this.syncFailed,
    required this.offline,
    required this.syncOfflinePending,
    required this.saved,
    required this.waitingToSend,
    required this.sendFailed,
    required this.requiredField,
    required this.enterAmount,
    required this.enterNumber,
    required this.numberRange,
    required this.amount,
    required this.backspaceHold,
    required this.today,
    required this.tomorrow,
    required this.yesterday,
    required this.otherDate,
    required this.pickDate,
    required this.pickTime,
    required this.aiBadge,
    required this.aiThinking,
    required this.aiThinkingHint,
    required this.aiApply,
    required this.aiDismiss,
    required this.aiSources,
    required this.aiConfidence,
    required this.time,
    required this.clearDate,
    required this.choose,
    required this.noTime,
    required this.clearTime,
    required this.offlineBanner,
    required this.backOnline,
    required this.unreadCount,
    required this.addPerson,
    required this.morePeople,
    required this.tabOf,
    required this.cardsCount,
    required this.searchMenu,
    required this.clearSearch,
    required this.menuNothingFound,
    required this.plansAndSubscription,
    required this.appearanceAndAbout,
    required this.themeSystem,
    required this.themeLight,
    required this.themeDark,
    required this.deleteMyAccount,
    required this.signOut,
    required this.gaugeCheap,
    required this.gaugeNormal,
    required this.gaugeExpensive,
    required this.gauge,
    required this.days,
    required this.remainingOf,
    required this.remaining,
    required this.undo,
    required this.before,
    required this.after,
    required this.compareLabel,
    required this.stepDone,
    required this.stepNow,
    required this.stepNext,
    required this.stepOf,
    required this.dismissTip,
    required this.back,
    required this.decrease,
    required this.increase,
    required this.target,
    required this.noData,
    required this.chartSummary,
    required this.chartOf,
    required this.yourPoints,
    required this.pointsCount,
    required this.pointsShort,
    required this.towardsLevel,
    required this.pointsToLevel,
    required this.spentEarned,
    required this.buy,
    required this.sell,
    required this.asset,
    required this.changeOf,
    required this.areaChart,
    required this.chartOfLabel,
    required this.total,
    required this.donutSummary,
    required this.flightLabel,
    required this.showBoardingQr,
    required this.itemOf,
    required this.nOfTotal,
    required this.imageOf,
    required this.previousThumbs,
    required this.nextThumbs,
    required this.notifications,
    required this.newCount,
    required this.newItem,
    required this.add,
    required this.newsCount,
    required this.totalClosed,
    required this.missing,
    required this.over,
    required this.shareOf,
    required this.confirmed,
    required this.holdToConfirm,
    required this.holdConfirmLabel,
    required this.slideToConfirm,
    required this.stateLoading,
    required this.stateDone,
    required this.stateFailed,
    required this.totalBalance,
    required this.closeCards,
    required this.openCards,
    required this.taskDone,
    required this.taskPending,
    required this.pickDay,
    required this.monthOpenCalendar,
    required this.authPartOf,
    required this.withEvents,
    required this.nowAt,
    required this.agoNow,
    required this.agoMinutes,
    required this.agoHours,
    required this.agoYesterday,
    required this.agoDays,
    required this.sending,
    required this.unavailable,
    required this.deviceNoResponse,
    required this.noPermission,
    required this.turnOn,
    required this.turnOff,
    required this.openDetails,
    required this.thermostatLabel,
    required this.thermostatCurrent,
    required this.thermostatOff,
    required this.thermostatHeating,
    required this.thermostatCooling,
    required this.thermostatIdle,
    required this.thermostatMode,
    required this.thermostatModeOff,
    required this.thermostatModeHeat,
    required this.thermostatModeCool,
    required this.thermostatModeAuto,
    required this.codeBackspace,
    required this.codeError,
    required this.codeDigits,
    required this.everyDay,
    required this.weekdaysOnly,
    required this.weekend,
    required this.weekdayPickerLabel,
    required this.weekdaysFull,
    required this.loadingEllipsis,
    required this.logbookEnd,
    required this.logbookEmpty,
    required this.logbookLabel,
    required this.stateBandsEmpty,
    required this.noReadings,
    required this.chartNoReadings,
    this.chartEmpty = 'Sem dados no período',
    required this.showAll,
    required this.chartLoading,
    required this.chartMin,
    required this.chartMax,
    required this.chartLast,
    required this.chartUntil,
    required this.emptyYet,
    required this.sortBy,
    required this.ascending,
    required this.descending,
    required this.searchIcon,
    required this.noIcon,
    required this.noIconFor,
    required this.moveUp,
    required this.moveDown,
    required this.duplicate,
    required this.delete,
    required this.enabled,
    required this.expand,
    required this.collapse,
    required this.dragToReorder,
    required this.dismiss,
    required this.micIdle,
    required this.micListening,
    required this.micProcessing,
    required this.micError,
    required this.micHold,
    required this.micRelease,
    required this.densityLabel,
    required this.densityCompact,
    required this.densityStandard,
    required this.densityComfortable,
    required this.lockMessage,
    required this.unlock,
    required this.usePin,
    required this.useBiometrics,
    required this.cameraLive,
    required this.cameraLoading,
    required this.cameraError,
    required this.cameraOffline,
    required this.agoSeconds,
    required this.agoDaysShort,
    required this.play,
    required this.pause,
    required this.previous,
    required this.nextTrack,
    required this.volume,
    required this.position,
    required this.nothingPlaying,
    required this.weatherMin,
    required this.weatherMax,
    required this.humidity,
    required this.wind,
    required this.weatherClear,
    required this.weatherClearNight,
    required this.weatherPartlyCloudy,
    required this.weatherCloudy,
    required this.weatherRain,
    required this.weatherStorm,
    required this.weatherSnow,
    required this.weatherFog,
    required this.weatherWind,
    required this.searching,
    required this.foundCount,
    required this.searchAgain,
    required this.dpadUp,
    required this.dpadDown,
    required this.dpadLeft,
    required this.dpadRight,
    required this.dpadOk,
    required this.dpadHome,
    required this.dpadMenu,
    required this.volumeUp,
    required this.volumeDown,
    required this.mute,
    required this.channelUp,
    required this.channelDown,
    required this.volumeShort,
    required this.channelShort,
    required this.unmute,
    required this.feelsLike,
    required this.rainChance,
    required this.agendaEmptyDay,
    required this.deviceRun,
    required this.holdToTalk,
    required this.localeSystemShort,
    required this.localeSystem,
    required this.unread,
    required this.colorCustom,
    required this.colorPickOther,
    required this.colorHue,
    required this.colorSaturation,
    required this.colorBrightness,
    required this.colorHex,
    required this.colorHexInvalid,
    required this.allDay,
    required this.ranking,
    required this.copy,
    required this.copied,
    required this.dangerZone,
    required this.hiddenValue,
    required this.showValues,
    required this.hideValues,
    required this.invalidAmount,
    required this.calculator,
    required this.toggleSign,
    required this.progressOf,
    required this.progressLeft,
    required this.progressOverBy,
    required this.progressToGo,
    required this.goalReached,
    required this.chatAction,
    required this.chatConfirmed,
    required this.chatCancelled,
    required this.chatFailed,
    required this.waitingElapsed,
    required this.estimateLabel,
    required this.removeItem,
    required this.useCustom,
    required this.enterQuantity,
    required this.invalidNumber,
    required this.notNegative,
    required this.mustBePositive,
    required this.invalidValue,
    required this.ratingOf,
    required this.starCount,
    required this.recommended,
    required this.included,
    required this.notIncluded,
    required this.attention,
    required this.quickActions,
    required this.image,
    required this.zoomHint,
    required this.tapToClose,
    required this.photoSource,
    required this.addRow,
    required this.removeRow,
    this.repeaterDetails = 'Detalhes',
    required this.editValue,
    required this.termsNotice,
    required this.termsOfUse,
    required this.privacyPolicy,
    required this.opensExternal,
    // v1.9 · movimento
    this.appearanceSystemColors = 'Cores do sistema',
    // v1.9 · transições
    this.celebrateGoal = 'Meta batida!',
    this.celebrateStreak = 'Sequência mantida!',
    this.celebrateFirstUse = 'Primeiro passo dado!',
    // v1.9 · paridade_app (os {n}, {total}, {label}… o componente troca)
    this.tourCount = '{n} de {total}',
    this.tourNext = 'Próximo',
    this.tourDone = 'Concluir',
    this.wizardNext = 'Avançar',
    this.newsDialogSubtitle = 'O que mudou desde a sua última visita',
    this.newsWatch = 'Ver vídeo',
    this.newsSeeAll = 'Ver todas as novidades',
    this.newsMore = _newsMorePt,
    this.wizardSubmit = 'Concluir',
    this.wizardReview = 'Revisão',
    this.wizardSaveLater = 'Salvar e continuar depois',
    this.wizardStep = 'Passo {n}: {title}',
    this.dateRangeLabel = 'Período',
    this.dateRangeFrom = 'De',
    this.dateRangeTo = 'Até',
    this.dateRangeShortcuts = 'Atalhos de período',
    this.dateRange7d = '7 dias',
    this.dateRangeMonth = 'Este mês',
    this.dateRangeLastMonth = 'Mês passado',
    this.otpLabel = 'Código de verificação',
    this.otpDigit = 'Dígito {n} de {total}',
    this.tagFieldHint = 'Digite e confirme no teclado',
    this.tagFieldChosen = '{label} escolhidas',
    this.auditTrailLabel = 'Histórico de alterações',
    this.auditTrailEmpty = 'vazio',
    this.auditTrailTo = 'para',
    this.personTeam = 'Equipe',
    this.whatsNewNew = 'novo',
    this.ganttLabel = 'Cronograma',
    this.ganttBar = '{label}, de {from} a {to}, {pct}% feito',
    this.splitList = 'Lista',
    this.splitEmpty = 'Escolha um item da lista.',
    // v1.9 · produto (SsNotificationCenter, SsAssistantView, SsCaptureHub)
    this.notifMarkAllRead = 'Marcar todas como lidas',
    this.notifMarkRead = 'Marcar como lida',
    this.notifArchive = 'Arquivar',
    this.notifArchived = 'Notificação arquivada',
    this.notifInbox = 'Caixa de entrada',
    this.notifArchivedTab = 'Arquivadas',
    this.notifUnarchive = 'Desarquivar',
    this.notifUnarchived = 'Notificação de volta à caixa de entrada',
    this.notifArchivedEmptyTitle = 'Nenhuma notificação arquivada',
    this.notifArchivedEmptyText = 'O que você arquivar fica aqui, fora da caixa de entrada.',
    this.notifEmptyTitle = 'Nenhuma notificação',
    this.notifEmptyText = 'Os avisos do app aparecem aqui.',
    this.notifUnread = 'não lida',
    this.notifEnd = 'Sem mais notificações',
    this.notifLevelInfo = 'Informação',
    this.notifLevelWarning = 'Aviso',
    this.notifLevelCritical = 'Crítico',
    this.notifMute = 'Silenciar',
    this.notifSwipeRead = 'Lida',
    this.notifUnreadCount = _v19NotifUnreadCount,
    this.assistantConversations = 'Conversas',
    this.assistantNew = 'Nova conversa',
    this.assistantDelete = 'Apagar conversa',
    this.assistantDeleteConfirm = 'Apagar esta conversa?',
    this.assistantDeleteText = 'As mensagens dela somem e não dá para desfazer.',
    this.assistantNoConversations = 'Nenhuma conversa ainda',
    this.assistantUntitled = 'Conversa',
    this.assistantCurrent = 'Aberta',
    this.assistantEmptyTitle = 'Como posso ajudar?',
    this.assistantFailed = 'Não deu para responder agora.',
    this.assistantShortcuts = 'Sugestões',
    this.assistantExhausted = 'Mensagens do mês esgotadas',
    this.assistantRemaining = _v19AssistantRemaining,
    this.captureCamera = 'Tirar foto',
    this.captureCameraHint = 'Use a câmera do aparelho',
    this.captureGallery = 'Da galeria',
    this.captureGalleryHint = 'Escolha uma foto já tirada',
    this.capturePaste = 'Colar texto',
    this.capturePasteHint = 'Cole o texto que você copiou',
    this.captureBarcode = 'Código de barras',
    this.captureBarcodeHint = 'Aponte para o código',
    this.captureFile = 'Enviar arquivo',
    this.captureFileHint = 'PDF, XML ou imagem',
    this.captureRecommended = 'Recomendado',
    this.captureUnavailable = 'Indisponível',
    // v1.9 · paridade web
    this.syncFailedCount = _syncFailedCountPt,
    this.syncedAt = _syncedAtPt,
    this.syncedOn = _syncedOnPt,
    this.syncNever = 'Nunca sincronizado',
    this.syncNow = 'Sincronizar agora',
    // v1.10.0: filtros, tarefa longa e árvore
    this.filters = 'Filtros',
    this.filtersActive = 'Filtros ativos',
    this.filterClear = 'Limpar filtros',
    this.filterShow = 'Mostrar resultados',
    this.jobQueued = 'Na fila',
    this.jobRunning = 'Rodando',
    this.jobDone = 'Concluído',
    this.jobFailed = 'Falhou',
    this.jobError = 'Algo deu errado.',
    this.jobResult = 'Abrir resultado',
    this.jobTotal = 'Total',
    this.jobStageDone = 'Concluída',
    this.jobStageFailed = 'Falhou',
    this.jobStageSkipped = 'Pulada',
    this.jobStageRunning = 'Rodando',
    this.jobStagePending = 'Pendente',
    this.treeLabel = 'Árvore',
    this.filterRemove = _v1100FilterRemovePt,
    this.filterButton = _v1100FilterButtonPt,
    this.filterShowResults = _v1100FilterShowResultsPt,
    this.treeCount = _v1100TreeCountPt,
    // v1.11.0: entrar com a Apple (SsAppleButton).
    this.appleContinue = 'Continuar com a Apple',
    this.appleSignIn = 'Entrar com a Apple',
    // v1.48.0: peças de conta.
    this.passwordChangeTitle = 'Trocar senha',
    this.passwordCreateTitle = 'Criar senha',
    this.passwordCreateHint = 'Sua conta entra pelo Google. Crie uma senha para entrar também com o e-mail.',
    this.passwordCurrent = 'Senha atual',
    this.passwordNew = 'Nova senha',
    this.passwordConfirm = 'Confirme a nova senha',
    this.passwordCurrentRequired = 'Digite a senha atual',
    this.passwordMismatch = 'As senhas não conferem',
    this.passwordSave = 'Salvar senha',
    this.passwordSaved = 'Senha salva.',
    this.logoutAnyway = 'Sair mesmo assim',
    this.logoutPendingMessage =
        'O que ainda não foi enviado ao servidor se perde. Com internet, sincronize antes de sair.',
    this.deleteAccountWord = 'EXCLUIR',
    this.deleteAccountConfirm = 'Excluir conta',
    this.passwordMinLength = _v1480PasswordMinLengthPt,
    this.logoutPendingTitle = _v1480LogoutPendingTitlePt,
    // v1.50.0: "Esqueci a senha" e escolher empresa.
    this.forgotTitle = 'Esqueci a senha',
    this.forgotIntro = 'Mandamos um link para o seu e-mail.',
    this.forgotEmail = 'E-mail',
    this.emailRequired = 'Informe o e-mail',
    this.emailInvalid = 'Confira o e-mail: falta o @ ou o domínio',
    this.forgotSend = 'Enviar link',
    this.forgotSentTitle = 'Confira seu e-mail',
    this.forgotPasteLink = 'Colar o link aqui no app',
    this.forgotResend = 'Reenviar',
    this.forgotResent = 'Link reenviado.',
    this.resetTitle = 'Senha nova',
    this.resetLink = 'Link do e-mail',
    this.resetLinkHelp = 'Copie o link "Redefinir minha senha" e cole aqui.',
    this.resetLinkRequired = 'Cole o link do e-mail',
    this.resetDone = 'Senha alterada. Entre com a senha nova.',
    this.companyChooseTitle = 'Escolha a empresa',
    this.companyNoneTitle = 'Nenhuma empresa',
    this.companyPickOther = 'Escolha outra empresa.',
    this.companyInvites = 'Convites',
    this.companyYours = 'Suas empresas',
    this.companyLastUsed = 'Última usada',
    this.companySearch = 'Buscar por nome ou CNPJ',
    this.companySearchEmpty = 'Nenhuma empresa com esse nome.',
    this.companyAccept = 'Aceitar',
    this.companyDecline = 'Recusar',
    this.companyJoin = 'Entrar com código',
    this.companyCreate = 'Criar empresa',
    this.companyCreateOther = 'Criar outra empresa',
    this.companyLogout = 'Sair da conta',
    this.companyJoinTitle = 'Entrar em outra empresa',
    this.companyJoinLinkTitle = 'Convite para entrar numa empresa',
    this.companyJoinMessage = 'Peça o código a quem gerencia a equipe. Você continua nas empresas em que já está.',
    this.companyJoinLinkMessage = 'Você abriu um link de convite. A empresa entra na conta em que você está conectado, sem sair das outras. Se o convite é para outra pessoa, toque em Cancelar.',
    this.companyJoinCode = 'Código do convite',
    this.companyJoinConfirm = 'Entrar',
    this.companyJoinRequired = 'Informe o código',
    this.companyCreateName = 'Nome da empresa',
    this.companyCreateHint = 'Ex.: Atacado Bom Preço',
    this.companyCreateMessage = 'Você será o dono. As empresas em que você já está continuam na sua lista.',
    this.companyCreateConfirm = 'Criar e entrar',
    this.companyCreateRequired = 'Informe o nome',
    this.forgotLinkValidity = _v1500ForgotLinkValidityPt,
    this.forgotSentMessage = _v1500ForgotSentMessagePt,
    this.companyEntering = _v1500CompanyEnteringPt,
    this.companyDeclined = _v1500CompanyDeclinedPt,
    this.companyNoneMessage = _v1500CompanyNoneMessagePt,
    this.companyNoneNext = _v1500CompanyNoneNextPt,
    // v1.51.0: sessões do app (SsSessionsView).
    this.sessionsHelp = 'Aparelhos com a sua conta aberta. Se não reconhece algum, encerre e troque a senha.',
    this.sessionsUnnamed = 'Aparelho sem nome',
    this.sessionsCurrent = 'este aparelho',
    this.sessionsRevoke = 'Encerrar',
    this.sessionsRevokeTitle = 'Encerrar esta sessão?',
    this.sessionsRevokeOthers = 'Encerrar as outras sessões',
    this.sessionsRevokeOthersTitle = 'Encerrar as outras sessões?',
    this.sessionsRevokeOthersMessage = 'Todos os outros aparelhos vão precisar entrar de novo. Este continua.',
    this.sessionsEmpty = 'Nenhuma sessão aberta',
    this.sessionsEmptyHint = 'Os aparelhos em que você entrar aparecem aqui.',
    this.sessionsLastUsed = _v1510SessionsLastUsedPt,
    this.sessionsSince = _v1510SessionsSincePt,
    this.sessionsRevokeMessage = _v1510SessionsRevokeMessagePt,
    // v1.97.0: texto curto do fim com erro do SsMorphButton(variant: SsMorphVariant.bar).
    this.failedShort = 'Não deu certo',
    // v1.102.0: rótulo fixo do SsLikeButton (o estado vai no toggled).
    this.likeLabel = 'Curtir',
    // v1.123.0: a linha que resume os avisos (SsAttentionLine) e a folha da lista.
    this.attentionCount = _v11230AttentionCountPt,
    this.attentionTitle = 'Pedem atenção',
    this.attentionOpenHint = 'Abre a lista de avisos',
  });

  /// Idioma destes textos (também o do calendário do [SsDateField]).
  final Locale locale;

  // Estados de carregamento e erro (SsAsyncBody, SsInlineAsync, SsErrorView, SsLoadMore)

  final String offlineError;
  final String genericError;
  final String retry;

  /// v1.115.0: o botão do aviso crítico na TV ([SsTvNotice]).
  final String tvAcknowledge;

  /// v1.115.0: a dica do Voltar no aviso crítico da TV ([SsTvNotice]): esconde sem dar ciência.
  final String tvBackHint;

  /// v1.118.0: o título padrão da confirmação na TV ([SsTvConfirm]), quando quem chama não manda.
  final String tvConfirmTitle;

  /// v1.118.0: a dica da confirmação na TV ([SsTvConfirm]): Voltar ou [s] segundos sem tecla cancelam.
  final String Function(int s) tvConfirmHint;

  /// v1.118.0: a dica do Voltar no aviso com botões na TV ([SsTvNotice] com actions): esconde sem responder.
  final String tvActionsHint;
  final String loading;
  final String loadingMore;
  final String loadMore;
  final String endOfList;
  final String loadFailed;
  final String Function(String pct) progressOver;

  // Menus e seleção

  final String moreOptions;
  final String checked;
  final String clearSelection;

  /// Palavra depois do número na barra de seleção.
  final String Function(int n) selectedCount;

  // Conversa (SsChat*)

  final String chatSending;
  final String chatSent;
  final String chatNotSent;

  /// v0.26: situação da mensagem numa conversa entre pessoas (✓✓).
  final String chatDelivered;
  final String chatRead;

  /// v0.27: menu lateral ([SsSideMenuHost]): nome do painel, botão da borda
  /// e a dica que aparece ao abrir o app.
  final String sideMenu;
  final String sideMenuOpen;
  final String sideMenuHint;

  /// v1.3: seção de Aparência ([SsAppearancePanel]).
  final String appearanceTheme;
  final String appearanceOled;
  final String appearanceOledHint;
  final String appearanceColors;

  /// A 1ª opção das cores: a cor da marca do app (o padrão).
  final String appearanceAppColor;

  /// v1.6 · ajuda no menu lateral ([SsHelpMenu]) e linha que abre fora do app ([SsSideMenuItem.external]).
  final String helpTitle;
  final String helpLearn;
  final String helpLearnNote;
  final String helpNews;
  final String helpNewsNote;
  final String Function(int n) helpNewsUnseen;
  final String opensOutside;

  /// v1.8 · cartão de conquista ([SsAchievementCard]): o nome lido antes do título, o selo e o "falta".
  final String achievementLabel;
  final String achievementEarned;
  final String achievementMissing;

  /// v1.9 · paridade_app: tour, assistente, período, código, etiquetas, histórico,
  /// pessoa, novidades, cronograma e lista + detalhe (pares do web). Os `{n}`,
  /// `{total}`, `{label}`… o componente troca.
  final String tourCount;
  final String tourNext;
  final String tourDone;
  final String wizardNext;

  // v1.16 · showSsNewsDialog (novidades depois de entrar).
  final String newsDialogSubtitle;
  final String newsWatch;
  final String newsSeeAll;
  final String Function(int n) newsMore;
  final String wizardSubmit;
  final String wizardReview;
  final String wizardSaveLater;
  final String wizardStep;
  final String dateRangeLabel;
  final String dateRangeFrom;
  final String dateRangeTo;
  final String dateRangeShortcuts;
  final String dateRange7d;
  final String dateRangeMonth;
  final String dateRangeLastMonth;
  final String otpLabel;
  final String otpDigit;
  final String tagFieldHint;
  final String tagFieldChosen;
  final String auditTrailLabel;
  final String auditTrailEmpty;
  final String auditTrailTo;
  final String personTeam;
  final String whatsNewNew;
  final String ganttLabel;
  final String ganttBar;
  final String splitList;
  final String splitEmpty;

  /// v0.28: nome do QR para o leitor de tela ([SsQrCard]) e as situações da faixa por dia ([SsDayStrip]).
  final String qrLabel;
  final String dayStripOk;
  final String dayStripWarn;
  final String dayStripBad;
  final String dayStripNone;
  final String chatThinking;
  final String chatHint;
  final String send;

  // Diálogos (showSsConfirm, showSsPrompt, ssRunBlocking, SsUnsavedGuard, showSsImageSource)

  final String confirm;
  final String cancel;
  final String save;
  final String name;

  /// Palavra a digitar em showSsConfirmIrreversible.
  final String irreversibleWord;
  final String Function(String word) typeToConfirm;
  final String pleaseWait;
  final String cancelling;
  final String discardTitle;
  final String discardMessage;
  final String discard;
  final String keepEditing;
  final String photo;
  final String takePhoto;
  final String opensCamera;
  final String chooseFromGallery;
  final String removePhoto;

  // Botões e busca

  final String done;
  final String nothingFound;
  final String search;
  final String clear;

  // Datas e calendário

  /// Nomes dos meses (janeiro primeiro), como título ("Outubro 2026").
  final List<String> months;

  /// Iniciais dos dias da semana, começando no domingo (cabeçalho da grade do mês).
  final List<String> weekdayInitials;

  /// Dias da semana abreviados, começando na segunda (DateTime.monday).
  final List<String> weekdaysShort;

  /// Dias da semana por extenso, começando na segunda.
  final List<String> weekdaysLong;

  /// Data curta: 06/10/2026 (en: 10/06/2026).
  final String Function(DateTime d) formatDate;

  /// Dia e mês: 06/10 (en: 10/06).
  final String Function(DateTime d) formatDayMonth;

  /// Molde da data por extenso ([longDate]): "segunda, 5 de outubro".
  final String Function(String weekday, int day, String month) longDatePattern;
  final String previousMonth;
  final String nextMonth;
  final String backToCurrentMonth;

  /// Acrescentado ao rótulo falado do dia de hoje.
  final String todaySuffix;
  final String Function(int n) markersCount;
  final String nothing;
  final String less;
  final String more;

  // Paleta de comandos (SsCommandPalette)

  final String close;
  final String commandHint;
  final String recent;
  final String Function(String query) nothingFoundFor;

  // Boas-vindas (SsOnboarding, SsChecklistCard)

  final String start;
  final String next;
  final String skip;
  final String Function(int page, int total) pageOf;
  final String firstSteps;

  /// "3 de 5".
  final String Function(int done, int total) countOf;
  final String allDone;

  // Planos e assinatura (SsPlansView, SsPlanCard, SsPlanCompareTable, SsPaywall, SsQuota)

  /// Nomes dos três níveis (grátis, pro, max).
  final List<String> planNames;
  final String yourPlan;
  final String monthly;
  final String yearly;
  final String Function(int pct) yearlySavings;
  final String comparePlans;
  final String restorePurchases;
  final String manageSubscription;
  final String confirmingSubscription;
  final String mostComplete;
  final String currentPlan;

  // Ofertas e login

  final String cheapestBadge;
  final String cheapest;
  final String Function(String price) wasPrice;
  final String signInWithGoogle;
  final String seePlans;
  final String notNow;
  final String paidPlanOnly;
  final String thisMonth;

  /// "2 de 3 este mês".
  final String Function(int used, int limit, String period) quotaUsed;
  final String Function(String text) limitReached;

  // Sincronização (SsSyncStatus, SsSyncDot)

  final String syncAllSaved;
  final String Function(int n) syncPending;
  final String syncSending;
  final String syncFailed;
  final String offline;
  final String Function(int n) syncOfflinePending;
  final String saved;
  final String waitingToSend;
  final String sendFailed;

  // Campos e validação (SsValidators, SsMoneyField, SsAmountKeypad, SsDateField, SsChoiceField, SsTimeField)

  final String requiredField;
  final String enterAmount;
  final String enterNumber;
  final String Function(int min, int max) numberRange;
  final String amount;
  final String backspaceHold;
  final String today;
  final String tomorrow;
  final String yesterday;
  final String otherDate;
  final String pickDate;

  /// v0.23: título do relógio do [showSsTimePicker].
  final String pickTime;

  /// v0.24: textos do [SsAiInsightCard] (par do Ss::AiInsightCardComponent).
  final String aiBadge;
  final String aiThinking;
  final String aiThinkingHint;
  final String aiApply;
  final String aiDismiss;
  final String aiSources;
  final String aiConfidence;
  final String time;
  final String clearDate;
  final String choose;
  final String noTime;
  final String clearTime;

  // Rede e listas (SsOfflineBanner, SsAvatar, SsAvatarStack)

  final String offlineBanner;
  final String backOnline;
  final String Function(String name, int n) unreadCount;
  final String addPerson;

  /// v1.90.0: o "+N" do `SsAvatarStack` no leitor de tela ("mais 2 pessoas").
  final String Function(int n) morePeople;

  // Navegação, kanban e menu (SsNavBar, SsKanban, SsMenuLayout)

  final String Function(String label, int index, int count) tabOf;
  final String Function(String title, int n) cardsCount;
  final String searchMenu;
  final String clearSearch;
  final String Function(String query) menuNothingFound;
  final String plansAndSubscription;
  final String appearanceAndAbout;
  final String themeSystem;
  final String themeLight;
  final String themeDark;
  final String deleteMyAccount;
  final String signOut;

  // Medidores e avisos (SsGauge, SsCountdownRing, showSsUndo)

  final String gaugeCheap;
  final String gaugeNormal;
  final String gaugeExpensive;
  final String gauge;
  final String days;
  final String Function(int left, int total, String unit) remainingOf;
  final String Function(String left, String unit) remaining;
  final String undo;

  // Comparação e linha do tempo (SsCompare, SsTimeline)

  final String before;
  final String after;
  final String Function(String a, String b) compareLabel;
  final String stepDone;
  final String stepNow;
  final String stepNext;
  final String Function(int step, int total) stepOf;

  // Diversos (SsTip, SsScreenHeader, SsStepper, SsLineChart)

  final String dismissTip;
  final String back;
  final String decrease;
  final String increase;
  final String target;
  final String noData;
  final String Function(String min, String max, String last) chartSummary;
  final String Function(String? name) chartOf;

  // Pontos e cotações (SsLevelCard, SsPriceBoard)

  final String yourPoints;
  final String Function(String n) pointsCount;

  /// Sufixo do número grande de pontos.
  final String pointsShort;
  final String Function(String level) towardsLevel;
  final String Function(String n, String level) pointsToLevel;
  final String Function(String title, String spent, int points) spentEarned;
  final String buy;
  final String sell;
  final String asset;
  final String Function(String pct) changeOf;

  // Gráficos v0.9 (SsAreaChart, SsExplodedDonut, SsFloatingBars)

  final String areaChart;
  final String Function(String name) chartOfLabel;
  final String total;
  final String Function(String total, String parts) donutSummary;

  // Cartões e mídia v0.9 (SsFlightCard, SsSnapCarousel, SsThumbRail)

  final String Function(String from, String to, int pct) flightLabel;
  final String showBoardingQr;
  final String Function(int i, int n) itemOf;

  /// "2 de 5" (contador falado).
  final String Function(int i, int n) nOfTotal;
  final String Function(int i, int n) imageOf;
  final String previousThumbs;
  final String nextThumbs;

  // Navegação v0.9 (SsBellDot, SsStepTopBar)

  final String notifications;
  final String Function(String label, int n) newCount;

  // Social v0.9 (SsPeoplePicker, SsStoryAvatar)

  final String newItem;
  final String add;
  final String Function(int n) newsCount;

  // Entradas v0.9 (SsSplitBar, SsHoldToConfirm, SsSlideToConfirm, SsMorphButton)

  final String totalClosed;
  final String missing;
  final String over;
  final String Function(String name) shareOf;
  final String confirmed;
  final String holdToConfirm;

  /// v1.88.0: rótulo padrão do botão de segurar no diálogo de confirmação (`showSsConfirm(hold: true)`).
  final String holdConfirmLabel;
  final String slideToConfirm;
  final String Function(String label) stateLoading;
  final String Function(String label) stateDone;
  final String Function(String label) stateFailed;

  // Cartões v0.9 (SsWalletCard, SsCardStack, SsPopProductCard, SsTaskCard)

  final String totalBalance;
  final String closeCards;
  final String Function(int n) openCards;
  final String taskDone;
  final String taskPending;

  // Agenda v0.9 (SsDateStrip, SsDayAgenda)

  final String pickDay;
  final String Function(String month) monthOpenCalendar;

  /// v0.22: "Parte da MinhaSuite" no painel da tela de entrada ([SsAuthLayout.folhinha] na parede).
  final String Function(String brand) authPartOf;
  final String withEvents;
  final String Function(String time) nowAt;

  // Tempo relativo (timeAgo)

  final String agoNow;
  final String Function(int n) agoMinutes;
  final String Function(int n) agoHours;
  final String agoYesterday;
  final String Function(int n) agoDays;

  // Controles da casa v0.10 (SsDeviceTile, SsThermostat, SsCodeKeypad, SsWeekdayPicker)

  final String sending;
  final String unavailable;
  final String deviceNoResponse;
  final String noPermission;
  final String turnOn;
  final String turnOff;
  final String openDetails;
  final String thermostatLabel;
  final String thermostatCurrent;
  final String thermostatOff;
  final String thermostatHeating;
  final String thermostatCooling;
  final String thermostatIdle;
  final String thermostatMode;
  final String thermostatModeOff;
  final String thermostatModeHeat;
  final String thermostatModeCool;
  final String thermostatModeAuto;
  final String codeBackspace;
  final String codeError;
  final String codeDigits;
  final String everyDay;
  final String weekdaysOnly;
  final String weekend;
  final String weekdayPickerLabel;

  /// Dias da semana por extenso para data completa, começando na segunda
  /// ("quarta-feira").
  final List<String> weekdaysFull;

  // Dados v0.10 (SsLogbook, SsStateBands, SsTimeChart, SsDataTable)

  final String loadingEllipsis;
  final String logbookEnd;
  final String logbookEmpty;
  final String logbookLabel;
  final String stateBandsEmpty;
  final String noReadings;
  final String chartNoReadings;

  /// v1.14.7: o vazio dos gráficos com tudo zero (SsBarChart, SsLineChart e as irmãs) quando o app não passa `empty:`.
  final String chartEmpty;
  final String showAll;
  final String chartLoading;
  final String chartMin;
  final String chartMax;
  final String chartLast;
  final String chartUntil;
  final String emptyYet;
  final String sortBy;
  final String ascending;
  final String descending;

  // Estrutura v0.10 (SsIconPicker, SsBlockList, SsCollapsible)

  final String searchIcon;
  final String noIcon;
  final String Function(String query) noIconFor;
  final String moveUp;
  final String moveDown;
  final String duplicate;
  final String delete;
  final String enabled;
  final String expand;
  final String collapse;
  final String dragToReorder;

  // Casa v0.10 (SsNoticeCard, SsMicButton, SsLockScreen, SsCameraTile, SsMediaPlayer, SsWeatherCard, SsScanRadar, SsDPad)

  final String dismiss;
  final String micIdle;
  final String micListening;
  final String micProcessing;
  final String micError;

  /// Microfone de segurar para falar (v0.10.3): parado e ouvindo.
  final String micHold;
  final String micRelease;

  /// Seletor de densidade (v0.11): rótulo e as três opções.
  final String densityLabel;
  final String densityCompact;
  final String densityStandard;
  final String densityComfortable;
  final String lockMessage;
  final String unlock;
  final String usePin;
  final String useBiometrics;
  final String cameraLive;
  final String cameraLoading;
  final String cameraError;
  final String cameraOffline;
  final String Function(int n) agoSeconds;
  final String Function(int n) agoDaysShort;
  final String play;
  final String pause;
  final String previous;
  final String nextTrack;
  final String volume;
  final String position;
  final String nothingPlaying;
  final String weatherMin;
  final String weatherMax;
  final String humidity;
  final String wind;
  final String weatherClear;
  final String weatherClearNight;
  final String weatherPartlyCloudy;
  final String weatherCloudy;
  final String weatherRain;
  final String weatherStorm;
  final String weatherSnow;
  final String weatherFog;
  final String weatherWind;
  final String searching;
  final String Function(int n) foundCount;
  final String searchAgain;
  final String dpadUp;
  final String dpadDown;
  final String dpadLeft;
  final String dpadRight;
  final String dpadOk;
  final String dpadHome;
  final String dpadMenu;
  final String volumeUp;
  final String volumeDown;
  final String mute;
  final String channelUp;
  final String channelDown;
  final String volumeShort;
  final String channelShort;

  /// Leitor de tela do botão de som quando está mudo (SsMediaPlayer).
  final String unmute;

  /// Sensação térmica (SsWeatherCard).
  final String feelsLike;

  /// Chance de chuva em % (SsWeatherCard).
  final String rainChance;

  /// Dia sem compromisso (SsAgendaList).
  final String agendaEmptyDay;

  /// Dica do tile que executa um comando (SsDeviceTile.onPress).
  final String deviceRun;

  /// Dica do botão de segurar para falar (SsCallAction.onHoldStart).
  final String holdToTalk;

  /// SsLocalePicker(systemOption:, segmented:): a opção do sistema, curta.
  final String localeSystemShort;

  /// SsLocalePicker(systemOption:): a opção sem idioma fixo.
  final String localeSystem;

  /// SsNoticeCard(unread:) para o leitor de tela.
  final String unread;

  /// SsColorPicker(free:): a ficha da cor livre.
  final String colorCustom;

  /// Título da folha de cor livre do SsColorPicker.
  final String colorPickOther;
  final String colorHue;
  final String colorSaturation;
  final String colorBrightness;
  final String colorHex;
  final String colorHexInvalid;

  /// Compromisso sem hora (SsAgendaList).
  final String allDay;

  /// Nome da lista ranqueada no leitor de tela (SsRankList, v0.12).
  final String ranking;

  /// Botão de copiar (SsCodeBlock).
  final String copy;

  /// Depois de copiar (SsCodeBlock).
  final String copied;

  /// Título padrão do SsDangerZone.
  final String dangerZone;

  /// Leitura do valor escondido pelo SsPrivacyScope (v0.15).
  final String hiddenValue;

  /// Botão do SsPrivacyToggle com os valores escondidos.
  final String showValues;

  /// Botão do SsPrivacyToggle com os valores à mostra.
  final String hideValues;

  /// Conta ou valor que não fecha no SsMoneyField(expression:).
  final String invalidAmount;

  /// Botão que abre o teclado com conta no SsMoneyField.
  final String calculator;

  /// Tecla ± do teclado de valor (SsMoneyField(signed:)).
  final String toggleSign;

  /// "R$ 720 de R$ 1.000" do SsProgressRow.
  final String Function(String value, String limit) progressOf;

  /// "Restam R$ 280" do SsProgressRow (limite).
  final String Function(String value) progressLeft;

  /// "R$ 120 acima" do SsProgressRow (estouro).
  final String Function(String value) progressOverBy;

  /// "Faltam R$ 280" do SsProgressRow (meta).
  final String Function(String value) progressToGo;

  /// Meta batida no SsProgressRow(kind: goal).
  final String goalReached;

  /// Sobrelinha do SsChatActionCard.
  final String chatAction;

  /// SsChatActionCard confirmado.
  final String chatConfirmed;

  /// SsChatActionCard cancelado.
  final String chatCancelled;

  /// SsChatActionCard que falhou.
  final String chatFailed;

  /// v0.15.2: tempo decorrido no [ssRunBlocking] (`showElapsedAfter:`): "12 s · ainda trabalhando, não feche o app".
  final String Function(int seconds) waitingElapsed;

  /// v0.16: tipo do [SsOfferCard] com `estimate: true` (montado por conta, não oferta de verdade).
  final String estimateLabel;

  /// v0.16: dica do ✕ do [SsInputChip]: "Remover Lisboa".
  final String Function(String label) removeItem;

  /// v0.16: linha do [showSsPicker] com `allowCustom`: "Usar “Feira do bairro”".
  final String Function(String text) useCustom;

  /// v0.16: [SsValidators.qty] vazio e obrigatório.
  final String enterQuantity;

  /// v0.16: [SsValidators.qty] com texto que não é número.
  final String invalidNumber;

  /// v0.16: [SsValidators.qty] negativo.
  final String notNegative;

  /// v0.16: [SsValidators.qty] com `allowZero: false` e zero ou menos.
  final String mustBePositive;

  /// v0.16: [SsValidators.moneyText] com texto que não é dinheiro.
  final String invalidValue;

  /// v0.16: [SsRating] para o leitor de tela: "Nota 4,5 de 5" (o `review_card.rating` da gem).
  final String Function(String value, int max) ratingOf;

  /// v0.16: cada estrela do [SsRating] editável: "3 estrelas".
  final String Function(int n) starCount;

  /// v0.16: fita da coluna recomendada do [SsCompareTable] (`compare_table.recommended`).
  final String recommended;

  /// v0.16: ✓ do [SsCompareTable] para o leitor de tela.
  final String included;

  /// v0.16: — do [SsCompareTable] para o leitor de tela.
  final String notIncluded;

  /// v0.16: [SsTimelineItem] com `alert: true` (conflito de horário) para o leitor de tela.
  final String attention;

  /// v0.18: nome do [SsSpeedDial] (o botão que abre as ações).
  final String quickActions;

  /// v0.19: nome lido da imagem do [showSsImageViewer] sem `semanticLabel`.
  final String image;

  /// v0.19: dica do [showSsImageViewer] (pinça e toque duplo ampliam).
  final String zoomHint;

  /// v0.19.1: dica do leitor de tela na tela cheia que fecha com um toque.
  final String tapToClose;

  /// v0.19.2: dica do crédito tocável do [SsPhotoCard] (abre a página da foto).
  final String photoSource;

  /// v0.20: botão de adicionar linha do [SsRepeater].
  final String addRow;

  /// v0.20: botão de tirar uma linha do [SsRepeater].
  final String removeRow;

  /// v1.2: o botão que abre os campos recolhidos da linha compacta do [SsRepeater]
  /// (`mobile: SsRepeaterMobile.compact`, células [SsRepeaterRole.detail]).
  final String repeaterDetails;

  /// v0.20: dica do [SsEditableValue] ("editar").
  final String editValue;

  /// v0.20: frase do [SsTermsNotice]; {terms} e {privacy} viram os links.
  final String termsNotice;

  /// v0.20: link dos termos no [SsTermsNotice].
  final String termsOfUse;

  /// v0.20: link da privacidade no [SsTermsNotice].
  final String privacyPolicy;

  /// v0.20: dica de link que sai do app ([SsTextLink] com external).
  final String opensExternal;

  // v1.9 · movimento
  /// Opção "Cores do sistema" (Material You) do [SsAppearancePanel].
  final String appearanceSystemColors;

  /// v1.9 · transições: o que o leitor de tela anuncia na comemoração ([SsCelebrate] com kind).
  final String celebrateGoal;
  final String celebrateStreak;
  final String celebrateFirstUse;
  // v1.9 · produto: central de notificações ([SsNotificationCenter]), assistente ([SsAssistantView]) e
  // formas de capturar ([SsCaptureHub]). Com valor padrão (pt) no construtor.
  final String notifMarkAllRead;
  final String notifMarkRead;
  final String notifArchive;
  final String notifArchived;
  // v1.14.2: a aba Arquivadas e o desarquivar da central.
  final String notifInbox;
  final String notifArchivedTab;
  final String notifUnarchive;
  final String notifUnarchived;
  final String notifArchivedEmptyTitle;
  final String notifArchivedEmptyText;
  final String notifEmptyTitle;
  final String notifEmptyText;
  final String notifUnread;
  final String notifEnd;
  final String notifLevelInfo;
  final String notifLevelWarning;
  final String notifLevelCritical;
  final String notifMute;

  /// v1.110.0: o rótulo curto do botão de marcar como lida no arrastar da central (`SsNotificationCenter(swipeActions: true)`).
  final String notifSwipeRead;
  final String Function(int n) notifUnreadCount;
  final String assistantConversations;
  final String assistantNew;
  final String assistantDelete;
  final String assistantDeleteConfirm;
  final String assistantDeleteText;
  final String assistantNoConversations;
  final String assistantUntitled;
  final String assistantCurrent;
  final String assistantEmptyTitle;
  final String assistantFailed;
  final String assistantShortcuts;
  final String assistantExhausted;
  final String Function(int n) assistantRemaining;
  final String captureCamera;
  final String captureCameraHint;
  final String captureGallery;
  final String captureGalleryHint;
  final String capturePaste;
  final String capturePasteHint;
  final String captureBarcode;
  final String captureBarcodeHint;
  final String captureFile;
  final String captureFileHint;
  final String captureRecommended;
  final String captureUnavailable;
  // v1.9 · paridade web (SsSyncStatus, SsSyncPanel)

  /// "2 com erro" (o SsSyncStatus em falha com `failedCount`).
  final String Function(int n) syncFailedCount;

  /// "Sincronizado às 14:32" (hoje).
  final String Function(String time) syncedAt;

  /// "Sincronizado em 12/11" (outro dia).
  final String Function(String date) syncedOn;
  final String syncNever;
  final String syncNow;

  // v1.10.0: filtros (SsFilterBar/SsFilterSheet), tarefa longa (SsJobProgress) e árvore (SsTreeView).
  final String filters;
  final String filtersActive;
  final String filterClear;
  final String filterShow;
  final String jobQueued;
  final String jobRunning;
  final String jobDone;
  final String jobFailed;
  final String jobError;
  final String jobResult;
  final String jobTotal;
  final String jobStageDone;
  final String jobStageFailed;
  final String jobStageSkipped;
  final String jobStageRunning;
  final String jobStagePending;
  final String treeLabel;
  final String Function(String filter, String value) filterRemove;
  final String Function(int n) filterButton;
  final String Function(int n) filterShowResults;
  final String Function(int n) treeCount;

  /// v1.11.0: "Continuar com a Apple" (o padrão do [SsAppleButton]).
  final String appleContinue;

  /// v1.11.0: "Entrar com a Apple" (`SsAppleButtonLabel.signIn`).
  final String appleSignIn;

  /// v1.48.0: folha de trocar/criar senha ([showSsChangePasswordSheet]).
  final String passwordChangeTitle;
  final String passwordCreateTitle;
  final String passwordCreateHint;
  final String passwordCurrent;
  final String passwordNew;
  final String passwordConfirm;
  final String passwordCurrentRequired;
  final String passwordMismatch;
  final String passwordSave;
  final String passwordSaved;

  /// v1.48.0: "Use pelo menos 8 caracteres" (a nova senha curta).
  final String Function(int n) passwordMinLength;

  /// v1.48.0: sair com itens sem enviar ([ssConfirmLogout]): título, texto padrão e o botão.
  final String Function(int n) logoutPendingTitle;
  final String logoutPendingMessage;
  final String logoutAnyway;

  /// v1.48.0: excluir conta ([showSsDeleteAccount]): a palavra que libera (EXCLUIR/DELETE/ELIMINAR; o
  /// [irreversibleWord] continua o padrão das outras ações irreversíveis) e o botão.
  final String deleteAccountWord;
  final String deleteAccountConfirm;

  /// v1.50.0: "Esqueci a senha" ([showSsForgotPassword]) e escolher empresa ([SsCompanyChooseScreen]).
  final String forgotTitle;
  final String forgotIntro;
  final String forgotEmail;
  final String emailRequired;
  final String emailInvalid;
  final String forgotSend;
  final String forgotSentTitle;
  final String forgotPasteLink;
  final String forgotResend;
  final String forgotResent;
  final String resetTitle;
  final String resetLink;
  final String resetLinkHelp;
  final String resetLinkRequired;
  final String resetDone;
  final String companyChooseTitle;
  final String companyNoneTitle;
  final String companyPickOther;
  final String companyInvites;
  final String companyYours;
  final String companyLastUsed;
  final String companySearch;
  final String companySearchEmpty;
  final String companyAccept;
  final String companyDecline;
  final String companyJoin;
  final String companyCreate;
  final String companyCreateOther;
  final String companyLogout;
  final String companyJoinTitle;
  final String companyJoinLinkTitle;
  final String companyJoinMessage;
  final String companyJoinLinkMessage;
  final String companyJoinCode;
  final String companyJoinConfirm;
  final String companyJoinRequired;
  final String companyCreateName;
  final String companyCreateHint;
  final String companyCreateMessage;
  final String companyCreateConfirm;
  final String companyCreateRequired;
  final String Function(Duration d) forgotLinkValidity;
  final String Function(String email) forgotSentMessage;
  final String Function(String company) companyEntering;
  final String Function(String company) companyDeclined;
  final String Function(bool canCreate) companyNoneMessage;
  final String Function(bool canCreate) companyNoneNext;

  /// v1.51.0: sessões do app ([SsSessionsView]): ajuda, aparelho sem nome, "último uso …", "desde …", o selo do
  /// atual, encerrar uma (botão, título e texto) e encerrar as outras, e o vazio.
  final String sessionsHelp;
  final String sessionsUnnamed;
  final String Function(String when) sessionsLastUsed;
  final String Function(String when) sessionsSince;
  final String sessionsCurrent;
  final String sessionsRevoke;
  final String sessionsRevokeTitle;
  final String Function(String device) sessionsRevokeMessage;

  /// v1.97.0: texto curto no botão vermelho do fim com erro do `SsMorphButton(variant: SsMorphVariant.bar)`
  /// ("Não deu certo"); o de sucesso é o [done] ("Pronto").
  final String failedShort;

  /// v1.102.0: rótulo padrão do [SsLikeButton] ("Curtir"). É fixo: marcado ou não, o estado vai no
  /// `toggled` da semântica, sem trocar para "Descurtir" (o leitor anunciaria em dobro).
  final String likeLabel;

  /// v1.123.0: o texto do [SsAttentionLine] com dois ou mais avisos ("3 coisas pedem atenção").
  final String Function(int n) attentionCount;

  /// v1.123.0: título da folha do [SsAttentionLine] ("Pedem atenção").
  final String attentionTitle;

  /// v1.123.0: o que o leitor de tela diz que a linha de avisos faz ("Abre a lista de avisos").
  final String attentionOpenHint;
  final String sessionsRevokeOthers;
  final String sessionsRevokeOthersTitle;
  final String sessionsRevokeOthersMessage;
  final String sessionsEmpty;
  final String sessionsEmptyHint;

  /// "Outubro 2026".
  String monthTitle(DateTime d) => '${months[d.month - 1]} ${d.year}';

  /// "segunda, 5 de outubro" (en: "Monday, October 5").
  String longDate(DateTime d) => longDatePattern(weekdaysLong[d.weekday - 1], d.day, months[d.month - 1]);

  /// Português (padrão).
  static final SsStrings pt = SsStrings(
    locale: const Locale('pt', 'BR'),
    offlineError: 'Sem conexão. Confira a internet e tente de novo.',
    genericError: 'Algo deu errado. Tente de novo.',
    retry: 'Tentar de novo',
    tvAcknowledge: 'Ciente',
    tvBackHint: 'Voltar esconde o aviso',
    tvConfirmTitle: 'Confirmar?',
    tvConfirmHint: (s) => 'Voltar ou $s s sem tecla cancelam',
    tvActionsHint: 'Voltar esconde sem responder',
    loading: 'Carregando',
    loadingMore: 'Carregando mais',
    loadMore: 'Carregar mais',
    endOfList: 'Fim da lista',
    loadFailed: 'Não deu para carregar.',
    progressOver: (pct) => '$pct, estourou',
    moreOptions: 'Mais opções',
    checked: 'marcado',
    clearSelection: 'Limpar seleção',
    selectedCount: (n) => n == 1 ? 'selecionado' : 'selecionados',
    chatSending: 'Enviando',
    chatSent: 'Enviada',
    chatNotSent: 'Não enviada',
    chatDelivered: 'Entregue',
    chatRead: 'Lida',
    sideMenu: 'Menu',
    sideMenuOpen: 'Abrir o menu',
    sideMenuHint: 'Arraste para abrir o menu',
    appearanceTheme: 'Tema',
    appearanceOled: 'Preto total',
    appearanceOledHint: 'Fundo preto puro no tema escuro (economiza bateria em tela OLED)',
    appearanceColors: 'Cores',
    appearanceAppColor: 'Cor do app',
    helpTitle: 'Ajuda',
    helpLearn: 'Aprenda',
    helpLearnNote: 'Videoaulas de cada tela',
    helpNews: 'Novidades',
    helpNewsNote: 'O que mudou no sistema',
    helpNewsUnseen: (n) => n == 1 ? '1 nova' : '$n novas',
    opensOutside: 'abre no navegador',
    achievementLabel: 'Conquista',
    achievementEarned: 'Conquistada',
    achievementMissing: 'Falta',
    qrLabel: 'QR Code',
    dayStripOk: 'No ar',
    dayStripWarn: 'Instável',
    dayStripBad: 'Fora',
    dayStripNone: 'Sem dado',
    chatThinking: 'Pensando',
    chatHint: 'Escreva uma mensagem',
    send: 'Enviar',
    confirm: 'Confirmar',
    cancel: 'Cancelar',
    save: 'Salvar',
    name: 'Nome',
    irreversibleWord: 'APAGAR',
    typeToConfirm: (word) => 'Digite $word para confirmar',
    pleaseWait: 'Um instante…',
    cancelling: 'Cancelando…',
    discardTitle: 'Descartar as alterações?',
    discardMessage: 'O que você mudou aqui ainda não foi salvo.',
    discard: 'Descartar',
    keepEditing: 'Continuar editando',
    photo: 'Foto',
    takePhoto: 'Tirar foto',
    opensCamera: 'Abre a câmera',
    chooseFromGallery: 'Escolher da galeria',
    removePhoto: 'Remover foto',
    done: 'Pronto',
    nothingFound: 'Nada encontrado',
    search: 'Buscar',
    clear: 'Limpar',
    months: const [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ],
    weekdayInitials: const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'],
    weekdaysShort: const ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
    weekdaysLong: const ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'],
    formatDate: (d) => '${two(d.day)}/${two(d.month)}/${d.year}',
    formatDayMonth: (d) => '${two(d.day)}/${two(d.month)}',
    longDatePattern: (weekday, day, month) => '$weekday, $day de ${month.toLowerCase()}',
    previousMonth: 'Mês anterior',
    nextMonth: 'Próximo mês',
    backToCurrentMonth: 'Voltar ao mês atual',
    todaySuffix: ', hoje',
    markersCount: (n) => ', $n marcador(es)',
    nothing: 'nada',
    less: 'menos',
    more: 'mais',
    close: 'Fechar',
    commandHint: 'Buscar ação ou tela',
    recent: 'Recentes',
    nothingFoundFor: (query) => 'Nada encontrado para “$query”',
    start: 'Começar',
    next: 'Continuar',
    skip: 'Pular',
    pageOf: (page, total) => 'Página $page de $total',
    firstSteps: 'Primeiros passos',
    countOf: (done, total) => '$done de $total',
    allDone: 'Tudo pronto!',
    planNames: const ['Grátis', 'Pro', 'Max'],
    yourPlan: 'SEU PLANO',
    monthly: 'Mensal',
    yearly: 'Anual',
    yearlySavings: (pct) => 'Anual · −$pct%',
    comparePlans: 'Comparar os planos',
    restorePurchases: 'Restaurar compras',
    manageSubscription: 'Gerenciar assinatura',
    confirmingSubscription: 'Confirmando sua assinatura…',
    mostComplete: 'Mais completo',
    currentPlan: 'Seu plano atual',
    cheapestBadge: 'MAIS BARATA',
    cheapest: 'mais barata',
    wasPrice: (price) => 'antes $price',
    signInWithGoogle: 'Entrar com Google',
    seePlans: 'Ver planos',
    notNow: 'Agora não',
    paidPlanOnly: 'Disponível em plano pago',
    thisMonth: 'este mês',
    quotaUsed: (used, limit, period) => '$used de $limit $period',
    limitReached: (text) => '$text, limite atingido',
    syncAllSaved: 'Tudo salvo',
    syncPending: (n) => n == 1 ? '1 a enviar' : '$n a enviar',
    syncSending: 'Enviando…',
    syncFailed: 'Falhou · Tentar de novo',
    offline: 'Sem conexão',
    syncOfflinePending: (n) => 'Sem conexão · $n a enviar',
    saved: 'Salvo',
    waitingToSend: 'Aguardando envio',
    sendFailed: 'Falhou ao enviar',
    requiredField: 'Campo obrigatório',
    enterAmount: 'Informe um valor',
    enterNumber: 'Informe um número',
    numberRange: (min, max) => 'Use um número de $min a $max',
    amount: 'Valor',
    backspaceHold: 'Apagar (segure para zerar)',
    today: 'Hoje',
    tomorrow: 'Amanhã',
    yesterday: 'Ontem',
    otherDate: 'Outra…',
    pickDate: 'Escolher data',
    pickTime: 'Escolher hora',
    aiBadge: 'IA',
    aiThinking: 'Analisando seus dados…',
    aiThinkingHint: 'Pode continuar usando a tela.',
    aiApply: 'Aplicar',
    aiDismiss: 'Ignorar',
    aiSources: 'De onde vem isso',
    aiConfidence: 'Confiança',
    time: 'Hora',
    clearDate: 'Limpar data',
    choose: 'Escolher',
    noTime: 'Sem horário',
    clearTime: 'Limpar horário',
    offlineBanner: 'Sem conexão — mostrando o que já foi baixado',
    backOnline: 'De volta online',
    unreadCount: (name, n) => '$name, $n não lidas',
    addPerson: 'Adicionar pessoa',
    morePeople: (n) => n == 1 ? 'mais 1 pessoa' : 'mais $n pessoas',
    tabOf: (label, index, count) => '$label, aba $index de $count',
    cardsCount: (title, n) => '$title, $n ${n == 1 ? 'card' : 'cards'}',
    searchMenu: 'Buscar no menu',
    clearSearch: 'Limpar busca',
    menuNothingFound: (query) => 'Nada encontrado para "$query".',
    plansAndSubscription: 'Planos e assinatura',
    appearanceAndAbout: 'Aparência e sobre',
    themeSystem: 'Sistema',
    themeLight: 'Claro',
    themeDark: 'Escuro',
    deleteMyAccount: 'Excluir minha conta',
    signOut: 'Sair',
    gaugeCheap: 'barato',
    gaugeNormal: 'normal',
    gaugeExpensive: 'caro',
    gauge: 'Medidor',
    days: 'dias',
    remainingOf: (left, total, unit) => 'Faltam $left de $total $unit',
    remaining: (left, unit) => 'Faltam $left $unit',
    undo: 'Desfazer',
    before: 'Antes',
    after: 'Depois',
    compareLabel: (a, b) => 'Comparar $a e $b',
    stepDone: 'feito',
    stepNow: 'agora',
    stepNext: 'a seguir',
    stepOf: (step, total) => 'Passo $step de $total',
    dismissTip: 'Dispensar dica',
    back: 'Voltar',
    decrease: 'Diminuir',
    increase: 'Aumentar',
    target: 'meta',
    noData: 'sem dados',
    chartSummary: (min, max, last) => 'mínimo $min, máximo $max, último $last',
    chartOf: (name) => name == null ? 'Gráfico' : 'Gráfico de $name',
    yourPoints: 'Seus pontos',
    pointsCount: (n) => '$n pontos',
    pointsShort: ' pts',
    towardsLevel: (level) => 'Rumo a $level',
    pointsToLevel: (n, level) => 'Faltam $n para $level',
    spentEarned: (title, spent, points) => '$title: gastou $spent, ganhou $points pontos',
    buy: 'Compra',
    sell: 'Venda',
    asset: 'ATIVO',
    changeOf: (pct) => ', variação $pct',
    areaChart: 'Gráfico de área',
    chartOfLabel: (name) => 'Gráfico de $name',
    total: 'Total',
    donutSummary: (total, parts) => 'Rosca: $total. $parts',
    flightLabel: (from, to, pct) => 'Voo de $from para $to, $pct% do trajeto',
    showBoardingQr: 'Mostrar QR do embarque',
    itemOf: (i, n) => 'Item $i de $n',
    nOfTotal: (i, n) => '$i de $n',
    imageOf: (i, n) => 'Imagem $i de $n',
    previousThumbs: 'Miniaturas anteriores',
    nextThumbs: 'Próximas miniaturas',
    notifications: 'Notificações',
    newCount: (label, n) => '$label: $n nova${n == 1 ? '' : 's'}',
    newItem: 'Novo',
    add: 'Adicionar',
    newsCount: (n) => ', $n ${n == 1 ? 'novidade' : 'novidades'}',
    totalClosed: 'Fechou o total',
    missing: 'Falta',
    over: 'Passou',
    shareOf: (name) => 'Parte de $name',
    confirmed: 'Confirmado',
    holdToConfirm: 'segure para confirmar',
    holdConfirmLabel: 'Segure para confirmar',
    slideToConfirm: 'arraste até o fim para confirmar',
    stateLoading: (label) => '$label: carregando',
    stateDone: (label) => '$label: concluído',
    stateFailed: (label) => '$label: falhou',
    totalBalance: 'Saldo total',
    closeCards: 'Fechar cartões',
    openCards: (n) => 'Abrir $n cartões',
    taskDone: 'Feito',
    taskPending: 'Pendente',
    pickDay: 'Escolher dia',
    monthOpenCalendar: (month) => 'Mês: $month. Abrir calendário',
    authPartOf: (brand) => 'Parte da $brand',
    withEvents: ', com eventos',
    nowAt: (time) => 'Agora, $time',
    agoNow: 'agora',
    agoMinutes: (n) => 'há $n\u00A0min',
    agoHours: (n) => 'há $n\u00A0h',
    agoYesterday: 'ontem',
    agoDays: (n) => 'há $n\u00A0dias',
    sending: 'Enviando…',
    unavailable: 'Indisponível',
    deviceNoResponse: 'Não respondeu',
    noPermission: 'Sem permissão',
    turnOn: 'Ligar',
    turnOff: 'Desligar',
    openDetails: 'Abrir detalhes',
    thermostatLabel: 'Temperatura',
    thermostatCurrent: 'Agora',
    thermostatOff: 'Desligado',
    thermostatHeating: 'Aquecendo',
    thermostatCooling: 'Resfriando',
    thermostatIdle: 'No alvo',
    thermostatMode: 'Modo',
    thermostatModeOff: 'Desligado',
    thermostatModeHeat: 'Aquecer',
    thermostatModeCool: 'Resfriar',
    thermostatModeAuto: 'Auto',
    codeBackspace: 'Apagar',
    codeError: 'Código incorreto',
    codeDigits: 'Dígitos digitados',
    everyDay: 'Todos os dias',
    weekdaysOnly: 'Dias úteis',
    weekend: 'Fim de semana',
    weekdayPickerLabel: 'Dias da semana',
    weekdaysFull: const [
      'segunda-feira',
      'terça-feira',
      'quarta-feira',
      'quinta-feira',
      'sexta-feira',
      'sábado',
      'domingo',
    ],
    loadingEllipsis: 'Carregando…',
    logbookEnd: 'Início do registro',
    logbookEmpty: 'Nada registrado ainda',
    logbookLabel: 'Registro de eventos',
    stateBandsEmpty: 'Nenhuma mudança neste período',
    noReadings: 'sem leituras',
    chartNoReadings: 'Sem leituras neste período',
    chartEmpty: 'Sem dados no período',
    showAll: 'Ver tudo',
    chartLoading: 'Carregando gráfico',
    chartMin: 'mínimo',
    chartMax: 'máximo',
    chartLast: 'último',
    chartUntil: 'a',
    emptyYet: 'Nada por aqui ainda.',
    sortBy: 'Ordenar por',
    ascending: 'crescente',
    descending: 'decrescente',
    searchIcon: 'Buscar ícone',
    noIcon: 'Sem ícone',
    noIconFor: (query) => 'Nenhum ícone com “$query”',
    moveUp: 'Mover para cima',
    moveDown: 'Mover para baixo',
    duplicate: 'Duplicar',
    delete: 'Excluir',
    enabled: 'Ativo',
    expand: 'Expandir',
    collapse: 'Recolher',
    dragToReorder: 'Arrastar para reordenar',
    dismiss: 'Dispensar',
    micIdle: 'Falar',
    micListening: 'Ouvindo, toque para parar',
    micProcessing: 'Processando',
    micError: 'Erro no microfone, toque para tentar de novo',
    micHold: 'Segure para falar',
    micRelease: 'Ouvindo, solte para enviar',
    densityLabel: 'Densidade',
    densityCompact: 'Compacta',
    densityStandard: 'Padrão',
    densityComfortable: 'Confortável',
    lockMessage: 'O app está bloqueado',
    unlock: 'Desbloquear',
    usePin: 'Usar PIN',
    useBiometrics: 'Usar biometria',
    cameraLive: 'AO VIVO',
    cameraLoading: 'Carregando imagem',
    cameraError: 'Não deu para carregar a imagem',
    cameraOffline: 'Câmera offline',
    agoSeconds: (n) => 'há $n\u00A0s',
    agoDaysShort: (n) => 'há $n\u00A0d',
    play: 'Tocar',
    pause: 'Pausar',
    previous: 'Anterior',
    nextTrack: 'Próxima',
    volume: 'Volume',
    position: 'Posição',
    nothingPlaying: 'Nada tocando',
    weatherMin: 'Mín',
    weatherMax: 'Máx',
    humidity: 'Umidade',
    wind: 'Vento',
    weatherClear: 'Céu limpo',
    weatherClearNight: 'Noite limpa',
    weatherPartlyCloudy: 'Parcialmente nublado',
    weatherCloudy: 'Nublado',
    weatherRain: 'Chuva',
    weatherStorm: 'Tempestade',
    weatherSnow: 'Neve',
    weatherFog: 'Neblina',
    weatherWind: 'Ventania',
    searching: 'Procurando…',
    foundCount: (n) => n == 1 ? '1 encontrado' : '$n encontrados',
    searchAgain: 'Procurar de novo',
    dpadUp: 'Cima',
    dpadDown: 'Baixo',
    dpadLeft: 'Esquerda',
    dpadRight: 'Direita',
    dpadOk: 'OK',
    dpadHome: 'Início',
    dpadMenu: 'Menu',
    volumeUp: 'Aumentar volume',
    volumeDown: 'Diminuir volume',
    mute: 'Sem som',
    channelUp: 'Próximo canal',
    channelDown: 'Canal anterior',
    volumeShort: 'VOL',
    channelShort: 'CH',
    unmute: 'Ativar som',
    feelsLike: 'Sensação',
    rainChance: 'Chance de chuva',
    agendaEmptyDay: 'Nada neste dia',
    deviceRun: 'Acionar',
    holdToTalk: 'segure para falar',
    localeSystemShort: 'Auto',
    localeSystem: 'Seguir o sistema',
    unread: 'Não lido',
    colorCustom: 'Personalizada',
    colorPickOther: 'Escolher outra cor',
    colorHue: 'Matiz',
    colorSaturation: 'Saturação',
    colorBrightness: 'Brilho',
    colorHex: 'Código hex',
    colorHexInvalid: 'Use o formato #RRGGBB',
    allDay: 'Dia todo',
    ranking: 'Ranking',
    copy: 'Copiar',
    copied: 'Copiado',
    dangerZone: 'Zona de perigo',
    hiddenValue: 'Valor oculto',
    showValues: 'Mostrar valores',
    hideValues: 'Esconder valores',
    invalidAmount: 'Conta ou valor inválido',
    calculator: 'Calculadora',
    toggleSign: 'Trocar o sinal',
    progressOf: (value, limit) => '$value de $limit',
    progressLeft: (value) => 'Restam $value',
    progressOverBy: (value) => '$value acima',
    progressToGo: (value) => 'Faltam $value',
    goalReached: 'Meta batida',
    chatAction: 'Ação proposta',
    chatConfirmed: 'Feito',
    chatCancelled: 'Cancelado',
    chatFailed: 'Não deu certo',
    waitingElapsed: (s) => '$s s · ainda trabalhando, não feche o app',
    estimateLabel: 'Estimativa',
    removeItem: (label) => 'Remover $label',
    useCustom: (text) => 'Usar “$text”',
    enterQuantity: 'Informe a quantidade',
    invalidNumber: 'Número inválido',
    notNegative: 'Não pode ser negativo',
    mustBePositive: 'Precisa ser maior que zero',
    invalidValue: 'Valor inválido',
    ratingOf: (value, max) => 'Nota $value de $max',
    starCount: (n) => n == 1 ? '1 estrela' : '$n estrelas',
    recommended: 'Recomendado',
    included: 'Incluído',
    notIncluded: 'Não incluído',
    attention: 'Atenção',
    quickActions: 'Ações rápidas',
    image: 'Imagem',
    zoomHint: 'Toque duas vezes ou use dois dedos para ampliar',
    tapToClose: 'Toque para fechar',
    photoSource: 'Abrir a página da foto',
    addRow: 'Adicionar',
    removeRow: 'Remover linha',
    repeaterDetails: 'Detalhes',
    editValue: 'Editar',
    termsNotice: 'Ao continuar, você concorda com os {terms} e a {privacy}.',
    termsOfUse: 'Termos de uso',
    privacyPolicy: 'Política de privacidade',
    opensExternal: 'abre fora do app',
    // v1.9 · movimento
    appearanceSystemColors: 'Cores do sistema',
    // v1.9 · transições
    celebrateGoal: 'Meta batida!',
    celebrateStreak: 'Sequência mantida!',
    celebrateFirstUse: 'Primeiro passo dado!',
    // v1.9 · paridade_app
    tourCount: '{n} de {total}',
    tourNext: 'Próximo',
    tourDone: 'Concluir',
    wizardNext: 'Avançar',
    newsDialogSubtitle: 'O que mudou desde a sua última visita',
    newsWatch: 'Ver vídeo',
    newsSeeAll: 'Ver todas as novidades',
    newsMore: _newsMorePt,
    wizardSubmit: 'Concluir',
    wizardReview: 'Revisão',
    wizardSaveLater: 'Salvar e continuar depois',
    wizardStep: 'Passo {n}: {title}',
    dateRangeLabel: 'Período',
    dateRangeFrom: 'De',
    dateRangeTo: 'Até',
    dateRangeShortcuts: 'Atalhos de período',
    dateRange7d: '7 dias',
    dateRangeMonth: 'Este mês',
    dateRangeLastMonth: 'Mês passado',
    otpLabel: 'Código de verificação',
    otpDigit: 'Dígito {n} de {total}',
    tagFieldHint: 'Digite e confirme no teclado',
    tagFieldChosen: '{label} escolhidas',
    auditTrailLabel: 'Histórico de alterações',
    auditTrailEmpty: 'vazio',
    auditTrailTo: 'para',
    personTeam: 'Equipe',
    whatsNewNew: 'novo',
    ganttLabel: 'Cronograma',
    ganttBar: '{label}, de {from} a {to}, {pct}% feito',
    splitList: 'Lista',
    splitEmpty: 'Escolha um item da lista.',
    // v1.9 · produto
    notifMarkAllRead: 'Marcar todas como lidas',
    notifMarkRead: 'Marcar como lida',
    notifArchive: 'Arquivar',
    notifArchived: 'Notificação arquivada',
    notifInbox: 'Caixa de entrada',
    notifArchivedTab: 'Arquivadas',
    notifUnarchive: 'Desarquivar',
    notifUnarchived: 'Notificação de volta à caixa de entrada',
    notifArchivedEmptyTitle: 'Nenhuma notificação arquivada',
    notifArchivedEmptyText: 'O que você arquivar fica aqui, fora da caixa de entrada.',
    notifEmptyTitle: 'Nenhuma notificação',
    notifEmptyText: 'Os avisos do app aparecem aqui.',
    notifUnread: 'não lida',
    notifEnd: 'Sem mais notificações',
    notifLevelInfo: 'Informação',
    notifLevelWarning: 'Aviso',
    notifLevelCritical: 'Crítico',
    notifMute: 'Silenciar',
    notifSwipeRead: 'Lida',
    notifUnreadCount: (n) => n == 1 ? '1 não lida' : '$n não lidas',
    assistantConversations: 'Conversas',
    assistantNew: 'Nova conversa',
    assistantDelete: 'Apagar conversa',
    assistantDeleteConfirm: 'Apagar esta conversa?',
    assistantDeleteText: 'As mensagens dela somem e não dá para desfazer.',
    assistantNoConversations: 'Nenhuma conversa ainda',
    assistantUntitled: 'Conversa',
    assistantCurrent: 'Aberta',
    assistantEmptyTitle: 'Como posso ajudar?',
    assistantFailed: 'Não deu para responder agora.',
    assistantShortcuts: 'Sugestões',
    assistantExhausted: 'Mensagens do mês esgotadas',
    assistantRemaining: (n) => n == 1 ? '1 mensagem restante' : '$n mensagens restantes',
    captureCamera: 'Tirar foto',
    captureCameraHint: 'Use a câmera do aparelho',
    captureGallery: 'Da galeria',
    captureGalleryHint: 'Escolha uma foto já tirada',
    capturePaste: 'Colar texto',
    capturePasteHint: 'Cole o texto que você copiou',
    captureBarcode: 'Código de barras',
    captureBarcodeHint: 'Aponte para o código',
    captureFile: 'Enviar arquivo',
    captureFileHint: 'PDF, XML ou imagem',
    captureRecommended: 'Recomendado',
    captureUnavailable: 'Indisponível',
    // v1.9 · paridade web
    syncFailedCount: _syncFailedCountPt,
    syncedAt: _syncedAtPt,
    syncedOn: _syncedOnPt,
    syncNever: 'Nunca sincronizado',
    syncNow: 'Sincronizar agora',
    // v1.10.0
    filters: 'Filtros',
    filtersActive: 'Filtros ativos',
    filterClear: 'Limpar filtros',
    filterShow: 'Mostrar resultados',
    jobQueued: 'Na fila',
    jobRunning: 'Rodando',
    jobDone: 'Concluído',
    jobFailed: 'Falhou',
    jobError: 'Algo deu errado.',
    jobResult: 'Abrir resultado',
    jobTotal: 'Total',
    jobStageDone: 'Concluída',
    jobStageFailed: 'Falhou',
    jobStageSkipped: 'Pulada',
    jobStageRunning: 'Rodando',
    jobStagePending: 'Pendente',
    treeLabel: 'Árvore',
    filterRemove: _v1100FilterRemovePt,
    filterButton: _v1100FilterButtonPt,
    filterShowResults: _v1100FilterShowResultsPt,
    treeCount: _v1100TreeCountPt,
    appleContinue: 'Continuar com a Apple',
    appleSignIn: 'Entrar com a Apple',
    // v1.48.0: peças de conta (showSsChangePasswordSheet, ssConfirmLogout, showSsDeleteAccount).
    passwordChangeTitle: 'Trocar senha',
    passwordCreateTitle: 'Criar senha',
    passwordCreateHint: 'Sua conta entra pelo Google. Crie uma senha para entrar também com o e-mail.',
    passwordCurrent: 'Senha atual',
    passwordNew: 'Nova senha',
    passwordConfirm: 'Confirme a nova senha',
    passwordCurrentRequired: 'Digite a senha atual',
    passwordMismatch: 'As senhas não conferem',
    passwordSave: 'Salvar senha',
    passwordSaved: 'Senha salva.',
    logoutAnyway: 'Sair mesmo assim',
    logoutPendingMessage: 'O que ainda não foi enviado ao servidor se perde. Com internet, sincronize antes de sair.',
    deleteAccountWord: 'EXCLUIR',
    deleteAccountConfirm: 'Excluir conta',
    passwordMinLength: _v1480PasswordMinLengthPt,
    logoutPendingTitle: _v1480LogoutPendingTitlePt,
    // v1.50.0: "Esqueci a senha" e escolher empresa.
    forgotTitle: 'Esqueci a senha',
    forgotIntro: 'Mandamos um link para o seu e-mail.',
    forgotEmail: 'E-mail',
    emailRequired: 'Informe o e-mail',
    emailInvalid: 'Confira o e-mail: falta o @ ou o domínio',
    forgotSend: 'Enviar link',
    forgotSentTitle: 'Confira seu e-mail',
    forgotPasteLink: 'Colar o link aqui no app',
    forgotResend: 'Reenviar',
    forgotResent: 'Link reenviado.',
    resetTitle: 'Senha nova',
    resetLink: 'Link do e-mail',
    resetLinkHelp: 'Copie o link "Redefinir minha senha" e cole aqui.',
    resetLinkRequired: 'Cole o link do e-mail',
    resetDone: 'Senha alterada. Entre com a senha nova.',
    companyChooseTitle: 'Escolha a empresa',
    companyNoneTitle: 'Nenhuma empresa',
    companyPickOther: 'Escolha outra empresa.',
    companyInvites: 'Convites',
    companyYours: 'Suas empresas',
    companyLastUsed: 'Última usada',
    companySearch: 'Buscar por nome ou CNPJ',
    companySearchEmpty: 'Nenhuma empresa com esse nome.',
    companyAccept: 'Aceitar',
    companyDecline: 'Recusar',
    companyJoin: 'Entrar com código',
    companyCreate: 'Criar empresa',
    companyCreateOther: 'Criar outra empresa',
    companyLogout: 'Sair da conta',
    companyJoinTitle: 'Entrar em outra empresa',
    companyJoinLinkTitle: 'Convite para entrar numa empresa',
    companyJoinMessage: 'Peça o código a quem gerencia a equipe. Você continua nas empresas em que já está.',
    companyJoinLinkMessage: 'Você abriu um link de convite. A empresa entra na conta em que você está conectado, sem sair das outras. Se o convite é para outra pessoa, toque em Cancelar.',
    companyJoinCode: 'Código do convite',
    companyJoinConfirm: 'Entrar',
    companyJoinRequired: 'Informe o código',
    companyCreateName: 'Nome da empresa',
    companyCreateHint: 'Ex.: Atacado Bom Preço',
    companyCreateMessage: 'Você será o dono. As empresas em que você já está continuam na sua lista.',
    companyCreateConfirm: 'Criar e entrar',
    companyCreateRequired: 'Informe o nome',
    forgotLinkValidity: _v1500ForgotLinkValidityPt,
    forgotSentMessage: _v1500ForgotSentMessagePt,
    companyEntering: _v1500CompanyEnteringPt,
    companyDeclined: _v1500CompanyDeclinedPt,
    companyNoneMessage: _v1500CompanyNoneMessagePt,
    companyNoneNext: _v1500CompanyNoneNextPt,
    // v1.51.0: sessões do app (SsSessionsView).
    sessionsHelp: 'Aparelhos com a sua conta aberta. Se não reconhece algum, encerre e troque a senha.',
    sessionsUnnamed: 'Aparelho sem nome',
    sessionsCurrent: 'este aparelho',
    sessionsRevoke: 'Encerrar',
    sessionsRevokeTitle: 'Encerrar esta sessão?',
    sessionsRevokeOthers: 'Encerrar as outras sessões',
    sessionsRevokeOthersTitle: 'Encerrar as outras sessões?',
    sessionsRevokeOthersMessage: 'Todos os outros aparelhos vão precisar entrar de novo. Este continua.',
    sessionsEmpty: 'Nenhuma sessão aberta',
    sessionsEmptyHint: 'Os aparelhos em que você entrar aparecem aqui.',
    sessionsLastUsed: _v1510SessionsLastUsedPt,
    sessionsSince: _v1510SessionsSincePt,
    sessionsRevokeMessage: _v1510SessionsRevokeMessagePt,
  );

  /// Inglês.
  static final SsStrings en = SsStrings(
    locale: const Locale('en'),
    offlineError: 'No connection. Check your internet and try again.',
    genericError: 'Something went wrong. Try again.',
    retry: 'Try again',
    tvAcknowledge: 'Got it',
    tvBackHint: 'Back hides this alert',
    tvConfirmTitle: 'Confirm?',
    tvConfirmHint: (s) => 'Back or $s s without a key cancels',
    tvActionsHint: 'Back hides without answering',
    loading: 'Loading',
    loadingMore: 'Loading more',
    loadMore: 'Load more',
    endOfList: 'End of list',
    loadFailed: "Couldn't load.",
    progressOver: (pct) => '$pct, over',
    moreOptions: 'More options',
    checked: 'checked',
    clearSelection: 'Clear selection',
    selectedCount: (n) => 'selected',
    chatSending: 'Sending',
    chatSent: 'Sent',
    chatNotSent: 'Not sent',
    chatDelivered: 'Delivered',
    chatRead: 'Read',
    sideMenu: 'Menu',
    sideMenuOpen: 'Open the menu',
    sideMenuHint: 'Swipe to open the menu',
    appearanceTheme: 'Theme',
    appearanceOled: 'True black',
    appearanceOledHint: 'Pure black background in the dark theme (saves battery on OLED screens)',
    appearanceColors: 'Colors',
    appearanceAppColor: 'App color',
    helpTitle: 'Help',
    helpLearn: 'Learn',
    helpLearnNote: 'Video lessons for each screen',
    helpNews: "What's new",
    helpNewsNote: 'What changed in the app',
    helpNewsUnseen: (n) => '$n new',
    opensOutside: 'opens in the browser',
    achievementLabel: 'Achievement',
    achievementEarned: 'Earned',
    achievementMissing: 'To go',
    qrLabel: 'QR code',
    dayStripOk: 'Up',
    dayStripWarn: 'Unstable',
    dayStripBad: 'Down',
    dayStripNone: 'No data',
    chatThinking: 'Thinking',
    chatHint: 'Write a message',
    send: 'Send',
    confirm: 'Confirm',
    cancel: 'Cancel',
    save: 'Save',
    name: 'Name',
    irreversibleWord: 'DELETE',
    typeToConfirm: (word) => 'Type $word to confirm',
    pleaseWait: 'One moment…',
    cancelling: 'Cancelling…',
    discardTitle: 'Discard changes?',
    discardMessage: "Your changes here haven't been saved.",
    discard: 'Discard',
    keepEditing: 'Keep editing',
    photo: 'Photo',
    takePhoto: 'Take photo',
    opensCamera: 'Opens the camera',
    chooseFromGallery: 'Choose from gallery',
    removePhoto: 'Remove photo',
    done: 'Done',
    nothingFound: 'Nothing found',
    search: 'Search',
    clear: 'Clear',
    months: const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ],
    weekdayInitials: const ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
    weekdaysShort: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    weekdaysLong: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
    formatDate: (d) => '${two(d.month)}/${two(d.day)}/${d.year}',
    formatDayMonth: (d) => '${two(d.month)}/${two(d.day)}',
    longDatePattern: (weekday, day, month) => '$weekday, $month $day',
    previousMonth: 'Previous month',
    nextMonth: 'Next month',
    backToCurrentMonth: 'Back to current month',
    todaySuffix: ', today',
    markersCount: (n) => ', $n marker(s)',
    nothing: 'nothing',
    less: 'less',
    more: 'more',
    close: 'Close',
    commandHint: 'Search actions or screens',
    recent: 'Recent',
    nothingFoundFor: (query) => 'Nothing found for “$query”',
    start: 'Get started',
    next: 'Continue',
    skip: 'Skip',
    pageOf: (page, total) => 'Page $page of $total',
    firstSteps: 'First steps',
    countOf: (done, total) => '$done of $total',
    allDone: 'All done!',
    planNames: const ['Free', 'Pro', 'Max'],
    yourPlan: 'YOUR PLAN',
    monthly: 'Monthly',
    yearly: 'Yearly',
    yearlySavings: (pct) => 'Yearly · −$pct%',
    comparePlans: 'Compare plans',
    restorePurchases: 'Restore purchases',
    manageSubscription: 'Manage subscription',
    confirmingSubscription: 'Confirming your subscription…',
    mostComplete: 'Most complete',
    currentPlan: 'Your current plan',
    cheapestBadge: 'CHEAPEST',
    cheapest: 'cheapest',
    wasPrice: (price) => 'was $price',
    signInWithGoogle: 'Sign in with Google',
    seePlans: 'See plans',
    notNow: 'Not now',
    paidPlanOnly: 'Available on paid plans',
    thisMonth: 'this month',
    quotaUsed: (used, limit, period) => '$used of $limit $period',
    limitReached: (text) => '$text, limit reached',
    syncAllSaved: 'All saved',
    syncPending: (n) => '$n to send',
    syncSending: 'Sending…',
    syncFailed: 'Failed · Try again',
    offline: 'No connection',
    syncOfflinePending: (n) => 'No connection · $n to send',
    saved: 'Saved',
    waitingToSend: 'Waiting to send',
    sendFailed: 'Failed to send',
    requiredField: 'Required field',
    enterAmount: 'Enter an amount',
    enterNumber: 'Enter a number',
    numberRange: (min, max) => 'Use a number from $min to $max',
    amount: 'Amount',
    backspaceHold: 'Delete (hold to clear)',
    today: 'Today',
    tomorrow: 'Tomorrow',
    yesterday: 'Yesterday',
    otherDate: 'Other…',
    pickDate: 'Pick a date',
    pickTime: 'Pick a time',
    aiBadge: 'AI',
    aiThinking: 'Analyzing your data…',
    aiThinkingHint: 'You can keep using the screen.',
    aiApply: 'Apply',
    aiDismiss: 'Ignore',
    aiSources: 'Where this comes from',
    aiConfidence: 'Confidence',
    time: 'Time',
    clearDate: 'Clear date',
    choose: 'Choose',
    noTime: 'No time',
    clearTime: 'Clear time',
    offlineBanner: 'No connection — showing what was already downloaded',
    backOnline: 'Back online',
    unreadCount: (name, n) => '$name, $n unread',
    addPerson: 'Add person',
    morePeople: (n) => n == 1 ? '1 more person' : '$n more people',
    tabOf: (label, index, count) => '$label, tab $index of $count',
    cardsCount: (title, n) => '$title, $n ${n == 1 ? 'card' : 'cards'}',
    searchMenu: 'Search the menu',
    clearSearch: 'Clear search',
    menuNothingFound: (query) => 'Nothing found for "$query".',
    plansAndSubscription: 'Plans and subscription',
    appearanceAndAbout: 'Appearance and about',
    themeSystem: 'System',
    themeLight: 'Light',
    themeDark: 'Dark',
    deleteMyAccount: 'Delete my account',
    signOut: 'Sign out',
    gaugeCheap: 'cheap',
    gaugeNormal: 'normal',
    gaugeExpensive: 'expensive',
    gauge: 'Gauge',
    days: 'days',
    remainingOf: (left, total, unit) => '$left of $total $unit left',
    remaining: (left, unit) => '$left $unit left',
    undo: 'Undo',
    before: 'Before',
    after: 'After',
    compareLabel: (a, b) => 'Compare $a and $b',
    stepDone: 'done',
    stepNow: 'now',
    stepNext: 'up next',
    stepOf: (step, total) => 'Step $step of $total',
    dismissTip: 'Dismiss tip',
    back: 'Back',
    decrease: 'Decrease',
    increase: 'Increase',
    target: 'target',
    noData: 'no data',
    chartSummary: (min, max, last) => 'minimum $min, maximum $max, last $last',
    chartOf: (name) => name == null ? 'Chart' : 'Chart of $name',
    yourPoints: 'Your points',
    pointsCount: (n) => '$n points',
    pointsShort: ' pts',
    towardsLevel: (level) => 'Towards $level',
    pointsToLevel: (n, level) => '$n to $level',
    spentEarned: (title, spent, points) => '$title: spent $spent, earned $points points',
    buy: 'Buy',
    sell: 'Sell',
    asset: 'ASSET',
    changeOf: (pct) => ', change $pct',
    areaChart: 'Area chart',
    chartOfLabel: (name) => 'Chart of $name',
    total: 'Total',
    donutSummary: (total, parts) => 'Donut: $total. $parts',
    flightLabel: (from, to, pct) => 'Flight from $from to $to, $pct% of the way',
    showBoardingQr: 'Show boarding QR',
    itemOf: (i, n) => 'Item $i of $n',
    nOfTotal: (i, n) => '$i of $n',
    imageOf: (i, n) => 'Image $i of $n',
    previousThumbs: 'Previous thumbnails',
    nextThumbs: 'Next thumbnails',
    notifications: 'Notifications',
    newCount: (label, n) => '$label: $n new',
    newItem: 'New',
    add: 'Add',
    newsCount: (n) => ', $n ${n == 1 ? 'update' : 'updates'}',
    totalClosed: 'Total matched',
    missing: 'Missing',
    over: 'Over',
    shareOf: (name) => 'Share of $name',
    confirmed: 'Confirmed',
    holdToConfirm: 'hold to confirm',
    holdConfirmLabel: 'Hold to confirm',
    slideToConfirm: 'slide to the end to confirm',
    stateLoading: (label) => '$label: loading',
    stateDone: (label) => '$label: done',
    stateFailed: (label) => '$label: failed',
    totalBalance: 'Total balance',
    closeCards: 'Close cards',
    openCards: (n) => 'Open $n cards',
    taskDone: 'Done',
    taskPending: 'Pending',
    pickDay: 'Pick a day',
    monthOpenCalendar: (month) => 'Month: $month. Open calendar',
    authPartOf: (brand) => 'Part of $brand',
    withEvents: ', with events',
    nowAt: (time) => 'Now, $time',
    agoNow: 'just now',
    agoMinutes: (n) => '$n\u00A0min ago',
    agoHours: (n) => '$n\u00A0h ago',
    agoYesterday: 'yesterday',
    agoDays: (n) => '$n\u00A0days ago',
    sending: 'Sending…',
    unavailable: 'Unavailable',
    deviceNoResponse: 'No response',
    noPermission: 'No permission',
    turnOn: 'Turn on',
    turnOff: 'Turn off',
    openDetails: 'Open details',
    thermostatLabel: 'Temperature',
    thermostatCurrent: 'Now',
    thermostatOff: 'Off',
    thermostatHeating: 'Heating',
    thermostatCooling: 'Cooling',
    thermostatIdle: 'At target',
    thermostatMode: 'Mode',
    thermostatModeOff: 'Off',
    thermostatModeHeat: 'Heat',
    thermostatModeCool: 'Cool',
    thermostatModeAuto: 'Auto',
    codeBackspace: 'Delete',
    codeError: 'Wrong code',
    codeDigits: 'Digits entered',
    everyDay: 'Every day',
    weekdaysOnly: 'Weekdays',
    weekend: 'Weekend',
    weekdayPickerLabel: 'Days of the week',
    weekdaysFull: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
    loadingEllipsis: 'Loading…',
    logbookEnd: 'Start of the log',
    logbookEmpty: 'Nothing logged yet',
    logbookLabel: 'Event log',
    stateBandsEmpty: 'No changes in this period',
    noReadings: 'no readings',
    chartNoReadings: 'No readings in this period',
    chartEmpty: 'No data in this period',
    showAll: 'Show all',
    chartLoading: 'Loading chart',
    chartMin: 'minimum',
    chartMax: 'maximum',
    chartLast: 'latest',
    chartUntil: 'to',
    emptyYet: 'Nothing here yet.',
    sortBy: 'Sort by',
    ascending: 'ascending',
    descending: 'descending',
    searchIcon: 'Search icons',
    noIcon: 'No icon',
    noIconFor: (query) => 'No icons matching “$query”',
    moveUp: 'Move up',
    moveDown: 'Move down',
    duplicate: 'Duplicate',
    delete: 'Delete',
    enabled: 'Enabled',
    expand: 'Expand',
    collapse: 'Collapse',
    dragToReorder: 'Drag to reorder',
    dismiss: 'Dismiss',
    micIdle: 'Speak',
    micListening: 'Listening, tap to stop',
    micProcessing: 'Processing',
    micError: 'Microphone error, tap to try again',
    micHold: 'Hold to talk',
    micRelease: 'Listening, release to send',
    densityLabel: 'Density',
    densityCompact: 'Compact',
    densityStandard: 'Standard',
    densityComfortable: 'Comfortable',
    lockMessage: 'The app is locked',
    unlock: 'Unlock',
    usePin: 'Use PIN',
    useBiometrics: 'Use biometrics',
    cameraLive: 'LIVE',
    cameraLoading: 'Loading image',
    cameraError: "Couldn't load the image",
    cameraOffline: 'Camera offline',
    agoSeconds: (n) => '$n\u00A0s ago',
    agoDaysShort: (n) => '$n\u00A0d ago',
    play: 'Play',
    pause: 'Pause',
    previous: 'Previous',
    nextTrack: 'Next',
    volume: 'Volume',
    position: 'Position',
    nothingPlaying: 'Nothing playing',
    weatherMin: 'Min',
    weatherMax: 'Max',
    humidity: 'Humidity',
    wind: 'Wind',
    weatherClear: 'Clear sky',
    weatherClearNight: 'Clear night',
    weatherPartlyCloudy: 'Partly cloudy',
    weatherCloudy: 'Cloudy',
    weatherRain: 'Rain',
    weatherStorm: 'Storm',
    weatherSnow: 'Snow',
    weatherFog: 'Fog',
    weatherWind: 'Windy',
    searching: 'Searching…',
    foundCount: (n) => '$n found',
    searchAgain: 'Search again',
    dpadUp: 'Up',
    dpadDown: 'Down',
    dpadLeft: 'Left',
    dpadRight: 'Right',
    dpadOk: 'OK',
    dpadHome: 'Home',
    dpadMenu: 'Menu',
    volumeUp: 'Volume up',
    volumeDown: 'Volume down',
    mute: 'Mute',
    channelUp: 'Next channel',
    channelDown: 'Previous channel',
    volumeShort: 'VOL',
    channelShort: 'CH',
    unmute: 'Unmute',
    feelsLike: 'Feels like',
    rainChance: 'Chance of rain',
    agendaEmptyDay: 'Nothing this day',
    deviceRun: 'Run',
    holdToTalk: 'hold to talk',
    localeSystemShort: 'Auto',
    localeSystem: 'Follow system',
    unread: 'Unread',
    colorCustom: 'Custom',
    colorPickOther: 'Pick another color',
    colorHue: 'Hue',
    colorSaturation: 'Saturation',
    colorBrightness: 'Brightness',
    colorHex: 'Hex code',
    colorHexInvalid: 'Use the #RRGGBB format',
    allDay: 'All day',
    ranking: 'Ranking',
    copy: 'Copy',
    copied: 'Copied',
    dangerZone: 'Danger zone',
    hiddenValue: 'Hidden amount',
    showValues: 'Show amounts',
    hideValues: 'Hide amounts',
    invalidAmount: 'Invalid amount or sum',
    calculator: 'Calculator',
    toggleSign: 'Toggle sign',
    progressOf: (value, limit) => '$value of $limit',
    progressLeft: (value) => '$value left',
    progressOverBy: (value) => '$value over',
    progressToGo: (value) => '$value to go',
    goalReached: 'Goal reached',
    chatAction: 'Suggested action',
    chatConfirmed: 'Done',
    chatCancelled: 'Cancelled',
    chatFailed: 'It did not work',
    waitingElapsed: (s) => "$s s · still working, don't close the app",
    estimateLabel: 'Estimate',
    removeItem: (label) => 'Remove $label',
    useCustom: (text) => 'Use “$text”',
    enterQuantity: 'Enter a quantity',
    invalidNumber: 'Invalid number',
    notNegative: 'Cannot be negative',
    mustBePositive: 'Must be greater than zero',
    invalidValue: 'Invalid amount',
    ratingOf: (value, max) => 'Rating $value of $max',
    starCount: (n) => n == 1 ? '1 star' : '$n stars',
    recommended: 'Recommended',
    included: 'Included',
    notIncluded: 'Not included',
    attention: 'Attention',
    quickActions: 'Quick actions',
    image: 'Image',
    zoomHint: 'Double-tap or pinch to zoom',
    tapToClose: 'Tap to close',
    photoSource: 'Open the photo page',
    addRow: 'Add',
    removeRow: 'Remove row',
    repeaterDetails: 'Details',
    editValue: 'Edit',
    termsNotice: 'By continuing, you agree to the {terms} and the {privacy}.',
    termsOfUse: 'Terms of Use',
    privacyPolicy: 'Privacy Policy',
    opensExternal: 'opens outside the app',
    // v1.9 · movimento
    appearanceSystemColors: 'System colors',
    // v1.9 · transições
    celebrateGoal: 'Goal reached!',
    celebrateStreak: 'Streak kept!',
    celebrateFirstUse: 'First step done!',
    // v1.9 · paridade_app
    tourCount: '{n} of {total}',
    tourNext: 'Next',
    tourDone: 'Finish',
    wizardNext: 'Next',
    newsDialogSubtitle: 'What changed since your last visit',
    newsWatch: 'Watch video',
    newsSeeAll: 'See all updates',
    newsMore: _newsMoreEn,
    wizardSubmit: 'Finish',
    wizardReview: 'Review',
    wizardSaveLater: 'Save and continue later',
    wizardStep: 'Step {n}: {title}',
    dateRangeLabel: 'Period',
    dateRangeFrom: 'From',
    dateRangeTo: 'To',
    dateRangeShortcuts: 'Period shortcuts',
    dateRange7d: '7 days',
    dateRangeMonth: 'This month',
    dateRangeLastMonth: 'Last month',
    otpLabel: 'Verification code',
    otpDigit: 'Digit {n} of {total}',
    tagFieldHint: 'Type and confirm on the keyboard',
    tagFieldChosen: '{label} chosen',
    auditTrailLabel: 'Change history',
    auditTrailEmpty: 'empty',
    auditTrailTo: 'to',
    personTeam: 'Team',
    whatsNewNew: 'new',
    ganttLabel: 'Timeline',
    ganttBar: '{label}, from {from} to {to}, {pct}% done',
    splitList: 'List',
    splitEmpty: 'Choose an item from the list.',
    // v1.9 · produto
    notifMarkAllRead: 'Mark all as read',
    notifMarkRead: 'Mark as read',
    notifArchive: 'Archive',
    notifArchived: 'Notification archived',
    notifInbox: 'Inbox',
    notifArchivedTab: 'Archived',
    notifUnarchive: 'Unarchive',
    notifUnarchived: 'Notification moved back to the inbox',
    notifArchivedEmptyTitle: 'No archived notifications',
    notifArchivedEmptyText: 'What you archive stays here, out of the inbox.',
    notifEmptyTitle: 'No notifications',
    notifEmptyText: 'App alerts show up here.',
    notifUnread: 'unread',
    notifEnd: 'No more notifications',
    notifLevelInfo: 'Info',
    notifLevelWarning: 'Warning',
    notifLevelCritical: 'Critical',
    notifMute: 'Mute',
    notifSwipeRead: 'Read',
    notifUnreadCount: (n) => '$n unread',
    assistantConversations: 'Conversations',
    assistantNew: 'New conversation',
    assistantDelete: 'Delete conversation',
    assistantDeleteConfirm: 'Delete this conversation?',
    assistantDeleteText: "Its messages are removed and this can't be undone.",
    assistantNoConversations: 'No conversations yet',
    assistantUntitled: 'Conversation',
    assistantCurrent: 'Open',
    assistantEmptyTitle: 'How can I help?',
    assistantFailed: "Couldn't answer right now.",
    assistantShortcuts: 'Suggestions',
    assistantExhausted: "This month's messages are used up",
    assistantRemaining: (n) => n == 1 ? '1 message left' : '$n messages left',
    captureCamera: 'Take a photo',
    captureCameraHint: "Use the device's camera",
    captureGallery: 'From gallery',
    captureGalleryHint: 'Pick a photo you already took',
    capturePaste: 'Paste text',
    capturePasteHint: 'Paste the text you copied',
    captureBarcode: 'Barcode',
    captureBarcodeHint: 'Point at the code',
    captureFile: 'Upload a file',
    captureFileHint: 'PDF, XML or image',
    captureRecommended: 'Recommended',
    captureUnavailable: 'Unavailable',
    // v1.9 · paridade web
    syncFailedCount: (n) => n == 1 ? '1 with errors' : '$n with errors',
    syncedAt: (time) => 'Synced at $time',
    syncedOn: (date) => 'Synced on $date',
    syncNever: 'Never synced',
    syncNow: 'Sync now',
    // v1.10.0
    filters: 'Filters',
    filtersActive: 'Active filters',
    filterClear: 'Clear filters',
    filterShow: 'Show results',
    jobQueued: 'Queued',
    jobRunning: 'Running',
    jobDone: 'Done',
    jobFailed: 'Failed',
    jobError: 'Something went wrong.',
    jobResult: 'Open result',
    jobTotal: 'Total',
    jobStageDone: 'Done',
    jobStageFailed: 'Failed',
    jobStageSkipped: 'Skipped',
    jobStageRunning: 'Running',
    jobStagePending: 'Pending',
    treeLabel: 'Tree',
    filterRemove: (filter, value) => 'Remove filter $filter: $value',
    filterButton: (n) => n == 0 ? 'Filters' : 'Filters, $n active',
    filterShowResults: (n) => n == 0 ? 'No results' : (n == 1 ? 'Show 1 result' : 'Show $n results'),
    treeCount: (n) => n == 1 ? '1 item' : '$n items',
    appleContinue: 'Continue with Apple',
    appleSignIn: 'Sign in with Apple',
    // v1.48.0: peças de conta (showSsChangePasswordSheet, ssConfirmLogout, showSsDeleteAccount).
    passwordChangeTitle: 'Change password',
    passwordCreateTitle: 'Create password',
    passwordCreateHint: 'Your account signs in with Google. Create a password to sign in with your email too.',
    passwordCurrent: 'Current password',
    passwordNew: 'New password',
    passwordConfirm: 'Confirm the new password',
    passwordCurrentRequired: 'Enter your current password',
    passwordMismatch: 'The passwords do not match',
    passwordSave: 'Save password',
    passwordSaved: 'Password saved.',
    logoutAnyway: 'Sign out anyway',
    logoutPendingMessage: 'Anything not yet sent to the server is lost. If you are online, sync before signing out.',
    deleteAccountWord: 'DELETE',
    deleteAccountConfirm: 'Delete account',
    passwordMinLength: (n) => 'Use at least $n characters',
    logoutPendingTitle: (n) => n == 1 ? 'Sign out with 1 item not sent?' : 'Sign out with $n items not sent?',
    // v1.50.0: "Esqueci a senha" e escolher empresa.
    forgotTitle: 'Forgot password',
    forgotIntro: "We'll email you a link.",
    forgotEmail: 'Email',
    emailRequired: 'Enter your email',
    emailInvalid: 'Check the email: the @ or the domain is missing',
    forgotSend: 'Send link',
    forgotSentTitle: 'Check your email',
    forgotPasteLink: 'Paste the link here in the app',
    forgotResend: 'Resend',
    forgotResent: 'Link sent again.',
    resetTitle: 'New password',
    resetLink: 'Link from the email',
    resetLinkHelp: 'Copy the "Reset my password" link and paste it here.',
    resetLinkRequired: 'Paste the link from the email',
    resetDone: 'Password changed. Sign in with the new password.',
    companyChooseTitle: 'Choose the company',
    companyNoneTitle: 'No company',
    companyPickOther: 'Choose another company.',
    companyInvites: 'Invitations',
    companyYours: 'Your companies',
    companyLastUsed: 'Last used',
    companySearch: 'Search by name or tax ID',
    companySearchEmpty: 'No company with that name.',
    companyAccept: 'Accept',
    companyDecline: 'Decline',
    companyJoin: 'Join with a code',
    companyCreate: 'Create company',
    companyCreateOther: 'Create another company',
    companyLogout: 'Sign out',
    companyJoinTitle: 'Join another company',
    companyJoinLinkTitle: 'Invitation to join a company',
    companyJoinMessage: "Ask your team manager for the code. You stay in the companies you're already in.",
    companyJoinLinkMessage: "You opened an invitation link. The company is added to the account you're signed in to, without leaving the others. If the invitation is for someone else, tap Cancel.",
    companyJoinCode: 'Invitation code',
    companyJoinConfirm: 'Join',
    companyJoinRequired: 'Enter the code',
    companyCreateName: 'Company name',
    companyCreateHint: 'E.g. Good Price Wholesale',
    companyCreateMessage: "You'll be the owner. The companies you're already in stay on your list.",
    companyCreateConfirm: 'Create and enter',
    companyCreateRequired: 'Enter the name',
    forgotLinkValidity: (d) => d.inMinutes < 60
        ? 'It is valid for ${d.inMinutes} minutes.'
        : d.inHours == 1
        ? 'It is valid for 1 hour.'
        : 'It is valid for ${d.inHours} hours.',
    forgotSentMessage: (e) =>
        "If there's an account for $e, the link to create a new password arrives in a moment (check spam too). Open the link and choose the password; then just sign in here.",
    companyEntering: (c) => 'Entering $c…',
    companyDeclined: (c) => 'Invitation from $c declined.',
    companyNoneMessage: (c) => c
        ? "You're not in any company yet. Create yours, accept an invitation or join with the code your team manager sent you."
        : "You're not in any company yet. Accept an invitation or join with the code your team manager sent you.",
    companyNoneNext: (c) =>
        c ? 'Create a company, accept an invitation or join with a code.' : 'Accept an invitation or join with a code.',
    // v1.51.0: sessões do app (SsSessionsView).
    sessionsHelp:
        'Devices signed in to your account. If you do not recognize one, sign it out and change your password.',
    sessionsUnnamed: 'Unnamed device',
    sessionsCurrent: 'this device',
    sessionsRevoke: 'Sign out',
    sessionsRevokeTitle: 'Sign out this session?',
    sessionsRevokeOthers: 'Sign out the other sessions',
    sessionsRevokeOthersTitle: 'Sign out the other sessions?',
    sessionsRevokeOthersMessage: 'All other devices will need to sign in again. This one stays.',
    sessionsEmpty: 'No open sessions',
    sessionsEmptyHint: 'Devices you sign in on show up here.',
    sessionsLastUsed: (w) => 'last used $w',
    sessionsSince: (w) => 'since $w',
    sessionsRevokeMessage: (d) => '$d will need to sign in again.',
    failedShort: "Didn't work",
    likeLabel: 'Like',
    attentionCount: (n) => '$n things need attention',
    attentionTitle: 'Needs attention',
    attentionOpenHint: 'Opens the list of notices',
  );

  /// Espanhol.
  static final SsStrings es = SsStrings(
    locale: const Locale('es'),
    offlineError: 'Sin conexión. Revisa tu internet e inténtalo de nuevo.',
    genericError: 'Algo salió mal. Inténtalo de nuevo.',
    retry: 'Reintentar',
    tvAcknowledge: 'Entendido',
    tvBackHint: 'Volver oculta el aviso',
    tvConfirmTitle: '¿Confirmar?',
    tvConfirmHint: (s) => 'Volver o $s s sin tecla cancelan',
    tvActionsHint: 'Volver oculta sin responder',
    loading: 'Cargando',
    loadingMore: 'Cargando más',
    loadMore: 'Cargar más',
    endOfList: 'Fin de la lista',
    loadFailed: 'No se pudo cargar.',
    progressOver: (pct) => '$pct, excedido',
    moreOptions: 'Más opciones',
    checked: 'marcado',
    clearSelection: 'Borrar selección',
    selectedCount: (n) => n == 1 ? 'seleccionado' : 'seleccionados',
    chatSending: 'Enviando',
    chatSent: 'Enviado',
    chatNotSent: 'No enviado',
    chatDelivered: 'Entregado',
    chatRead: 'Leído',
    sideMenu: 'Menú',
    sideMenuOpen: 'Abrir el menú',
    sideMenuHint: 'Desliza para abrir el menú',
    appearanceTheme: 'Tema',
    appearanceOled: 'Negro puro',
    appearanceOledHint: 'Fondo negro puro en el tema oscuro (ahorra batería en pantallas OLED)',
    appearanceColors: 'Colores',
    appearanceAppColor: 'Color de la app',
    helpTitle: 'Ayuda',
    helpLearn: 'Aprende',
    helpLearnNote: 'Videoclases de cada pantalla',
    helpNews: 'Novedades',
    helpNewsNote: 'Qué cambió en el sistema',
    helpNewsUnseen: (n) => n == 1 ? '1 nueva' : '$n nuevas',
    opensOutside: 'abre en el navegador',
    achievementLabel: 'Logro',
    achievementEarned: 'Conseguido',
    achievementMissing: 'Falta',
    qrLabel: 'Código QR',
    dayStripOk: 'En línea',
    dayStripWarn: 'Inestable',
    dayStripBad: 'Caído',
    dayStripNone: 'Sin datos',
    chatThinking: 'Pensando',
    chatHint: 'Escribe un mensaje',
    send: 'Enviar',
    confirm: 'Confirmar',
    cancel: 'Cancelar',
    save: 'Guardar',
    name: 'Nombre',
    irreversibleWord: 'BORRAR',
    typeToConfirm: (word) => 'Escribe $word para confirmar',
    pleaseWait: 'Un momento…',
    cancelling: 'Cancelando…',
    discardTitle: '¿Descartar los cambios?',
    discardMessage: 'Lo que cambiaste aquí aún no se guardó.',
    discard: 'Descartar',
    keepEditing: 'Seguir editando',
    photo: 'Foto',
    takePhoto: 'Tomar foto',
    opensCamera: 'Abre la cámara',
    chooseFromGallery: 'Elegir de la galería',
    removePhoto: 'Quitar foto',
    done: 'Listo',
    nothingFound: 'No se encontró nada',
    search: 'Buscar',
    clear: 'Borrar',
    months: const [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ],
    weekdayInitials: const ['D', 'L', 'M', 'X', 'J', 'V', 'S'],
    weekdaysShort: const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'],
    weekdaysLong: const ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    formatDate: (d) => '${two(d.day)}/${two(d.month)}/${d.year}',
    formatDayMonth: (d) => '${two(d.day)}/${two(d.month)}',
    longDatePattern: (weekday, day, month) => '$weekday, $day de ${month.toLowerCase()}',
    previousMonth: 'Mes anterior',
    nextMonth: 'Mes siguiente',
    backToCurrentMonth: 'Volver al mes actual',
    todaySuffix: ', hoy',
    markersCount: (n) => ', $n marcador(es)',
    nothing: 'nada',
    less: 'menos',
    more: 'más',
    close: 'Cerrar',
    commandHint: 'Buscar acción o pantalla',
    recent: 'Recientes',
    nothingFoundFor: (query) => 'No se encontró nada para “$query”',
    start: 'Empezar',
    next: 'Continuar',
    skip: 'Omitir',
    pageOf: (page, total) => 'Página $page de $total',
    firstSteps: 'Primeros pasos',
    countOf: (done, total) => '$done de $total',
    allDone: '¡Todo listo!',
    planNames: const ['Gratis', 'Pro', 'Max'],
    yourPlan: 'TU PLAN',
    monthly: 'Mensual',
    yearly: 'Anual',
    yearlySavings: (pct) => 'Anual · −$pct%',
    comparePlans: 'Comparar los planes',
    restorePurchases: 'Restaurar compras',
    manageSubscription: 'Administrar suscripción',
    confirmingSubscription: 'Confirmando tu suscripción…',
    mostComplete: 'Más completo',
    currentPlan: 'Tu plan actual',
    cheapestBadge: 'MÁS BARATA',
    cheapest: 'más barata',
    wasPrice: (price) => 'antes $price',
    signInWithGoogle: 'Iniciar sesión con Google',
    seePlans: 'Ver planes',
    notNow: 'Ahora no',
    paidPlanOnly: 'Disponible en planes de pago',
    thisMonth: 'este mes',
    quotaUsed: (used, limit, period) => '$used de $limit $period',
    limitReached: (text) => '$text, límite alcanzado',
    syncAllSaved: 'Todo guardado',
    syncPending: (n) => n == 1 ? '1 por enviar' : '$n por enviar',
    syncSending: 'Enviando…',
    syncFailed: 'Falló · Reintentar',
    offline: 'Sin conexión',
    syncOfflinePending: (n) => 'Sin conexión · $n por enviar',
    saved: 'Guardado',
    waitingToSend: 'Esperando envío',
    sendFailed: 'No se pudo enviar',
    requiredField: 'Campo obligatorio',
    enterAmount: 'Ingresa un valor',
    enterNumber: 'Ingresa un número',
    numberRange: (min, max) => 'Usa un número de $min a $max',
    amount: 'Valor',
    backspaceHold: 'Borrar (mantén para poner en cero)',
    today: 'Hoy',
    tomorrow: 'Mañana',
    yesterday: 'Ayer',
    otherDate: 'Otra…',
    pickDate: 'Elegir fecha',
    pickTime: 'Elegir hora',
    aiBadge: 'IA',
    aiThinking: 'Analizando tus datos…',
    aiThinkingHint: 'Puedes seguir usando la pantalla.',
    aiApply: 'Aplicar',
    aiDismiss: 'Ignorar',
    aiSources: 'De dónde viene esto',
    aiConfidence: 'Confianza',
    time: 'Hora',
    clearDate: 'Borrar fecha',
    choose: 'Elegir',
    noTime: 'Sin horario',
    clearTime: 'Borrar horario',
    offlineBanner: 'Sin conexión — mostrando lo que ya se descargó',
    backOnline: 'De nuevo en línea',
    unreadCount: (name, n) => '$name, $n sin leer',
    addPerson: 'Agregar persona',
    morePeople: (n) => n == 1 ? '1 persona más' : '$n personas más',
    tabOf: (label, index, count) => '$label, pestaña $index de $count',
    cardsCount: (title, n) => '$title, $n ${n == 1 ? 'tarjeta' : 'tarjetas'}',
    searchMenu: 'Buscar en el menú',
    clearSearch: 'Borrar búsqueda',
    menuNothingFound: (query) => 'No se encontró nada para "$query".',
    plansAndSubscription: 'Planes y suscripción',
    appearanceAndAbout: 'Apariencia y acerca de',
    themeSystem: 'Sistema',
    themeLight: 'Claro',
    themeDark: 'Oscuro',
    deleteMyAccount: 'Eliminar mi cuenta',
    signOut: 'Cerrar sesión',
    gaugeCheap: 'barato',
    gaugeNormal: 'normal',
    gaugeExpensive: 'caro',
    gauge: 'Indicador',
    days: 'días',
    remainingOf: (left, total, unit) => 'Quedan $left de $total $unit',
    remaining: (left, unit) => 'Quedan $left $unit',
    undo: 'Deshacer',
    before: 'Antes',
    after: 'Después',
    compareLabel: (a, b) => 'Comparar $a y $b',
    stepDone: 'hecho',
    stepNow: 'ahora',
    stepNext: 'a continuación',
    stepOf: (step, total) => 'Paso $step de $total',
    dismissTip: 'Descartar consejo',
    back: 'Volver',
    decrease: 'Disminuir',
    increase: 'Aumentar',
    target: 'meta',
    noData: 'sin datos',
    chartSummary: (min, max, last) => 'mínimo $min, máximo $max, último $last',
    chartOf: (name) => name == null ? 'Gráfico' : 'Gráfico de $name',
    yourPoints: 'Tus puntos',
    pointsCount: (n) => '$n puntos',
    pointsShort: ' pts',
    towardsLevel: (level) => 'Rumbo a $level',
    pointsToLevel: (n, level) => 'Faltan $n para $level',
    spentEarned: (title, spent, points) => '$title: gastó $spent, ganó $points puntos',
    buy: 'Compra',
    sell: 'Venta',
    asset: 'ACTIVO',
    changeOf: (pct) => ', variación $pct',
    areaChart: 'Gráfico de área',
    chartOfLabel: (name) => 'Gráfico de $name',
    total: 'Total',
    donutSummary: (total, parts) => 'Dona: $total. $parts',
    flightLabel: (from, to, pct) => 'Vuelo de $from a $to, $pct% del trayecto',
    showBoardingQr: 'Mostrar QR de embarque',
    itemOf: (i, n) => 'Elemento $i de $n',
    nOfTotal: (i, n) => '$i de $n',
    imageOf: (i, n) => 'Imagen $i de $n',
    previousThumbs: 'Miniaturas anteriores',
    nextThumbs: 'Miniaturas siguientes',
    notifications: 'Notificaciones',
    newCount: (label, n) => '$label: $n nueva${n == 1 ? '' : 's'}',
    newItem: 'Nuevo',
    add: 'Agregar',
    newsCount: (n) => ', $n ${n == 1 ? 'novedad' : 'novedades'}',
    totalClosed: 'Total completo',
    missing: 'Falta',
    over: 'Excede',
    shareOf: (name) => 'Parte de $name',
    confirmed: 'Confirmado',
    holdToConfirm: 'mantén presionado para confirmar',
    holdConfirmLabel: 'Mantén presionado para confirmar',
    slideToConfirm: 'desliza hasta el final para confirmar',
    stateLoading: (label) => '$label: cargando',
    stateDone: (label) => '$label: completado',
    stateFailed: (label) => '$label: falló',
    totalBalance: 'Saldo total',
    closeCards: 'Cerrar tarjetas',
    openCards: (n) => 'Abrir $n tarjetas',
    taskDone: 'Hecho',
    taskPending: 'Pendiente',
    pickDay: 'Elegir día',
    monthOpenCalendar: (month) => 'Mes: $month. Abrir calendario',
    authPartOf: (brand) => 'Parte de $brand',
    withEvents: ', con eventos',
    nowAt: (time) => 'Ahora, $time',
    agoNow: 'ahora',
    agoMinutes: (n) => 'hace $n\u00A0min',
    agoHours: (n) => 'hace $n\u00A0h',
    agoYesterday: 'ayer',
    agoDays: (n) => 'hace $n\u00A0días',
    sending: 'Enviando…',
    unavailable: 'No disponible',
    deviceNoResponse: 'No respondió',
    noPermission: 'Sin permiso',
    turnOn: 'Encender',
    turnOff: 'Apagar',
    openDetails: 'Abrir detalles',
    thermostatLabel: 'Temperatura',
    thermostatCurrent: 'Ahora',
    thermostatOff: 'Apagado',
    thermostatHeating: 'Calentando',
    thermostatCooling: 'Enfriando',
    thermostatIdle: 'En el objetivo',
    thermostatMode: 'Modo',
    thermostatModeOff: 'Apagado',
    thermostatModeHeat: 'Calor',
    thermostatModeCool: 'Frío',
    thermostatModeAuto: 'Automático',
    codeBackspace: 'Borrar',
    codeError: 'Código incorrecto',
    codeDigits: 'Dígitos ingresados',
    everyDay: 'Todos los días',
    weekdaysOnly: 'Días hábiles',
    weekend: 'Fin de semana',
    weekdayPickerLabel: 'Días de la semana',
    weekdaysFull: const ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
    loadingEllipsis: 'Cargando…',
    logbookEnd: 'Inicio del registro',
    logbookEmpty: 'Aún no hay registros',
    logbookLabel: 'Registro de eventos',
    stateBandsEmpty: 'Sin cambios en este período',
    noReadings: 'sin lecturas',
    chartNoReadings: 'Sin lecturas en este período',
    chartEmpty: 'Sin datos en este período',
    showAll: 'Ver todo',
    chartLoading: 'Cargando gráfico',
    chartMin: 'mínimo',
    chartMax: 'máximo',
    chartLast: 'último',
    chartUntil: 'a',
    emptyYet: 'Aún no hay nada aquí.',
    sortBy: 'Ordenar por',
    ascending: 'ascendente',
    descending: 'descendente',
    searchIcon: 'Buscar ícono',
    noIcon: 'Sin ícono',
    noIconFor: (query) => 'Ningún ícono con “$query”',
    moveUp: 'Subir',
    moveDown: 'Bajar',
    duplicate: 'Duplicar',
    delete: 'Eliminar',
    enabled: 'Activo',
    expand: 'Expandir',
    collapse: 'Contraer',
    dragToReorder: 'Arrastrar para reordenar',
    dismiss: 'Descartar',
    micIdle: 'Hablar',
    micListening: 'Escuchando, toca para detener',
    micProcessing: 'Procesando',
    micError: 'Error del micrófono, toca para reintentar',
    micHold: 'Mantén pulsado para hablar',
    micRelease: 'Escuchando, suelta para enviar',
    densityLabel: 'Densidad',
    densityCompact: 'Compacta',
    densityStandard: 'Estándar',
    densityComfortable: 'Cómoda',
    lockMessage: 'La app está bloqueada',
    unlock: 'Desbloquear',
    usePin: 'Usar PIN',
    useBiometrics: 'Usar biometría',
    cameraLive: 'EN VIVO',
    cameraLoading: 'Cargando imagen',
    cameraError: 'No se pudo cargar la imagen',
    cameraOffline: 'Cámara sin conexión',
    agoSeconds: (n) => 'hace $n\u00A0s',
    agoDaysShort: (n) => 'hace $n\u00A0d',
    play: 'Reproducir',
    pause: 'Pausar',
    previous: 'Anterior',
    nextTrack: 'Siguiente',
    volume: 'Volumen',
    position: 'Posición',
    nothingPlaying: 'Nada en reproducción',
    weatherMin: 'Mín',
    weatherMax: 'Máx',
    humidity: 'Humedad',
    wind: 'Viento',
    weatherClear: 'Despejado',
    weatherClearNight: 'Noche despejada',
    weatherPartlyCloudy: 'Parcialmente nublado',
    weatherCloudy: 'Nublado',
    weatherRain: 'Lluvia',
    weatherStorm: 'Tormenta',
    weatherSnow: 'Nieve',
    weatherFog: 'Niebla',
    weatherWind: 'Ventoso',
    searching: 'Buscando…',
    foundCount: (n) => n == 1 ? '1 encontrado' : '$n encontrados',
    searchAgain: 'Buscar de nuevo',
    dpadUp: 'Arriba',
    dpadDown: 'Abajo',
    dpadLeft: 'Izquierda',
    dpadRight: 'Derecha',
    dpadOk: 'OK',
    dpadHome: 'Inicio',
    dpadMenu: 'Menú',
    volumeUp: 'Subir volumen',
    volumeDown: 'Bajar volumen',
    mute: 'Silenciar',
    channelUp: 'Canal siguiente',
    channelDown: 'Canal anterior',
    volumeShort: 'VOL',
    channelShort: 'CH',
    unmute: 'Activar sonido',
    feelsLike: 'Sensación',
    rainChance: 'Probabilidad de lluvia',
    agendaEmptyDay: 'Nada este día',
    deviceRun: 'Accionar',
    holdToTalk: 'mantén pulsado para hablar',
    localeSystemShort: 'Auto',
    localeSystem: 'Seguir el sistema',
    unread: 'No leído',
    colorCustom: 'Personalizado',
    colorPickOther: 'Elegir otro color',
    colorHue: 'Tono',
    colorSaturation: 'Saturación',
    colorBrightness: 'Brillo',
    colorHex: 'Código hex',
    colorHexInvalid: 'Usa el formato #RRGGBB',
    allDay: 'Todo el día',
    ranking: 'Ranking',
    copy: 'Copiar',
    copied: 'Copiado',
    dangerZone: 'Zona de peligro',
    hiddenValue: 'Valor oculto',
    showValues: 'Mostrar valores',
    hideValues: 'Ocultar valores',
    invalidAmount: 'Cuenta o valor inválido',
    calculator: 'Calculadora',
    toggleSign: 'Cambiar el signo',
    progressOf: (value, limit) => '$value de $limit',
    progressLeft: (value) => 'Quedan $value',
    progressOverBy: (value) => '$value por encima',
    progressToGo: (value) => 'Faltan $value',
    goalReached: 'Meta alcanzada',
    chatAction: 'Acción propuesta',
    chatConfirmed: 'Hecho',
    chatCancelled: 'Cancelado',
    chatFailed: 'No funcionó',
    waitingElapsed: (s) => '$s s · todavía trabajando, no cierres la app',
    estimateLabel: 'Estimación',
    removeItem: (label) => 'Quitar $label',
    useCustom: (text) => 'Usar “$text”',
    enterQuantity: 'Ingresa la cantidad',
    invalidNumber: 'Número inválido',
    notNegative: 'No puede ser negativo',
    mustBePositive: 'Debe ser mayor que cero',
    invalidValue: 'Valor inválido',
    ratingOf: (value, max) => 'Nota $value de $max',
    starCount: (n) => n == 1 ? '1 estrella' : '$n estrellas',
    recommended: 'Recomendado',
    included: 'Incluido',
    notIncluded: 'No incluido',
    attention: 'Atención',
    quickActions: 'Acciones rápidas',
    image: 'Imagen',
    zoomHint: 'Toca dos veces o usa dos dedos para ampliar',
    tapToClose: 'Toca para cerrar',
    photoSource: 'Abrir la página de la foto',
    addRow: 'Agregar',
    removeRow: 'Quitar fila',
    repeaterDetails: 'Detalles',
    editValue: 'Editar',
    termsNotice: 'Al continuar, aceptas los {terms} y la {privacy}.',
    termsOfUse: 'Términos de uso',
    privacyPolicy: 'Política de privacidad',
    opensExternal: 'se abre fuera de la app',
    // v1.9 · movimento
    appearanceSystemColors: 'Colores del sistema',
    // v1.9 · transições
    celebrateGoal: '¡Meta alcanzada!',
    celebrateStreak: '¡Racha mantenida!',
    celebrateFirstUse: '¡Primer paso dado!',
    // v1.9 · paridade_app
    tourCount: '{n} de {total}',
    tourNext: 'Siguiente',
    tourDone: 'Terminar',
    wizardNext: 'Siguiente',
    newsDialogSubtitle: 'Lo que cambió desde tu última visita',
    newsWatch: 'Ver video',
    newsSeeAll: 'Ver todas las novedades',
    newsMore: _newsMoreEs,
    wizardSubmit: 'Terminar',
    wizardReview: 'Revisión',
    wizardSaveLater: 'Guardar y seguir después',
    wizardStep: 'Paso {n}: {title}',
    dateRangeLabel: 'Período',
    dateRangeFrom: 'Desde',
    dateRangeTo: 'Hasta',
    dateRangeShortcuts: 'Atajos de período',
    dateRange7d: '7 días',
    dateRangeMonth: 'Este mes',
    dateRangeLastMonth: 'Mes pasado',
    otpLabel: 'Código de verificación',
    otpDigit: 'Dígito {n} de {total}',
    tagFieldHint: 'Escribe y confirma en el teclado',
    tagFieldChosen: '{label} elegidas',
    auditTrailLabel: 'Historial de cambios',
    auditTrailEmpty: 'vacío',
    auditTrailTo: 'a',
    personTeam: 'Equipo',
    whatsNewNew: 'nuevo',
    ganttLabel: 'Cronograma',
    ganttBar: '{label}, del {from} al {to}, {pct}% hecho',
    splitList: 'Lista',
    splitEmpty: 'Elige un elemento de la lista.',
    // v1.9 · produto
    notifMarkAllRead: 'Marcar todas como leídas',
    notifMarkRead: 'Marcar como leída',
    notifArchive: 'Archivar',
    notifArchived: 'Notificación archivada',
    notifInbox: 'Bandeja de entrada',
    notifArchivedTab: 'Archivadas',
    notifUnarchive: 'Desarchivar',
    notifUnarchived: 'Notificación de vuelta a la bandeja de entrada',
    notifArchivedEmptyTitle: 'Ninguna notificación archivada',
    notifArchivedEmptyText: 'Lo que archives queda aquí, fuera de la bandeja de entrada.',
    notifEmptyTitle: 'Sin notificaciones',
    notifEmptyText: 'Los avisos de la app aparecen aquí.',
    notifUnread: 'no leída',
    notifEnd: 'No hay más notificaciones',
    notifLevelInfo: 'Información',
    notifLevelWarning: 'Aviso',
    notifLevelCritical: 'Crítico',
    notifMute: 'Silenciar',
    notifSwipeRead: 'Leída',
    notifUnreadCount: (n) => n == 1 ? '1 no leída' : '$n no leídas',
    assistantConversations: 'Conversaciones',
    assistantNew: 'Nueva conversación',
    assistantDelete: 'Borrar conversación',
    assistantDeleteConfirm: '¿Borrar esta conversación?',
    assistantDeleteText: 'Sus mensajes se borran y no se puede deshacer.',
    assistantNoConversations: 'Aún no hay conversaciones',
    assistantUntitled: 'Conversación',
    assistantCurrent: 'Abierta',
    assistantEmptyTitle: '¿Cómo puedo ayudarte?',
    assistantFailed: 'No se pudo responder ahora.',
    assistantShortcuts: 'Sugerencias',
    assistantExhausted: 'Mensajes del mes agotados',
    assistantRemaining: (n) => n == 1 ? 'Queda 1 mensaje' : 'Quedan $n mensajes',
    captureCamera: 'Tomar foto',
    captureCameraHint: 'Usa la cámara del dispositivo',
    captureGallery: 'De la galería',
    captureGalleryHint: 'Elige una foto ya tomada',
    capturePaste: 'Pegar texto',
    capturePasteHint: 'Pega el texto que copiaste',
    captureBarcode: 'Código de barras',
    captureBarcodeHint: 'Apunta al código',
    captureFile: 'Subir archivo',
    captureFileHint: 'PDF, XML o imagen',
    captureRecommended: 'Recomendado',
    captureUnavailable: 'No disponible',
    // v1.9 · paridade web
    syncFailedCount: (n) => n == 1 ? '1 con error' : '$n con error',
    syncedAt: (time) => 'Sincronizado a las $time',
    syncedOn: (date) => 'Sincronizado el $date',
    syncNever: 'Nunca sincronizado',
    syncNow: 'Sincronizar ahora',
    // v1.10.0
    filters: 'Filtros',
    filtersActive: 'Filtros activos',
    filterClear: 'Borrar filtros',
    filterShow: 'Mostrar resultados',
    jobQueued: 'En cola',
    jobRunning: 'En curso',
    jobDone: 'Completado',
    jobFailed: 'Falló',
    jobError: 'Algo salió mal.',
    jobResult: 'Abrir resultado',
    jobTotal: 'Total',
    jobStageDone: 'Completada',
    jobStageFailed: 'Falló',
    jobStageSkipped: 'Omitida',
    jobStageRunning: 'En curso',
    jobStagePending: 'Pendiente',
    treeLabel: 'Árbol',
    filterRemove: (filter, value) => 'Quitar el filtro $filter: $value',
    filterButton: (n) => n == 0 ? 'Filtros' : (n == 1 ? 'Filtros, 1 activo' : 'Filtros, $n activos'),
    filterShowResults: (n) => n == 0 ? 'Sin resultados' : (n == 1 ? 'Mostrar 1 resultado' : 'Mostrar $n resultados'),
    treeCount: (n) => n == 1 ? '1 elemento' : '$n elementos',
    appleContinue: 'Continuar con Apple',
    appleSignIn: 'Iniciar sesión con Apple',
    // v1.48.0: peças de conta (showSsChangePasswordSheet, ssConfirmLogout, showSsDeleteAccount).
    passwordChangeTitle: 'Cambiar contraseña',
    passwordCreateTitle: 'Crear contraseña',
    passwordCreateHint: 'Tu cuenta entra con Google. Crea una contraseña para entrar también con el correo.',
    passwordCurrent: 'Contraseña actual',
    passwordNew: 'Nueva contraseña',
    passwordConfirm: 'Confirma la nueva contraseña',
    passwordCurrentRequired: 'Escribe la contraseña actual',
    passwordMismatch: 'Las contraseñas no coinciden',
    passwordSave: 'Guardar contraseña',
    passwordSaved: 'Contraseña guardada.',
    logoutAnyway: 'Salir de todos modos',
    logoutPendingMessage: 'Lo que aún no se envió al servidor se pierde. Con internet, sincroniza antes de salir.',
    deleteAccountWord: 'ELIMINAR',
    deleteAccountConfirm: 'Eliminar cuenta',
    passwordMinLength: (n) => 'Usa al menos $n caracteres',
    logoutPendingTitle: (n) => n == 1 ? '¿Salir con 1 elemento sin enviar?' : '¿Salir con $n elementos sin enviar?',
    // v1.50.0: "Esqueci a senha" e escolher empresa.
    forgotTitle: 'Olvidé mi contraseña',
    forgotIntro: 'Te enviamos un enlace por correo.',
    forgotEmail: 'Correo',
    emailRequired: 'Ingresa tu correo',
    emailInvalid: 'Revisa el correo: falta la @ o el dominio',
    forgotSend: 'Enviar enlace',
    forgotSentTitle: 'Revisa tu correo',
    forgotPasteLink: 'Pegar el enlace aquí en la app',
    forgotResend: 'Reenviar',
    forgotResent: 'Enlace reenviado.',
    resetTitle: 'Nueva contraseña',
    resetLink: 'Enlace del correo',
    resetLinkHelp: 'Copia el enlace "Restablecer mi contraseña" y pégalo aquí.',
    resetLinkRequired: 'Pega el enlace del correo',
    resetDone: 'Contraseña cambiada. Entra con la nueva contraseña.',
    companyChooseTitle: 'Elige la empresa',
    companyNoneTitle: 'Ninguna empresa',
    companyPickOther: 'Elige otra empresa.',
    companyInvites: 'Invitaciones',
    companyYours: 'Tus empresas',
    companyLastUsed: 'Última usada',
    companySearch: 'Buscar por nombre o documento',
    companySearchEmpty: 'Ninguna empresa con ese nombre.',
    companyAccept: 'Aceptar',
    companyDecline: 'Rechazar',
    companyJoin: 'Entrar con código',
    companyCreate: 'Crear empresa',
    companyCreateOther: 'Crear otra empresa',
    companyLogout: 'Cerrar sesión',
    companyJoinTitle: 'Entrar en otra empresa',
    companyJoinLinkTitle: 'Invitación para entrar en una empresa',
    companyJoinMessage: 'Pide el código a quien gestiona el equipo. Sigues en las empresas en las que ya estás.',
    companyJoinLinkMessage: 'Abriste un enlace de invitación. La empresa se suma a la cuenta con la que entraste, sin salir de las otras. Si la invitación es para otra persona, toca Cancelar.',
    companyJoinCode: 'Código de invitación',
    companyJoinConfirm: 'Entrar',
    companyJoinRequired: 'Ingresa el código',
    companyCreateName: 'Nombre de la empresa',
    companyCreateHint: 'Ej.: Mayorista Buen Precio',
    companyCreateMessage: 'Serás el dueño. Las empresas en las que ya estás siguen en tu lista.',
    companyCreateConfirm: 'Crear y entrar',
    companyCreateRequired: 'Ingresa el nombre',
    forgotLinkValidity: (d) => d.inMinutes < 60
        ? 'Vale por ${d.inMinutes} minutos.'
        : d.inHours == 1
        ? 'Vale por 1 hora.'
        : 'Vale por ${d.inHours} horas.',
    forgotSentMessage: (e) =>
        'Si existe una cuenta con $e, el enlace para crear una contraseña nueva llega en un momento (revisa también el spam). Abre el enlace y elige la contraseña; después solo entra aquí.',
    companyEntering: (c) => 'Entrando en $c…',
    companyDeclined: (c) => 'Invitación de $c rechazada.',
    companyNoneMessage: (c) => c
        ? 'Todavía no estás en ninguna empresa. Crea la tuya, acepta una invitación o entra con el código que te dio quien gestiona el equipo.'
        : 'Todavía no estás en ninguna empresa. Acepta una invitación o entra con el código que te dio quien gestiona el equipo.',
    companyNoneNext: (c) => c
        ? 'Crea una empresa, acepta una invitación o entra con un código.'
        : 'Acepta una invitación o entra con un código.',
    // v1.51.0: sessões do app (SsSessionsView).
    sessionsHelp: 'Dispositivos con tu cuenta abierta. Si no reconoces alguno, ciérralo y cambia la contraseña.',
    sessionsUnnamed: 'Dispositivo sin nombre',
    sessionsCurrent: 'este dispositivo',
    sessionsRevoke: 'Cerrar',
    sessionsRevokeTitle: '¿Cerrar esta sesión?',
    sessionsRevokeOthers: 'Cerrar las otras sesiones',
    sessionsRevokeOthersTitle: '¿Cerrar las otras sesiones?',
    sessionsRevokeOthersMessage: 'Todos los otros dispositivos tendrán que entrar de nuevo. Este sigue.',
    sessionsEmpty: 'No hay sesiones abiertas',
    sessionsEmptyHint: 'Los dispositivos en los que entres aparecen aquí.',
    sessionsLastUsed: (w) => 'último uso $w',
    sessionsSince: (w) => 'desde $w',
    sessionsRevokeMessage: (d) => '$d tendrá que entrar de nuevo.',
    failedShort: 'No funcionó',
    likeLabel: 'Me gusta',
    attentionCount: (n) => '$n cosas requieren atención',
    attentionTitle: 'Requieren atención',
    attentionOpenHint: 'Abre la lista de avisos',
  );

  /// Todos os textos (as funções com argumentos de exemplo), para teste.
  @visibleForTesting
  Map<String, String> get debugSamples => {
    'offlineError': offlineError,
    'genericError': genericError,
    'retry': retry,
    'loading': loading,
    'loadingMore': loadingMore,
    'loadMore': loadMore,
    'endOfList': endOfList,
    'loadFailed': loadFailed,
    'progressOver': progressOver('X'),
    'moreOptions': moreOptions,
    'checked': checked,
    'clearSelection': clearSelection,
    'selectedCount': selectedCount(2),
    'chatSending': chatSending,
    'chatSent': chatSent,
    'chatNotSent': chatNotSent,
    'chatDelivered': chatDelivered,
    'chatRead': chatRead,
    'sideMenu': sideMenu,
    'sideMenuOpen': sideMenuOpen,
    'sideMenuHint': sideMenuHint,
    'appearanceTheme': appearanceTheme,
    'appearanceOled': appearanceOled,
    'appearanceOledHint': appearanceOledHint,
    'appearanceColors': appearanceColors,
    'appearanceAppColor': appearanceAppColor,
    'helpTitle': helpTitle,
    'helpLearn': helpLearn,
    'helpLearnNote': helpLearnNote,
    'helpNews': helpNews,
    'helpNewsNote': helpNewsNote,
    'helpNewsUnseen': helpNewsUnseen(2),
    'tvConfirmTitle': tvConfirmTitle,
    'tvConfirmHint': tvConfirmHint(10),
    'tvActionsHint': tvActionsHint,
    'opensOutside': opensOutside,
    'achievementLabel': achievementLabel,
    'achievementEarned': achievementEarned,
    'achievementMissing': achievementMissing,
    'qrLabel': qrLabel,
    'dayStripOk': dayStripOk,
    'dayStripWarn': dayStripWarn,
    'dayStripBad': dayStripBad,
    'dayStripNone': dayStripNone,
    'chatThinking': chatThinking,
    'chatHint': chatHint,
    'send': send,
    'confirm': confirm,
    'cancel': cancel,
    'save': save,
    'name': name,
    'irreversibleWord': irreversibleWord,
    'typeToConfirm': typeToConfirm('X'),
    'pleaseWait': pleaseWait,
    'cancelling': cancelling,
    'discardTitle': discardTitle,
    'discardMessage': discardMessage,
    'discard': discard,
    'keepEditing': keepEditing,
    'photo': photo,
    'takePhoto': takePhoto,
    'opensCamera': opensCamera,
    'chooseFromGallery': chooseFromGallery,
    'removePhoto': removePhoto,
    'done': done,
    'nothingFound': nothingFound,
    'search': search,
    'clear': clear,
    for (var i = 0; i < months.length; i++) 'months[$i]': months[i],
    for (var i = 0; i < weekdayInitials.length; i++) 'weekdayInitials[$i]': weekdayInitials[i],
    for (var i = 0; i < weekdaysShort.length; i++) 'weekdaysShort[$i]': weekdaysShort[i],
    for (var i = 0; i < weekdaysLong.length; i++) 'weekdaysLong[$i]': weekdaysLong[i],
    'formatDate': formatDate(DateTime(2026, 10, 5)),
    'formatDayMonth': formatDayMonth(DateTime(2026, 10, 5)),
    'longDatePattern': longDatePattern('X', 2, 'X'),
    'previousMonth': previousMonth,
    'nextMonth': nextMonth,
    'backToCurrentMonth': backToCurrentMonth,
    'todaySuffix': todaySuffix,
    'markersCount': markersCount(2),
    'nothing': nothing,
    'less': less,
    'more': more,
    'close': close,
    'commandHint': commandHint,
    'recent': recent,
    'nothingFoundFor': nothingFoundFor('X'),
    'start': start,
    'next': next,
    'skip': skip,
    'pageOf': pageOf(2, 2),
    'firstSteps': firstSteps,
    'countOf': countOf(2, 2),
    'allDone': allDone,
    for (var i = 0; i < planNames.length; i++) 'planNames[$i]': planNames[i],
    'yourPlan': yourPlan,
    'monthly': monthly,
    'yearly': yearly,
    'yearlySavings': yearlySavings(2),
    'comparePlans': comparePlans,
    'restorePurchases': restorePurchases,
    'manageSubscription': manageSubscription,
    'confirmingSubscription': confirmingSubscription,
    'mostComplete': mostComplete,
    'currentPlan': currentPlan,
    'cheapestBadge': cheapestBadge,
    'cheapest': cheapest,
    'wasPrice': wasPrice('X'),
    'signInWithGoogle': signInWithGoogle,
    'seePlans': seePlans,
    'notNow': notNow,
    'paidPlanOnly': paidPlanOnly,
    'thisMonth': thisMonth,
    'quotaUsed': quotaUsed(2, 2, 'X'),
    'limitReached': limitReached('X'),
    'syncAllSaved': syncAllSaved,
    'syncPending': syncPending(2),
    'syncSending': syncSending,
    'syncFailed': syncFailed,
    'offline': offline,
    'syncOfflinePending': syncOfflinePending(2),
    'saved': saved,
    'waitingToSend': waitingToSend,
    'sendFailed': sendFailed,
    'requiredField': requiredField,
    'enterAmount': enterAmount,
    'enterNumber': enterNumber,
    'numberRange': numberRange(2, 2),
    'amount': amount,
    'backspaceHold': backspaceHold,
    'today': today,
    'tomorrow': tomorrow,
    'yesterday': yesterday,
    'otherDate': otherDate,
    'pickDate': pickDate,
    'pickTime': pickTime,
    'aiBadge': aiBadge,
    'aiThinking': aiThinking,
    'aiThinkingHint': aiThinkingHint,
    'aiApply': aiApply,
    'aiDismiss': aiDismiss,
    'aiSources': aiSources,
    'aiConfidence': aiConfidence,
    'time': time,
    'clearDate': clearDate,
    'choose': choose,
    'noTime': noTime,
    'clearTime': clearTime,
    'offlineBanner': offlineBanner,
    'backOnline': backOnline,
    'unreadCount': unreadCount('X', 2),
    'addPerson': addPerson,
    'morePeople': morePeople(2),
    'tabOf': tabOf('X', 2, 2),
    'cardsCount': cardsCount('X', 2),
    'searchMenu': searchMenu,
    'clearSearch': clearSearch,
    'menuNothingFound': menuNothingFound('X'),
    'plansAndSubscription': plansAndSubscription,
    'appearanceAndAbout': appearanceAndAbout,
    'themeSystem': themeSystem,
    'themeLight': themeLight,
    'themeDark': themeDark,
    'deleteMyAccount': deleteMyAccount,
    'signOut': signOut,
    'gaugeCheap': gaugeCheap,
    'gaugeNormal': gaugeNormal,
    'gaugeExpensive': gaugeExpensive,
    'gauge': gauge,
    'days': days,
    'remainingOf': remainingOf(2, 2, 'X'),
    'remaining': remaining('X', 'X'),
    'undo': undo,
    'before': before,
    'after': after,
    'compareLabel': compareLabel('X', 'X'),
    'stepDone': stepDone,
    'stepNow': stepNow,
    'stepNext': stepNext,
    'stepOf': stepOf(2, 2),
    'dismissTip': dismissTip,
    'back': back,
    'decrease': decrease,
    'increase': increase,
    'target': target,
    'noData': noData,
    'chartSummary': chartSummary('X', 'X', 'X'),
    'chartOf': chartOf('X'),
    'yourPoints': yourPoints,
    'pointsCount': pointsCount('X'),
    'pointsShort': pointsShort,
    'towardsLevel': towardsLevel('X'),
    'pointsToLevel': pointsToLevel('X', 'X'),
    'spentEarned': spentEarned('X', 'X', 2),
    'buy': buy,
    'sell': sell,
    'asset': asset,
    'changeOf': changeOf('X'),
    'areaChart': areaChart,
    'chartOfLabel': chartOfLabel('X'),
    'total': total,
    'donutSummary': donutSummary('X', 'X'),
    'flightLabel': flightLabel('X', 'X', 2),
    'showBoardingQr': showBoardingQr,
    'itemOf': itemOf(2, 2),
    'nOfTotal': nOfTotal(2, 2),
    'imageOf': imageOf(2, 2),
    'previousThumbs': previousThumbs,
    'nextThumbs': nextThumbs,
    'notifications': notifications,
    'newCount': newCount('X', 2),
    'newItem': newItem,
    'add': add,
    'newsCount': newsCount(2),
    'totalClosed': totalClosed,
    'missing': missing,
    'over': over,
    'shareOf': shareOf('X'),
    'confirmed': confirmed,
    'holdToConfirm': holdToConfirm,
    'holdConfirmLabel': holdConfirmLabel,
    'slideToConfirm': slideToConfirm,
    'stateLoading': stateLoading('X'),
    'stateDone': stateDone('X'),
    'stateFailed': stateFailed('X'),
    'totalBalance': totalBalance,
    'closeCards': closeCards,
    'openCards': openCards(2),
    'taskDone': taskDone,
    'taskPending': taskPending,
    'pickDay': pickDay,
    'monthOpenCalendar': monthOpenCalendar('X'),
    'authPartOf': authPartOf('X'),
    'withEvents': withEvents,
    'nowAt': nowAt('X'),
    'agoNow': agoNow,
    'agoMinutes': agoMinutes(2),
    'agoHours': agoHours(2),
    'agoYesterday': agoYesterday,
    'agoDays': agoDays(2),
    'sending': sending,
    'unavailable': unavailable,
    'deviceNoResponse': deviceNoResponse,
    'noPermission': noPermission,
    'turnOn': turnOn,
    'turnOff': turnOff,
    'openDetails': openDetails,
    'thermostatLabel': thermostatLabel,
    'thermostatCurrent': thermostatCurrent,
    'thermostatOff': thermostatOff,
    'thermostatHeating': thermostatHeating,
    'thermostatCooling': thermostatCooling,
    'thermostatIdle': thermostatIdle,
    'thermostatMode': thermostatMode,
    'thermostatModeOff': thermostatModeOff,
    'thermostatModeHeat': thermostatModeHeat,
    'thermostatModeCool': thermostatModeCool,
    'thermostatModeAuto': thermostatModeAuto,
    'codeBackspace': codeBackspace,
    'codeError': codeError,
    'codeDigits': codeDigits,
    'everyDay': everyDay,
    'weekdaysOnly': weekdaysOnly,
    'weekend': weekend,
    'weekdayPickerLabel': weekdayPickerLabel,
    for (var i = 0; i < weekdaysFull.length; i++) 'weekdaysFull[$i]': weekdaysFull[i],
    'loadingEllipsis': loadingEllipsis,
    'logbookEnd': logbookEnd,
    'logbookEmpty': logbookEmpty,
    'logbookLabel': logbookLabel,
    'stateBandsEmpty': stateBandsEmpty,
    'noReadings': noReadings,
    'chartNoReadings': chartNoReadings,
    'chartEmpty': chartEmpty,
    'showAll': showAll,
    'chartLoading': chartLoading,
    'chartMin': chartMin,
    'chartMax': chartMax,
    'chartLast': chartLast,
    'chartUntil': chartUntil,
    'emptyYet': emptyYet,
    'sortBy': sortBy,
    'ascending': ascending,
    'descending': descending,
    'searchIcon': searchIcon,
    'noIcon': noIcon,
    'noIconFor': noIconFor('X'),
    'moveUp': moveUp,
    'moveDown': moveDown,
    'duplicate': duplicate,
    'delete': delete,
    'enabled': enabled,
    'expand': expand,
    'collapse': collapse,
    'dragToReorder': dragToReorder,
    'dismiss': dismiss,
    'micIdle': micIdle,
    'micListening': micListening,
    'micProcessing': micProcessing,
    'micError': micError,
    'micHold': micHold,
    'micRelease': micRelease,
    'densityLabel': densityLabel,
    'densityCompact': densityCompact,
    'densityStandard': densityStandard,
    'densityComfortable': densityComfortable,
    'lockMessage': lockMessage,
    'unlock': unlock,
    'usePin': usePin,
    'useBiometrics': useBiometrics,
    'cameraLive': cameraLive,
    'cameraLoading': cameraLoading,
    'cameraError': cameraError,
    'cameraOffline': cameraOffline,
    'agoSeconds': agoSeconds(2),
    'agoDaysShort': agoDaysShort(2),
    'play': play,
    'pause': pause,
    'previous': previous,
    'nextTrack': nextTrack,
    'volume': volume,
    'position': position,
    'nothingPlaying': nothingPlaying,
    'weatherMin': weatherMin,
    'weatherMax': weatherMax,
    'humidity': humidity,
    'wind': wind,
    'weatherClear': weatherClear,
    'weatherClearNight': weatherClearNight,
    'weatherPartlyCloudy': weatherPartlyCloudy,
    'weatherCloudy': weatherCloudy,
    'weatherRain': weatherRain,
    'weatherStorm': weatherStorm,
    'weatherSnow': weatherSnow,
    'weatherFog': weatherFog,
    'weatherWind': weatherWind,
    'searching': searching,
    'foundCount': foundCount(2),
    'searchAgain': searchAgain,
    'dpadUp': dpadUp,
    'dpadDown': dpadDown,
    'dpadLeft': dpadLeft,
    'dpadRight': dpadRight,
    'dpadOk': dpadOk,
    'dpadHome': dpadHome,
    'dpadMenu': dpadMenu,
    'volumeUp': volumeUp,
    'volumeDown': volumeDown,
    'mute': mute,
    'channelUp': channelUp,
    'channelDown': channelDown,
    'volumeShort': volumeShort,
    'channelShort': channelShort,
    'unmute': unmute,
    'feelsLike': feelsLike,
    'rainChance': rainChance,
    'agendaEmptyDay': agendaEmptyDay,
    'deviceRun': deviceRun,
    'holdToTalk': holdToTalk,
    'localeSystemShort': localeSystemShort,
    'localeSystem': localeSystem,
    'unread': unread,
    'colorCustom': colorCustom,
    'colorPickOther': colorPickOther,
    'colorHue': colorHue,
    'colorSaturation': colorSaturation,
    'colorBrightness': colorBrightness,
    'colorHex': colorHex,
    'colorHexInvalid': colorHexInvalid,
    'allDay': allDay,
    'ranking': ranking,
    'copy': copy,
    'copied': copied,
    'dangerZone': dangerZone,
    'hiddenValue': hiddenValue,
    'showValues': showValues,
    'hideValues': hideValues,
    'invalidAmount': invalidAmount,
    'calculator': calculator,
    'toggleSign': toggleSign,
    'progressOf': progressOf('X', 'Y'),
    'progressLeft': progressLeft('X'),
    'progressOverBy': progressOverBy('X'),
    'progressToGo': progressToGo('X'),
    'goalReached': goalReached,
    'chatAction': chatAction,
    'chatConfirmed': chatConfirmed,
    'chatCancelled': chatCancelled,
    'chatFailed': chatFailed,
    'waitingElapsed': waitingElapsed(12),
    'estimateLabel': estimateLabel,
    'removeItem': removeItem('X'),
    'useCustom': useCustom('X'),
    'enterQuantity': enterQuantity,
    'invalidNumber': invalidNumber,
    'notNegative': notNegative,
    'mustBePositive': mustBePositive,
    'invalidValue': invalidValue,
    'ratingOf': ratingOf('4,5', 5),
    'starCount': starCount(3),
    'recommended': recommended,
    'included': included,
    'notIncluded': notIncluded,
    'attention': attention,
    'quickActions': quickActions,
    'image': image,
    'zoomHint': zoomHint,
    'tapToClose': tapToClose,
    'photoSource': photoSource,
    'addRow': addRow,
    'removeRow': removeRow,
    'repeaterDetails': repeaterDetails,
    'editValue': editValue,
    'termsNotice': termsNotice,
    'termsOfUse': termsOfUse,
    'privacyPolicy': privacyPolicy,
    'opensExternal': opensExternal,
    // v1.9 · movimento
    'appearanceSystemColors': appearanceSystemColors,
    // v1.9 · transições
    'celebrateGoal': celebrateGoal,
    'celebrateStreak': celebrateStreak,
    'celebrateFirstUse': celebrateFirstUse,
    // v1.9 · paridade_app
    'tourCount': tourCount,
    'tourNext': tourNext,
    'tourDone': tourDone,
    'wizardNext': wizardNext,
    'newsDialogSubtitle': newsDialogSubtitle,
    'newsWatch': newsWatch,
    'newsSeeAll': newsSeeAll,
    'newsMore': newsMore(2),
    'wizardSubmit': wizardSubmit,
    'wizardReview': wizardReview,
    'wizardSaveLater': wizardSaveLater,
    'wizardStep': wizardStep,
    'dateRangeLabel': dateRangeLabel,
    'dateRangeFrom': dateRangeFrom,
    'dateRangeTo': dateRangeTo,
    'dateRangeShortcuts': dateRangeShortcuts,
    'dateRange7d': dateRange7d,
    'dateRangeMonth': dateRangeMonth,
    'dateRangeLastMonth': dateRangeLastMonth,
    'otpLabel': otpLabel,
    'otpDigit': otpDigit,
    'tagFieldHint': tagFieldHint,
    'tagFieldChosen': tagFieldChosen,
    'auditTrailLabel': auditTrailLabel,
    'auditTrailEmpty': auditTrailEmpty,
    'auditTrailTo': auditTrailTo,
    'personTeam': personTeam,
    'whatsNewNew': whatsNewNew,
    'ganttLabel': ganttLabel,
    'ganttBar': ganttBar,
    'splitList': splitList,
    'splitEmpty': splitEmpty,
    // v1.9 · produto
    'notifMarkAllRead': notifMarkAllRead,
    'notifMarkRead': notifMarkRead,
    'notifArchive': notifArchive,
    'notifArchived': notifArchived,
    'notifInbox': notifInbox,
    'notifArchivedTab': notifArchivedTab,
    'notifUnarchive': notifUnarchive,
    'notifUnarchived': notifUnarchived,
    'notifArchivedEmptyTitle': notifArchivedEmptyTitle,
    'notifArchivedEmptyText': notifArchivedEmptyText,
    'notifEmptyTitle': notifEmptyTitle,
    'notifEmptyText': notifEmptyText,
    'notifUnread': notifUnread,
    'notifEnd': notifEnd,
    'notifLevelInfo': notifLevelInfo,
    'notifLevelWarning': notifLevelWarning,
    'notifLevelCritical': notifLevelCritical,
    'notifMute': notifMute,
    'notifSwipeRead': notifSwipeRead,
    'notifUnreadCount': notifUnreadCount(3),
    'assistantConversations': assistantConversations,
    'assistantNew': assistantNew,
    'assistantDelete': assistantDelete,
    'assistantDeleteConfirm': assistantDeleteConfirm,
    'assistantDeleteText': assistantDeleteText,
    'assistantNoConversations': assistantNoConversations,
    'assistantUntitled': assistantUntitled,
    'assistantCurrent': assistantCurrent,
    'assistantEmptyTitle': assistantEmptyTitle,
    'assistantFailed': assistantFailed,
    'assistantShortcuts': assistantShortcuts,
    'assistantExhausted': assistantExhausted,
    'assistantRemaining': assistantRemaining(3),
    'captureCamera': captureCamera,
    'captureCameraHint': captureCameraHint,
    'captureGallery': captureGallery,
    'captureGalleryHint': captureGalleryHint,
    'capturePaste': capturePaste,
    'capturePasteHint': capturePasteHint,
    'captureBarcode': captureBarcode,
    'captureBarcodeHint': captureBarcodeHint,
    'captureFile': captureFile,
    'captureFileHint': captureFileHint,
    'captureRecommended': captureRecommended,
    'captureUnavailable': captureUnavailable,
    // v1.9 · paridade web
    'syncFailedCount': syncFailedCount(2),
    'syncedAt': syncedAt('14:32'),
    'syncedOn': syncedOn('12/11'),
    'syncNever': syncNever,
    'syncNow': syncNow,
    // v1.10.0
    'filters': filters,
    'filtersActive': filtersActive,
    'filterClear': filterClear,
    'filterShow': filterShow,
    'jobQueued': jobQueued,
    'jobRunning': jobRunning,
    'jobDone': jobDone,
    'jobFailed': jobFailed,
    'jobError': jobError,
    'jobResult': jobResult,
    'jobTotal': jobTotal,
    'jobStageDone': jobStageDone,
    'jobStageFailed': jobStageFailed,
    'jobStageSkipped': jobStageSkipped,
    'jobStageRunning': jobStageRunning,
    'jobStagePending': jobStagePending,
    'treeLabel': treeLabel,
    'filterRemove': filterRemove('Situação', 'Pago'),
    'filterButton': filterButton(2),
    'filterShowResults': filterShowResults(12),
    'treeCount': treeCount(3),
    'appleContinue': appleContinue,
    'appleSignIn': appleSignIn,
    'passwordChangeTitle': passwordChangeTitle,
    'passwordCreateTitle': passwordCreateTitle,
    'passwordCreateHint': passwordCreateHint,
    'passwordCurrent': passwordCurrent,
    'passwordNew': passwordNew,
    'passwordConfirm': passwordConfirm,
    'passwordCurrentRequired': passwordCurrentRequired,
    'passwordMismatch': passwordMismatch,
    'passwordSave': passwordSave,
    'passwordSaved': passwordSaved,
    'logoutAnyway': logoutAnyway,
    'logoutPendingMessage': logoutPendingMessage,
    'deleteAccountWord': deleteAccountWord,
    'deleteAccountConfirm': deleteAccountConfirm,
    'passwordMinLength': passwordMinLength(8),
    'logoutPendingTitle': logoutPendingTitle(2),
    'forgotTitle': forgotTitle,
    'forgotIntro': forgotIntro,
    'forgotEmail': forgotEmail,
    'emailRequired': emailRequired,
    'emailInvalid': emailInvalid,
    'forgotSend': forgotSend,
    'forgotSentTitle': forgotSentTitle,
    'forgotPasteLink': forgotPasteLink,
    'forgotResend': forgotResend,
    'forgotResent': forgotResent,
    'resetTitle': resetTitle,
    'resetLink': resetLink,
    'resetLinkHelp': resetLinkHelp,
    'resetLinkRequired': resetLinkRequired,
    'resetDone': resetDone,
    'companyChooseTitle': companyChooseTitle,
    'companyNoneTitle': companyNoneTitle,
    'companyPickOther': companyPickOther,
    'companyInvites': companyInvites,
    'companyYours': companyYours,
    'companyLastUsed': companyLastUsed,
    'companySearch': companySearch,
    'companySearchEmpty': companySearchEmpty,
    'companyAccept': companyAccept,
    'companyDecline': companyDecline,
    'companyJoin': companyJoin,
    'companyCreate': companyCreate,
    'companyCreateOther': companyCreateOther,
    'companyLogout': companyLogout,
    'companyJoinTitle': companyJoinTitle,
    'companyJoinLinkTitle': companyJoinLinkTitle,
    'companyJoinMessage': companyJoinMessage,
    'companyJoinLinkMessage': companyJoinLinkMessage,
    'companyJoinCode': companyJoinCode,
    'companyJoinConfirm': companyJoinConfirm,
    'companyJoinRequired': companyJoinRequired,
    'companyCreateName': companyCreateName,
    'companyCreateHint': companyCreateHint,
    'companyCreateMessage': companyCreateMessage,
    'companyCreateConfirm': companyCreateConfirm,
    'companyCreateRequired': companyCreateRequired,
    'forgotLinkValidity': forgotLinkValidity(const Duration(minutes: 30)),
    'forgotSentMessage': forgotSentMessage('ana@email.com'),
    'companyEntering': companyEntering('Loja'),
    'companyDeclined': companyDeclined('Loja'),
    'companyNoneMessage': companyNoneMessage(true),
    'companyNoneNext': companyNoneNext(true),
    'sessionsHelp': sessionsHelp,
    'sessionsUnnamed': sessionsUnnamed,
    'sessionsCurrent': sessionsCurrent,
    'sessionsRevoke': sessionsRevoke,
    'sessionsRevokeTitle': sessionsRevokeTitle,
    'sessionsRevokeOthers': sessionsRevokeOthers,
    'sessionsRevokeOthersTitle': sessionsRevokeOthersTitle,
    'sessionsRevokeOthersMessage': sessionsRevokeOthersMessage,
    'sessionsEmpty': sessionsEmpty,
    'sessionsEmptyHint': sessionsEmptyHint,
    'sessionsLastUsed': sessionsLastUsed('06/10/2026 14:05'),
    'sessionsSince': sessionsSince('06/10/2026'),
    'sessionsRevokeMessage': sessionsRevokeMessage('Moto G'),
    'failedShort': failedShort,
    'likeLabel': likeLabel,
    'attentionCount': attentionCount(3),
    'attentionTitle': attentionTitle,
    'attentionOpenHint': attentionOpenHint,
  };

  /// Os idiomas prontos.
  static const supportedLocales = [Locale('pt', 'BR'), Locale('en'), Locale('es')];

  /// Para os `localizationsDelegates` do app (pt, en, es).
  static const LocalizationsDelegate<SsStrings> delegate = SsStringsDelegate();

  /// O pronto para [locale] (pelo idioma), ou nulo se não houver.
  static SsStrings? forLocale(Locale locale) => switch (locale.languageCode) {
    'pt' => pt,
    'en' => en,
    'es' => es,
    _ => null,
  };

  /// Os textos para este ponto da árvore (ver a ordem na doc da classe).
  static SsStrings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SsStringsScope>();
    if (scope?.strings != null) return scope!.strings!;
    final base = _base(context);
    return scope?.apply?.call(base) ?? base;
  }

  static SsStrings _base(BuildContext context) {
    final registrado = Localizations.of<SsStrings>(context, SsStrings);
    if (registrado != null) return registrado;
    final locale = Localizations.maybeLocaleOf(context);
    if (locale == null) return pt;
    // Sem idioma configurado, o Flutter fica em en-US com os textos padrão do
    // Material: aí o app não escolheu inglês, e vale o português.
    if (locale.languageCode == 'en') {
      final material = Localizations.of<MaterialLocalizations>(context, MaterialLocalizations);
      if (material == null || material is DefaultMaterialLocalizations) return pt;
    }
    return forLocale(locale) ?? pt;
  }

  SsStrings copyWith({
    Locale? locale,
    String? offlineError,
    String? genericError,
    String? retry,
    String? tvAcknowledge,
    String? tvBackHint,
    String? tvConfirmTitle,
    String Function(int s)? tvConfirmHint,
    String? tvActionsHint,
    String? loading,
    String? loadingMore,
    String? loadMore,
    String? endOfList,
    String? loadFailed,
    String Function(String pct)? progressOver,
    String? moreOptions,
    String? checked,
    String? clearSelection,
    String Function(int n)? selectedCount,
    String? chatSending,
    String? chatSent,
    String? chatNotSent,
    String? chatDelivered,
    String? chatRead,
    String? sideMenu,
    String? sideMenuOpen,
    String? sideMenuHint,
    String? appearanceTheme,
    String? appearanceOled,
    String? appearanceOledHint,
    String? appearanceColors,
    String? appearanceAppColor,
    String? helpTitle,
    String? helpLearn,
    String? helpLearnNote,
    String? helpNews,
    String? helpNewsNote,
    String Function(int n)? helpNewsUnseen,
    String? opensOutside,
    String? achievementLabel,
    String? achievementEarned,
    String? achievementMissing,
    String? qrLabel,
    String? dayStripOk,
    String? dayStripWarn,
    String? dayStripBad,
    String? dayStripNone,
    String? chatThinking,
    String? chatHint,
    String? send,
    String? confirm,
    String? cancel,
    String? save,
    String? name,
    String? irreversibleWord,
    String Function(String word)? typeToConfirm,
    String? pleaseWait,
    String? cancelling,
    String? discardTitle,
    String? discardMessage,
    String? discard,
    String? keepEditing,
    String? photo,
    String? takePhoto,
    String? opensCamera,
    String? chooseFromGallery,
    String? removePhoto,
    String? done,
    String? nothingFound,
    String? search,
    String? clear,
    List<String>? months,
    List<String>? weekdayInitials,
    List<String>? weekdaysShort,
    List<String>? weekdaysLong,
    String Function(DateTime d)? formatDate,
    String Function(DateTime d)? formatDayMonth,
    String Function(String weekday, int day, String month)? longDatePattern,
    String? previousMonth,
    String? nextMonth,
    String? backToCurrentMonth,
    String? todaySuffix,
    String Function(int n)? markersCount,
    String? nothing,
    String? less,
    String? more,
    String? close,
    String? commandHint,
    String? recent,
    String Function(String query)? nothingFoundFor,
    String? start,
    String? next,
    String? skip,
    String Function(int page, int total)? pageOf,
    String? firstSteps,
    String Function(int done, int total)? countOf,
    String? allDone,
    List<String>? planNames,
    String? yourPlan,
    String? monthly,
    String? yearly,
    String Function(int pct)? yearlySavings,
    String? comparePlans,
    String? restorePurchases,
    String? manageSubscription,
    String? confirmingSubscription,
    String? mostComplete,
    String? currentPlan,
    String? cheapestBadge,
    String? cheapest,
    String Function(String price)? wasPrice,
    String? signInWithGoogle,
    String? seePlans,
    String? notNow,
    String? paidPlanOnly,
    String? thisMonth,
    String Function(int used, int limit, String period)? quotaUsed,
    String Function(String text)? limitReached,
    String? syncAllSaved,
    String Function(int n)? syncPending,
    String? syncSending,
    String? syncFailed,
    String? offline,
    String Function(int n)? syncOfflinePending,
    String? saved,
    String? waitingToSend,
    String? sendFailed,
    String? requiredField,
    String? enterAmount,
    String? enterNumber,
    String Function(int min, int max)? numberRange,
    String? amount,
    String? backspaceHold,
    String? today,
    String? tomorrow,
    String? yesterday,
    String? otherDate,
    String? pickDate,
    String? pickTime,
    String? aiBadge,
    String? aiThinking,
    String? aiThinkingHint,
    String? aiApply,
    String? aiDismiss,
    String? aiSources,
    String? aiConfidence,
    String? time,
    String? clearDate,
    String? choose,
    String? noTime,
    String? clearTime,
    String? offlineBanner,
    String? backOnline,
    String Function(String name, int n)? unreadCount,
    String? addPerson,
    String Function(int n)? morePeople,
    String Function(String label, int index, int count)? tabOf,
    String Function(String title, int n)? cardsCount,
    String? searchMenu,
    String? clearSearch,
    String Function(String query)? menuNothingFound,
    String? plansAndSubscription,
    String? appearanceAndAbout,
    String? themeSystem,
    String? themeLight,
    String? themeDark,
    String? deleteMyAccount,
    String? signOut,
    String? gaugeCheap,
    String? gaugeNormal,
    String? gaugeExpensive,
    String? gauge,
    String? days,
    String Function(int left, int total, String unit)? remainingOf,
    String Function(String left, String unit)? remaining,
    String? undo,
    String? before,
    String? after,
    String Function(String a, String b)? compareLabel,
    String? stepDone,
    String? stepNow,
    String? stepNext,
    String Function(int step, int total)? stepOf,
    String? dismissTip,
    String? back,
    String? decrease,
    String? increase,
    String? target,
    String? noData,
    String Function(String min, String max, String last)? chartSummary,
    String Function(String? name)? chartOf,
    String? yourPoints,
    String Function(String n)? pointsCount,
    String? pointsShort,
    String Function(String level)? towardsLevel,
    String Function(String n, String level)? pointsToLevel,
    String Function(String title, String spent, int points)? spentEarned,
    String? buy,
    String? sell,
    String? asset,
    String Function(String pct)? changeOf,
    String? areaChart,
    String Function(String name)? chartOfLabel,
    String? total,
    String Function(String total, String parts)? donutSummary,
    String Function(String from, String to, int pct)? flightLabel,
    String? showBoardingQr,
    String Function(int i, int n)? itemOf,
    String Function(int i, int n)? nOfTotal,
    String Function(int i, int n)? imageOf,
    String? previousThumbs,
    String? nextThumbs,
    String? notifications,
    String Function(String label, int n)? newCount,
    String? newItem,
    String? add,
    String Function(int n)? newsCount,
    String? totalClosed,
    String? missing,
    String? over,
    String Function(String name)? shareOf,
    String? confirmed,
    String? holdToConfirm,
    String? holdConfirmLabel,
    String? slideToConfirm,
    String Function(String label)? stateLoading,
    String Function(String label)? stateDone,
    String Function(String label)? stateFailed,
    String? totalBalance,
    String? closeCards,
    String Function(int n)? openCards,
    String? taskDone,
    String? taskPending,
    String? pickDay,
    String Function(String month)? monthOpenCalendar,
    String Function(String brand)? authPartOf,
    String? withEvents,
    String Function(String time)? nowAt,
    String? agoNow,
    String Function(int n)? agoMinutes,
    String Function(int n)? agoHours,
    String? agoYesterday,
    String Function(int n)? agoDays,
    String? sending,
    String? unavailable,
    String? deviceNoResponse,
    String? noPermission,
    String? turnOn,
    String? turnOff,
    String? openDetails,
    String? thermostatLabel,
    String? thermostatCurrent,
    String? thermostatOff,
    String? thermostatHeating,
    String? thermostatCooling,
    String? thermostatIdle,
    String? thermostatMode,
    String? thermostatModeOff,
    String? thermostatModeHeat,
    String? thermostatModeCool,
    String? thermostatModeAuto,
    String? codeBackspace,
    String? codeError,
    String? codeDigits,
    String? everyDay,
    String? weekdaysOnly,
    String? weekend,
    String? weekdayPickerLabel,
    List<String>? weekdaysFull,
    String? loadingEllipsis,
    String? logbookEnd,
    String? logbookEmpty,
    String? logbookLabel,
    String? stateBandsEmpty,
    String? noReadings,
    String? chartNoReadings,
    String? chartEmpty,
    String? showAll,
    String? chartLoading,
    String? chartMin,
    String? chartMax,
    String? chartLast,
    String? chartUntil,
    String? emptyYet,
    String? sortBy,
    String? ascending,
    String? descending,
    String? searchIcon,
    String? noIcon,
    String Function(String query)? noIconFor,
    String? moveUp,
    String? moveDown,
    String? duplicate,
    String? delete,
    String? enabled,
    String? expand,
    String? collapse,
    String? dragToReorder,
    String? dismiss,
    String? micIdle,
    String? micListening,
    String? micProcessing,
    String? micError,
    String? micHold,
    String? micRelease,
    String? densityLabel,
    String? densityCompact,
    String? densityStandard,
    String? densityComfortable,
    String? lockMessage,
    String? unlock,
    String? usePin,
    String? useBiometrics,
    String? cameraLive,
    String? cameraLoading,
    String? cameraError,
    String? cameraOffline,
    String Function(int n)? agoSeconds,
    String Function(int n)? agoDaysShort,
    String? play,
    String? pause,
    String? previous,
    String? nextTrack,
    String? volume,
    String? position,
    String? nothingPlaying,
    String? weatherMin,
    String? weatherMax,
    String? humidity,
    String? wind,
    String? weatherClear,
    String? weatherClearNight,
    String? weatherPartlyCloudy,
    String? weatherCloudy,
    String? weatherRain,
    String? weatherStorm,
    String? weatherSnow,
    String? weatherFog,
    String? weatherWind,
    String? searching,
    String Function(int n)? foundCount,
    String? searchAgain,
    String? dpadUp,
    String? dpadDown,
    String? dpadLeft,
    String? dpadRight,
    String? dpadOk,
    String? dpadHome,
    String? dpadMenu,
    String? volumeUp,
    String? volumeDown,
    String? mute,
    String? channelUp,
    String? channelDown,
    String? volumeShort,
    String? channelShort,
    String? unmute,
    String? feelsLike,
    String? rainChance,
    String? agendaEmptyDay,
    String? deviceRun,
    String? holdToTalk,
    String? localeSystemShort,
    String? localeSystem,
    String? unread,
    String? colorCustom,
    String? colorPickOther,
    String? colorHue,
    String? colorSaturation,
    String? colorBrightness,
    String? colorHex,
    String? colorHexInvalid,
    String? allDay,
    String? ranking,
    String? copy,
    String? copied,
    String? dangerZone,
    String? hiddenValue,
    String? showValues,
    String? hideValues,
    String? invalidAmount,
    String? calculator,
    String? toggleSign,
    String Function(String value, String limit)? progressOf,
    String Function(String value)? progressLeft,
    String Function(String value)? progressOverBy,
    String Function(String value)? progressToGo,
    String? goalReached,
    String? chatAction,
    String? chatConfirmed,
    String? chatCancelled,
    String? chatFailed,
    String Function(int seconds)? waitingElapsed,
    String? estimateLabel,
    String Function(String label)? removeItem,
    String Function(String text)? useCustom,
    String? enterQuantity,
    String? invalidNumber,
    String? notNegative,
    String? mustBePositive,
    String? invalidValue,
    String Function(String value, int max)? ratingOf,
    String Function(int n)? starCount,
    String? recommended,
    String? included,
    String? notIncluded,
    String? attention,
    String? quickActions,
    String? image,
    String? zoomHint,
    String? tapToClose,
    String? photoSource,
    String? addRow,
    String? removeRow,
    String? repeaterDetails,
    String? editValue,
    String? termsNotice,
    String? termsOfUse,
    String? privacyPolicy,
    String? opensExternal,
    // v1.9 · movimento
    String? appearanceSystemColors,
    // v1.9 · transições
    String? celebrateGoal,
    String? celebrateStreak,
    String? celebrateFirstUse,
    // v1.9 · paridade_app
    String? tourCount,
    String? tourNext,
    String? tourDone,
    String? wizardNext,
    String? newsDialogSubtitle,
    String? newsWatch,
    String? newsSeeAll,
    String Function(int n)? newsMore,
    String? wizardSubmit,
    String? wizardReview,
    String? wizardSaveLater,
    String? wizardStep,
    String? dateRangeLabel,
    String? dateRangeFrom,
    String? dateRangeTo,
    String? dateRangeShortcuts,
    String? dateRange7d,
    String? dateRangeMonth,
    String? dateRangeLastMonth,
    String? otpLabel,
    String? otpDigit,
    String? tagFieldHint,
    String? tagFieldChosen,
    String? auditTrailLabel,
    String? auditTrailEmpty,
    String? auditTrailTo,
    String? personTeam,
    String? whatsNewNew,
    String? ganttLabel,
    String? ganttBar,
    String? splitList,
    String? splitEmpty,
    // v1.9 · produto
    String? notifMarkAllRead,
    String? notifMarkRead,
    String? notifArchive,
    String? notifArchived,
    String? notifInbox,
    String? notifArchivedTab,
    String? notifUnarchive,
    String? notifUnarchived,
    String? notifArchivedEmptyTitle,
    String? notifArchivedEmptyText,
    String? notifEmptyTitle,
    String? notifEmptyText,
    String? notifUnread,
    String? notifEnd,
    String? notifLevelInfo,
    String? notifLevelWarning,
    String? notifLevelCritical,
    String? notifMute,
    String? notifSwipeRead,
    String Function(int n)? notifUnreadCount,
    String? assistantConversations,
    String? assistantNew,
    String? assistantDelete,
    String? assistantDeleteConfirm,
    String? assistantDeleteText,
    String? assistantNoConversations,
    String? assistantUntitled,
    String? assistantCurrent,
    String? assistantEmptyTitle,
    String? assistantFailed,
    String? assistantShortcuts,
    String? assistantExhausted,
    String Function(int n)? assistantRemaining,
    String? captureCamera,
    String? captureCameraHint,
    String? captureGallery,
    String? captureGalleryHint,
    String? capturePaste,
    String? capturePasteHint,
    String? captureBarcode,
    String? captureBarcodeHint,
    String? captureFile,
    String? captureFileHint,
    String? captureRecommended,
    String? captureUnavailable,
  }) => SsStrings(
    locale: locale ?? this.locale,
    offlineError: offlineError ?? this.offlineError,
    genericError: genericError ?? this.genericError,
    retry: retry ?? this.retry,
    tvAcknowledge: tvAcknowledge ?? this.tvAcknowledge,
    tvBackHint: tvBackHint ?? this.tvBackHint,
    tvConfirmTitle: tvConfirmTitle ?? this.tvConfirmTitle,
    tvConfirmHint: tvConfirmHint ?? this.tvConfirmHint,
    tvActionsHint: tvActionsHint ?? this.tvActionsHint,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMore: loadMore ?? this.loadMore,
    endOfList: endOfList ?? this.endOfList,
    loadFailed: loadFailed ?? this.loadFailed,
    progressOver: progressOver ?? this.progressOver,
    moreOptions: moreOptions ?? this.moreOptions,
    checked: checked ?? this.checked,
    clearSelection: clearSelection ?? this.clearSelection,
    selectedCount: selectedCount ?? this.selectedCount,
    chatSending: chatSending ?? this.chatSending,
    chatSent: chatSent ?? this.chatSent,
    chatNotSent: chatNotSent ?? this.chatNotSent,
    chatDelivered: chatDelivered ?? this.chatDelivered,
    chatRead: chatRead ?? this.chatRead,
    sideMenu: sideMenu ?? this.sideMenu,
    sideMenuOpen: sideMenuOpen ?? this.sideMenuOpen,
    sideMenuHint: sideMenuHint ?? this.sideMenuHint,
    appearanceTheme: appearanceTheme ?? this.appearanceTheme,
    appearanceOled: appearanceOled ?? this.appearanceOled,
    appearanceOledHint: appearanceOledHint ?? this.appearanceOledHint,
    appearanceColors: appearanceColors ?? this.appearanceColors,
    appearanceAppColor: appearanceAppColor ?? this.appearanceAppColor,
    helpTitle: helpTitle ?? this.helpTitle,
    helpLearn: helpLearn ?? this.helpLearn,
    helpLearnNote: helpLearnNote ?? this.helpLearnNote,
    helpNews: helpNews ?? this.helpNews,
    helpNewsNote: helpNewsNote ?? this.helpNewsNote,
    helpNewsUnseen: helpNewsUnseen ?? this.helpNewsUnseen,
    opensOutside: opensOutside ?? this.opensOutside,
    achievementLabel: achievementLabel ?? this.achievementLabel,
    achievementEarned: achievementEarned ?? this.achievementEarned,
    achievementMissing: achievementMissing ?? this.achievementMissing,
    qrLabel: qrLabel ?? this.qrLabel,
    dayStripOk: dayStripOk ?? this.dayStripOk,
    dayStripWarn: dayStripWarn ?? this.dayStripWarn,
    dayStripBad: dayStripBad ?? this.dayStripBad,
    dayStripNone: dayStripNone ?? this.dayStripNone,
    chatThinking: chatThinking ?? this.chatThinking,
    chatHint: chatHint ?? this.chatHint,
    send: send ?? this.send,
    confirm: confirm ?? this.confirm,
    cancel: cancel ?? this.cancel,
    save: save ?? this.save,
    name: name ?? this.name,
    irreversibleWord: irreversibleWord ?? this.irreversibleWord,
    typeToConfirm: typeToConfirm ?? this.typeToConfirm,
    pleaseWait: pleaseWait ?? this.pleaseWait,
    cancelling: cancelling ?? this.cancelling,
    discardTitle: discardTitle ?? this.discardTitle,
    discardMessage: discardMessage ?? this.discardMessage,
    discard: discard ?? this.discard,
    keepEditing: keepEditing ?? this.keepEditing,
    photo: photo ?? this.photo,
    takePhoto: takePhoto ?? this.takePhoto,
    opensCamera: opensCamera ?? this.opensCamera,
    chooseFromGallery: chooseFromGallery ?? this.chooseFromGallery,
    removePhoto: removePhoto ?? this.removePhoto,
    done: done ?? this.done,
    nothingFound: nothingFound ?? this.nothingFound,
    search: search ?? this.search,
    clear: clear ?? this.clear,
    months: months ?? this.months,
    weekdayInitials: weekdayInitials ?? this.weekdayInitials,
    weekdaysShort: weekdaysShort ?? this.weekdaysShort,
    weekdaysLong: weekdaysLong ?? this.weekdaysLong,
    formatDate: formatDate ?? this.formatDate,
    formatDayMonth: formatDayMonth ?? this.formatDayMonth,
    longDatePattern: longDatePattern ?? this.longDatePattern,
    previousMonth: previousMonth ?? this.previousMonth,
    nextMonth: nextMonth ?? this.nextMonth,
    backToCurrentMonth: backToCurrentMonth ?? this.backToCurrentMonth,
    todaySuffix: todaySuffix ?? this.todaySuffix,
    markersCount: markersCount ?? this.markersCount,
    nothing: nothing ?? this.nothing,
    less: less ?? this.less,
    more: more ?? this.more,
    close: close ?? this.close,
    commandHint: commandHint ?? this.commandHint,
    recent: recent ?? this.recent,
    nothingFoundFor: nothingFoundFor ?? this.nothingFoundFor,
    start: start ?? this.start,
    next: next ?? this.next,
    skip: skip ?? this.skip,
    pageOf: pageOf ?? this.pageOf,
    firstSteps: firstSteps ?? this.firstSteps,
    countOf: countOf ?? this.countOf,
    allDone: allDone ?? this.allDone,
    planNames: planNames ?? this.planNames,
    yourPlan: yourPlan ?? this.yourPlan,
    monthly: monthly ?? this.monthly,
    yearly: yearly ?? this.yearly,
    yearlySavings: yearlySavings ?? this.yearlySavings,
    comparePlans: comparePlans ?? this.comparePlans,
    restorePurchases: restorePurchases ?? this.restorePurchases,
    manageSubscription: manageSubscription ?? this.manageSubscription,
    confirmingSubscription: confirmingSubscription ?? this.confirmingSubscription,
    mostComplete: mostComplete ?? this.mostComplete,
    currentPlan: currentPlan ?? this.currentPlan,
    cheapestBadge: cheapestBadge ?? this.cheapestBadge,
    cheapest: cheapest ?? this.cheapest,
    wasPrice: wasPrice ?? this.wasPrice,
    signInWithGoogle: signInWithGoogle ?? this.signInWithGoogle,
    seePlans: seePlans ?? this.seePlans,
    notNow: notNow ?? this.notNow,
    paidPlanOnly: paidPlanOnly ?? this.paidPlanOnly,
    thisMonth: thisMonth ?? this.thisMonth,
    quotaUsed: quotaUsed ?? this.quotaUsed,
    limitReached: limitReached ?? this.limitReached,
    syncAllSaved: syncAllSaved ?? this.syncAllSaved,
    syncPending: syncPending ?? this.syncPending,
    syncSending: syncSending ?? this.syncSending,
    syncFailed: syncFailed ?? this.syncFailed,
    offline: offline ?? this.offline,
    syncOfflinePending: syncOfflinePending ?? this.syncOfflinePending,
    saved: saved ?? this.saved,
    waitingToSend: waitingToSend ?? this.waitingToSend,
    sendFailed: sendFailed ?? this.sendFailed,
    requiredField: requiredField ?? this.requiredField,
    enterAmount: enterAmount ?? this.enterAmount,
    enterNumber: enterNumber ?? this.enterNumber,
    numberRange: numberRange ?? this.numberRange,
    amount: amount ?? this.amount,
    backspaceHold: backspaceHold ?? this.backspaceHold,
    today: today ?? this.today,
    tomorrow: tomorrow ?? this.tomorrow,
    yesterday: yesterday ?? this.yesterday,
    otherDate: otherDate ?? this.otherDate,
    pickDate: pickDate ?? this.pickDate,
    pickTime: pickTime ?? this.pickTime,
    aiBadge: aiBadge ?? this.aiBadge,
    aiThinking: aiThinking ?? this.aiThinking,
    aiThinkingHint: aiThinkingHint ?? this.aiThinkingHint,
    aiApply: aiApply ?? this.aiApply,
    aiDismiss: aiDismiss ?? this.aiDismiss,
    aiSources: aiSources ?? this.aiSources,
    aiConfidence: aiConfidence ?? this.aiConfidence,
    time: time ?? this.time,
    clearDate: clearDate ?? this.clearDate,
    choose: choose ?? this.choose,
    noTime: noTime ?? this.noTime,
    clearTime: clearTime ?? this.clearTime,
    offlineBanner: offlineBanner ?? this.offlineBanner,
    backOnline: backOnline ?? this.backOnline,
    unreadCount: unreadCount ?? this.unreadCount,
    addPerson: addPerson ?? this.addPerson,
    morePeople: morePeople ?? this.morePeople,
    tabOf: tabOf ?? this.tabOf,
    cardsCount: cardsCount ?? this.cardsCount,
    searchMenu: searchMenu ?? this.searchMenu,
    clearSearch: clearSearch ?? this.clearSearch,
    menuNothingFound: menuNothingFound ?? this.menuNothingFound,
    plansAndSubscription: plansAndSubscription ?? this.plansAndSubscription,
    appearanceAndAbout: appearanceAndAbout ?? this.appearanceAndAbout,
    themeSystem: themeSystem ?? this.themeSystem,
    themeLight: themeLight ?? this.themeLight,
    themeDark: themeDark ?? this.themeDark,
    deleteMyAccount: deleteMyAccount ?? this.deleteMyAccount,
    signOut: signOut ?? this.signOut,
    gaugeCheap: gaugeCheap ?? this.gaugeCheap,
    gaugeNormal: gaugeNormal ?? this.gaugeNormal,
    gaugeExpensive: gaugeExpensive ?? this.gaugeExpensive,
    gauge: gauge ?? this.gauge,
    days: days ?? this.days,
    remainingOf: remainingOf ?? this.remainingOf,
    remaining: remaining ?? this.remaining,
    undo: undo ?? this.undo,
    before: before ?? this.before,
    after: after ?? this.after,
    compareLabel: compareLabel ?? this.compareLabel,
    stepDone: stepDone ?? this.stepDone,
    stepNow: stepNow ?? this.stepNow,
    stepNext: stepNext ?? this.stepNext,
    stepOf: stepOf ?? this.stepOf,
    dismissTip: dismissTip ?? this.dismissTip,
    back: back ?? this.back,
    decrease: decrease ?? this.decrease,
    increase: increase ?? this.increase,
    target: target ?? this.target,
    noData: noData ?? this.noData,
    chartSummary: chartSummary ?? this.chartSummary,
    chartOf: chartOf ?? this.chartOf,
    yourPoints: yourPoints ?? this.yourPoints,
    pointsCount: pointsCount ?? this.pointsCount,
    pointsShort: pointsShort ?? this.pointsShort,
    towardsLevel: towardsLevel ?? this.towardsLevel,
    pointsToLevel: pointsToLevel ?? this.pointsToLevel,
    spentEarned: spentEarned ?? this.spentEarned,
    buy: buy ?? this.buy,
    sell: sell ?? this.sell,
    asset: asset ?? this.asset,
    changeOf: changeOf ?? this.changeOf,
    areaChart: areaChart ?? this.areaChart,
    chartOfLabel: chartOfLabel ?? this.chartOfLabel,
    total: total ?? this.total,
    donutSummary: donutSummary ?? this.donutSummary,
    flightLabel: flightLabel ?? this.flightLabel,
    showBoardingQr: showBoardingQr ?? this.showBoardingQr,
    itemOf: itemOf ?? this.itemOf,
    nOfTotal: nOfTotal ?? this.nOfTotal,
    imageOf: imageOf ?? this.imageOf,
    previousThumbs: previousThumbs ?? this.previousThumbs,
    nextThumbs: nextThumbs ?? this.nextThumbs,
    notifications: notifications ?? this.notifications,
    newCount: newCount ?? this.newCount,
    newItem: newItem ?? this.newItem,
    add: add ?? this.add,
    newsCount: newsCount ?? this.newsCount,
    totalClosed: totalClosed ?? this.totalClosed,
    missing: missing ?? this.missing,
    over: over ?? this.over,
    shareOf: shareOf ?? this.shareOf,
    confirmed: confirmed ?? this.confirmed,
    holdToConfirm: holdToConfirm ?? this.holdToConfirm,
    holdConfirmLabel: holdConfirmLabel ?? this.holdConfirmLabel,
    slideToConfirm: slideToConfirm ?? this.slideToConfirm,
    stateLoading: stateLoading ?? this.stateLoading,
    stateDone: stateDone ?? this.stateDone,
    stateFailed: stateFailed ?? this.stateFailed,
    totalBalance: totalBalance ?? this.totalBalance,
    closeCards: closeCards ?? this.closeCards,
    openCards: openCards ?? this.openCards,
    taskDone: taskDone ?? this.taskDone,
    taskPending: taskPending ?? this.taskPending,
    pickDay: pickDay ?? this.pickDay,
    monthOpenCalendar: monthOpenCalendar ?? this.monthOpenCalendar,
    authPartOf: authPartOf ?? this.authPartOf,
    withEvents: withEvents ?? this.withEvents,
    nowAt: nowAt ?? this.nowAt,
    agoNow: agoNow ?? this.agoNow,
    agoMinutes: agoMinutes ?? this.agoMinutes,
    agoHours: agoHours ?? this.agoHours,
    agoYesterday: agoYesterday ?? this.agoYesterday,
    agoDays: agoDays ?? this.agoDays,
    sending: sending ?? this.sending,
    unavailable: unavailable ?? this.unavailable,
    deviceNoResponse: deviceNoResponse ?? this.deviceNoResponse,
    noPermission: noPermission ?? this.noPermission,
    turnOn: turnOn ?? this.turnOn,
    turnOff: turnOff ?? this.turnOff,
    openDetails: openDetails ?? this.openDetails,
    thermostatLabel: thermostatLabel ?? this.thermostatLabel,
    thermostatCurrent: thermostatCurrent ?? this.thermostatCurrent,
    thermostatOff: thermostatOff ?? this.thermostatOff,
    thermostatHeating: thermostatHeating ?? this.thermostatHeating,
    thermostatCooling: thermostatCooling ?? this.thermostatCooling,
    thermostatIdle: thermostatIdle ?? this.thermostatIdle,
    thermostatMode: thermostatMode ?? this.thermostatMode,
    thermostatModeOff: thermostatModeOff ?? this.thermostatModeOff,
    thermostatModeHeat: thermostatModeHeat ?? this.thermostatModeHeat,
    thermostatModeCool: thermostatModeCool ?? this.thermostatModeCool,
    thermostatModeAuto: thermostatModeAuto ?? this.thermostatModeAuto,
    codeBackspace: codeBackspace ?? this.codeBackspace,
    codeError: codeError ?? this.codeError,
    codeDigits: codeDigits ?? this.codeDigits,
    everyDay: everyDay ?? this.everyDay,
    weekdaysOnly: weekdaysOnly ?? this.weekdaysOnly,
    weekend: weekend ?? this.weekend,
    weekdayPickerLabel: weekdayPickerLabel ?? this.weekdayPickerLabel,
    weekdaysFull: weekdaysFull ?? this.weekdaysFull,
    loadingEllipsis: loadingEllipsis ?? this.loadingEllipsis,
    logbookEnd: logbookEnd ?? this.logbookEnd,
    logbookEmpty: logbookEmpty ?? this.logbookEmpty,
    logbookLabel: logbookLabel ?? this.logbookLabel,
    stateBandsEmpty: stateBandsEmpty ?? this.stateBandsEmpty,
    noReadings: noReadings ?? this.noReadings,
    chartNoReadings: chartNoReadings ?? this.chartNoReadings,
    chartEmpty: chartEmpty ?? this.chartEmpty,
    showAll: showAll ?? this.showAll,
    chartLoading: chartLoading ?? this.chartLoading,
    chartMin: chartMin ?? this.chartMin,
    chartMax: chartMax ?? this.chartMax,
    chartLast: chartLast ?? this.chartLast,
    chartUntil: chartUntil ?? this.chartUntil,
    emptyYet: emptyYet ?? this.emptyYet,
    sortBy: sortBy ?? this.sortBy,
    ascending: ascending ?? this.ascending,
    descending: descending ?? this.descending,
    searchIcon: searchIcon ?? this.searchIcon,
    noIcon: noIcon ?? this.noIcon,
    noIconFor: noIconFor ?? this.noIconFor,
    moveUp: moveUp ?? this.moveUp,
    moveDown: moveDown ?? this.moveDown,
    duplicate: duplicate ?? this.duplicate,
    delete: delete ?? this.delete,
    enabled: enabled ?? this.enabled,
    expand: expand ?? this.expand,
    collapse: collapse ?? this.collapse,
    dragToReorder: dragToReorder ?? this.dragToReorder,
    dismiss: dismiss ?? this.dismiss,
    micIdle: micIdle ?? this.micIdle,
    micListening: micListening ?? this.micListening,
    micProcessing: micProcessing ?? this.micProcessing,
    micError: micError ?? this.micError,
    micHold: micHold ?? this.micHold,
    micRelease: micRelease ?? this.micRelease,
    densityLabel: densityLabel ?? this.densityLabel,
    densityCompact: densityCompact ?? this.densityCompact,
    densityStandard: densityStandard ?? this.densityStandard,
    densityComfortable: densityComfortable ?? this.densityComfortable,
    lockMessage: lockMessage ?? this.lockMessage,
    unlock: unlock ?? this.unlock,
    usePin: usePin ?? this.usePin,
    useBiometrics: useBiometrics ?? this.useBiometrics,
    cameraLive: cameraLive ?? this.cameraLive,
    cameraLoading: cameraLoading ?? this.cameraLoading,
    cameraError: cameraError ?? this.cameraError,
    cameraOffline: cameraOffline ?? this.cameraOffline,
    agoSeconds: agoSeconds ?? this.agoSeconds,
    agoDaysShort: agoDaysShort ?? this.agoDaysShort,
    play: play ?? this.play,
    pause: pause ?? this.pause,
    previous: previous ?? this.previous,
    nextTrack: nextTrack ?? this.nextTrack,
    volume: volume ?? this.volume,
    position: position ?? this.position,
    nothingPlaying: nothingPlaying ?? this.nothingPlaying,
    weatherMin: weatherMin ?? this.weatherMin,
    weatherMax: weatherMax ?? this.weatherMax,
    humidity: humidity ?? this.humidity,
    wind: wind ?? this.wind,
    weatherClear: weatherClear ?? this.weatherClear,
    weatherClearNight: weatherClearNight ?? this.weatherClearNight,
    weatherPartlyCloudy: weatherPartlyCloudy ?? this.weatherPartlyCloudy,
    weatherCloudy: weatherCloudy ?? this.weatherCloudy,
    weatherRain: weatherRain ?? this.weatherRain,
    weatherStorm: weatherStorm ?? this.weatherStorm,
    weatherSnow: weatherSnow ?? this.weatherSnow,
    weatherFog: weatherFog ?? this.weatherFog,
    weatherWind: weatherWind ?? this.weatherWind,
    searching: searching ?? this.searching,
    foundCount: foundCount ?? this.foundCount,
    searchAgain: searchAgain ?? this.searchAgain,
    dpadUp: dpadUp ?? this.dpadUp,
    dpadDown: dpadDown ?? this.dpadDown,
    dpadLeft: dpadLeft ?? this.dpadLeft,
    dpadRight: dpadRight ?? this.dpadRight,
    dpadOk: dpadOk ?? this.dpadOk,
    dpadHome: dpadHome ?? this.dpadHome,
    dpadMenu: dpadMenu ?? this.dpadMenu,
    volumeUp: volumeUp ?? this.volumeUp,
    volumeDown: volumeDown ?? this.volumeDown,
    mute: mute ?? this.mute,
    channelUp: channelUp ?? this.channelUp,
    channelDown: channelDown ?? this.channelDown,
    volumeShort: volumeShort ?? this.volumeShort,
    channelShort: channelShort ?? this.channelShort,
    unmute: unmute ?? this.unmute,
    feelsLike: feelsLike ?? this.feelsLike,
    rainChance: rainChance ?? this.rainChance,
    agendaEmptyDay: agendaEmptyDay ?? this.agendaEmptyDay,
    deviceRun: deviceRun ?? this.deviceRun,
    holdToTalk: holdToTalk ?? this.holdToTalk,
    localeSystemShort: localeSystemShort ?? this.localeSystemShort,
    localeSystem: localeSystem ?? this.localeSystem,
    unread: unread ?? this.unread,
    colorCustom: colorCustom ?? this.colorCustom,
    colorPickOther: colorPickOther ?? this.colorPickOther,
    colorHue: colorHue ?? this.colorHue,
    colorSaturation: colorSaturation ?? this.colorSaturation,
    colorBrightness: colorBrightness ?? this.colorBrightness,
    colorHex: colorHex ?? this.colorHex,
    colorHexInvalid: colorHexInvalid ?? this.colorHexInvalid,
    allDay: allDay ?? this.allDay,
    ranking: ranking ?? this.ranking,
    copy: copy ?? this.copy,
    copied: copied ?? this.copied,
    dangerZone: dangerZone ?? this.dangerZone,
    hiddenValue: hiddenValue ?? this.hiddenValue,
    showValues: showValues ?? this.showValues,
    hideValues: hideValues ?? this.hideValues,
    invalidAmount: invalidAmount ?? this.invalidAmount,
    calculator: calculator ?? this.calculator,
    toggleSign: toggleSign ?? this.toggleSign,
    progressOf: progressOf ?? this.progressOf,
    progressLeft: progressLeft ?? this.progressLeft,
    progressOverBy: progressOverBy ?? this.progressOverBy,
    progressToGo: progressToGo ?? this.progressToGo,
    goalReached: goalReached ?? this.goalReached,
    chatAction: chatAction ?? this.chatAction,
    chatConfirmed: chatConfirmed ?? this.chatConfirmed,
    chatCancelled: chatCancelled ?? this.chatCancelled,
    chatFailed: chatFailed ?? this.chatFailed,
    waitingElapsed: waitingElapsed ?? this.waitingElapsed,
    estimateLabel: estimateLabel ?? this.estimateLabel,
    removeItem: removeItem ?? this.removeItem,
    useCustom: useCustom ?? this.useCustom,
    enterQuantity: enterQuantity ?? this.enterQuantity,
    invalidNumber: invalidNumber ?? this.invalidNumber,
    notNegative: notNegative ?? this.notNegative,
    mustBePositive: mustBePositive ?? this.mustBePositive,
    invalidValue: invalidValue ?? this.invalidValue,
    ratingOf: ratingOf ?? this.ratingOf,
    starCount: starCount ?? this.starCount,
    recommended: recommended ?? this.recommended,
    included: included ?? this.included,
    notIncluded: notIncluded ?? this.notIncluded,
    attention: attention ?? this.attention,
    quickActions: quickActions ?? this.quickActions,
    image: image ?? this.image,
    zoomHint: zoomHint ?? this.zoomHint,
    tapToClose: tapToClose ?? this.tapToClose,
    photoSource: photoSource ?? this.photoSource,
    addRow: addRow ?? this.addRow,
    removeRow: removeRow ?? this.removeRow,
    repeaterDetails: repeaterDetails ?? this.repeaterDetails,
    editValue: editValue ?? this.editValue,
    termsNotice: termsNotice ?? this.termsNotice,
    termsOfUse: termsOfUse ?? this.termsOfUse,
    privacyPolicy: privacyPolicy ?? this.privacyPolicy,
    opensExternal: opensExternal ?? this.opensExternal,
    // v1.9 · movimento
    appearanceSystemColors: appearanceSystemColors ?? this.appearanceSystemColors,
    // v1.9 · transições
    celebrateGoal: celebrateGoal ?? this.celebrateGoal,
    celebrateStreak: celebrateStreak ?? this.celebrateStreak,
    celebrateFirstUse: celebrateFirstUse ?? this.celebrateFirstUse,
    // v1.9 · paridade_app
    tourCount: tourCount ?? this.tourCount,
    tourNext: tourNext ?? this.tourNext,
    tourDone: tourDone ?? this.tourDone,
    wizardNext: wizardNext ?? this.wizardNext,
    newsDialogSubtitle: newsDialogSubtitle ?? this.newsDialogSubtitle,
    newsWatch: newsWatch ?? this.newsWatch,
    newsSeeAll: newsSeeAll ?? this.newsSeeAll,
    newsMore: newsMore ?? this.newsMore,
    wizardSubmit: wizardSubmit ?? this.wizardSubmit,
    wizardReview: wizardReview ?? this.wizardReview,
    wizardSaveLater: wizardSaveLater ?? this.wizardSaveLater,
    wizardStep: wizardStep ?? this.wizardStep,
    dateRangeLabel: dateRangeLabel ?? this.dateRangeLabel,
    dateRangeFrom: dateRangeFrom ?? this.dateRangeFrom,
    dateRangeTo: dateRangeTo ?? this.dateRangeTo,
    dateRangeShortcuts: dateRangeShortcuts ?? this.dateRangeShortcuts,
    dateRange7d: dateRange7d ?? this.dateRange7d,
    dateRangeMonth: dateRangeMonth ?? this.dateRangeMonth,
    dateRangeLastMonth: dateRangeLastMonth ?? this.dateRangeLastMonth,
    otpLabel: otpLabel ?? this.otpLabel,
    otpDigit: otpDigit ?? this.otpDigit,
    tagFieldHint: tagFieldHint ?? this.tagFieldHint,
    tagFieldChosen: tagFieldChosen ?? this.tagFieldChosen,
    auditTrailLabel: auditTrailLabel ?? this.auditTrailLabel,
    auditTrailEmpty: auditTrailEmpty ?? this.auditTrailEmpty,
    auditTrailTo: auditTrailTo ?? this.auditTrailTo,
    personTeam: personTeam ?? this.personTeam,
    whatsNewNew: whatsNewNew ?? this.whatsNewNew,
    ganttLabel: ganttLabel ?? this.ganttLabel,
    ganttBar: ganttBar ?? this.ganttBar,
    splitList: splitList ?? this.splitList,
    splitEmpty: splitEmpty ?? this.splitEmpty,
    // v1.9 · produto
    notifMarkAllRead: notifMarkAllRead ?? this.notifMarkAllRead,
    notifMarkRead: notifMarkRead ?? this.notifMarkRead,
    notifArchive: notifArchive ?? this.notifArchive,
    notifArchived: notifArchived ?? this.notifArchived,
    notifInbox: notifInbox ?? this.notifInbox,
    notifArchivedTab: notifArchivedTab ?? this.notifArchivedTab,
    notifUnarchive: notifUnarchive ?? this.notifUnarchive,
    notifUnarchived: notifUnarchived ?? this.notifUnarchived,
    notifArchivedEmptyTitle: notifArchivedEmptyTitle ?? this.notifArchivedEmptyTitle,
    notifArchivedEmptyText: notifArchivedEmptyText ?? this.notifArchivedEmptyText,
    notifEmptyTitle: notifEmptyTitle ?? this.notifEmptyTitle,
    notifEmptyText: notifEmptyText ?? this.notifEmptyText,
    notifUnread: notifUnread ?? this.notifUnread,
    notifEnd: notifEnd ?? this.notifEnd,
    notifLevelInfo: notifLevelInfo ?? this.notifLevelInfo,
    notifLevelWarning: notifLevelWarning ?? this.notifLevelWarning,
    notifLevelCritical: notifLevelCritical ?? this.notifLevelCritical,
    notifMute: notifMute ?? this.notifMute,
    notifSwipeRead: notifSwipeRead ?? this.notifSwipeRead,
    notifUnreadCount: notifUnreadCount ?? this.notifUnreadCount,
    assistantConversations: assistantConversations ?? this.assistantConversations,
    assistantNew: assistantNew ?? this.assistantNew,
    assistantDelete: assistantDelete ?? this.assistantDelete,
    assistantDeleteConfirm: assistantDeleteConfirm ?? this.assistantDeleteConfirm,
    assistantDeleteText: assistantDeleteText ?? this.assistantDeleteText,
    assistantNoConversations: assistantNoConversations ?? this.assistantNoConversations,
    assistantUntitled: assistantUntitled ?? this.assistantUntitled,
    assistantCurrent: assistantCurrent ?? this.assistantCurrent,
    assistantEmptyTitle: assistantEmptyTitle ?? this.assistantEmptyTitle,
    assistantFailed: assistantFailed ?? this.assistantFailed,
    assistantShortcuts: assistantShortcuts ?? this.assistantShortcuts,
    assistantExhausted: assistantExhausted ?? this.assistantExhausted,
    assistantRemaining: assistantRemaining ?? this.assistantRemaining,
    captureCamera: captureCamera ?? this.captureCamera,
    captureCameraHint: captureCameraHint ?? this.captureCameraHint,
    captureGallery: captureGallery ?? this.captureGallery,
    captureGalleryHint: captureGalleryHint ?? this.captureGalleryHint,
    capturePaste: capturePaste ?? this.capturePaste,
    capturePasteHint: capturePasteHint ?? this.capturePasteHint,
    captureBarcode: captureBarcode ?? this.captureBarcode,
    captureBarcodeHint: captureBarcodeHint ?? this.captureBarcodeHint,
    captureFile: captureFile ?? this.captureFile,
    captureFileHint: captureFileHint ?? this.captureFileHint,
    captureRecommended: captureRecommended ?? this.captureRecommended,
    captureUnavailable: captureUnavailable ?? this.captureUnavailable,
  );
}

/// Carrega o [SsStrings] do idioma (pt, en, es). Com [apply], ajusta textos
/// em todos os idiomas: `SsStringsDelegate(apply: (s) => s.copyWith(...))`.
class SsStringsDelegate extends LocalizationsDelegate<SsStrings> {
  const SsStringsDelegate({this.apply});

  final SsStrings Function(SsStrings base)? apply;

  @override
  bool isSupported(Locale locale) => SsStrings.forLocale(locale) != null;

  @override
  Future<SsStrings> load(Locale locale) {
    final base = SsStrings.forLocale(locale) ?? SsStrings.pt;
    return SynchronousFuture(apply?.call(base) ?? base);
  }

  @override
  bool shouldReload(SsStringsDelegate old) => old.apply != apply;
}

/// Troca os textos dos componentes abaixo dele, por cima do idioma do app.
/// [SsStringsScope] fixa um objeto inteiro; [SsStringsScope.override] ajusta
/// o do idioma atual: `SsStringsScope.override(apply: (s) => s.copyWith(cancel: 'Voltar'), child: ...)`.
class SsStringsScope extends InheritedWidget {
  const SsStringsScope({super.key, required SsStrings this.strings, required super.child}) : apply = null;

  const SsStringsScope.override({
    super.key,
    required SsStrings Function(SsStrings base) this.apply,
    required super.child,
  }) : strings = null;

  final SsStrings? strings;
  final SsStrings Function(SsStrings base)? apply;

  @override
  bool updateShouldNotify(SsStringsScope old) => old.strings != strings || old.apply != apply;
}

/// Moeda e números: símbolo, separadores e locale. O padrão é o real em
/// pt-BR ("R$ 1.234,56"), independente do idioma dos textos; o app troca com
/// [SsFormatsScope] (ex.: [SsFormats.usd]).
@immutable
class SsFormats {
  const SsFormats({
    this.currencySymbol = r'R$',
    this.decimalSeparator = ',',
    this.thousandsSeparator = '.',
    this.symbolAfter = false,
    this.symbolSpace = true,
    this.locale = const Locale('pt', 'BR'),
    this.currencyCode = 'BRL',
  });

  /// Real: "R$ 1.234,56" (v0.15.2: o espaço é não separável, U+00A0).
  static const brl = SsFormats();

  /// Dólar: "$1,234.56".
  static const usd = SsFormats(
    currencySymbol: r'$',
    decimalSeparator: '.',
    thousandsSeparator: ',',
    symbolSpace: false,
    locale: Locale('en', 'US'),
    currencyCode: 'USD',
  );

  /// Euro: "1.234,56 €".
  static const eur = SsFormats(currencySymbol: '€', symbolAfter: true, locale: Locale('es', 'ES'), currencyCode: 'EUR');

  /// Espaço não separável entre o símbolo e o número: "R$" nunca fica sozinho
  /// no fim da linha (o mesmo que o `ss_money` da gem e o `Intl` do navegador).
  static const nbsp = '\u00A0';

  /// Símbolo de cada moeda (ISO 4217), o mesmo mapa do `ss_money` da gem
  /// (`ComponentesUi::Helpers::CURRENCY_SYMBOLS`). Fora dele, sai o próprio código.
  static const currencySymbols = {
    'BRL': r'R$',
    'USD': r'US$',
    'EUR': '€',
    'GBP': '£',
    'ARS': r'$',
    'CLP': r'$',
    'COP': r'$',
    'MXN': r'$',
    'UYU': r'$U',
    'PYG': '₲',
    'PEN': 'S/',
    'BOB': 'Bs',
    'CAD': r'CA$',
    'JPY': '¥',
  };

  /// Símbolo da moeda [iso] ("USD" → "US$"; "CHF" → "CHF").
  static String symbolFor(String iso) {
    final code = iso.trim().toUpperCase();
    return currencySymbols[code] ?? code;
  }

  /// Os separadores e a posição do símbolo de [base] (padrão: real, pt-BR),
  /// com a moeda [iso]: `money(4500, SsFormats.forCurrency('EUR'))` → "€ 45,00";
  /// "US$ 12,00", "CHF 10,00". [symbol] troca o do mapa ("ARS" em vez de "$").
  /// A mesma moeda da [base] devolve a própria [base]. Igual ao
  /// `ss_money(v, currency: "EUR")` da gem.
  static SsFormats forCurrency(String iso, {SsFormats base = brl, String? symbol}) {
    final code = iso.trim().toUpperCase();
    if (code == base.currencyCode && symbol == null) return base;
    final sym = symbol ?? symbolFor(code);
    return base.copyWith(
      currencySymbol: sym,
      currencyCode: code,
      // "$1,234.56" sem espaço, mas "CHF 1,234.56" com (código não cola no número).
      symbolSpace: base.symbolSpace || RegExp(r'[A-Za-z]$').hasMatch(sym),
    );
  }

  final String currencySymbol;
  final String decimalSeparator;
  final String thousandsSeparator;

  /// Símbolo depois do número ("10,00 €").
  final bool symbolAfter;

  /// Espaço entre símbolo e número (v0.15.2: não separável, [nbsp]).
  final bool symbolSpace;

  /// Locale dos números (para o app que formata com `intl`).
  final Locale locale;

  /// Código ISO 4217 da moeda ("BRL"); ver [forCurrency].
  final String currencyCode;

  /// O que vai antes do número ("R$\u00A0"), ou vazio. O espaço é o [nbsp].
  String get prefix => symbolAfter ? '' : (symbolSpace ? '$currencySymbol$nbsp' : currencySymbol);

  /// O que vai depois do número ("\u00A0€"), ou vazio.
  String get suffix => symbolAfter ? (symbolSpace ? '$nbsp$currencySymbol' : currencySymbol) : '';

  /// Quantidade sem zeros inúteis e, com [unit], a unidade depois:
  /// `qty(1.5, 'l')` → "1,5 L" (litro em maiúscula: na DM Mono "2 l" parece
  /// "21"), `qty(2)` → "2", `qty(0.25, 'kg')` → "0,25 kg". Nulo vira "—".
  String qty(num? q, [String? unit]) {
    if (q == null) return '—';
    final n = q == q.roundToDouble()
        ? q.toInt().toString()
        : q.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceAll('.', decimalSeparator);
    if (unit == null || unit.trim().isEmpty) return n;
    final u = unit.trim();
    return '$n ${u == 'l' ? 'L' : u}';
  }

  /// Inteiro com milhar: 1234 → "1.234".
  String integer(int n) {
    final s = n.abs().toString();
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(thousandsSeparator);
      b.write(s[i]);
    }
    return b.toString();
  }

  /// Centavos sem o símbolo: 123456 → "1.234,56".
  String amount(int cents) =>
      '${cents < 0 ? '-' : ''}${integer(cents.abs() ~/ 100)}$decimalSeparator${two(cents.abs() % 100)}';

  /// Centavos com o símbolo: "R$ 1.234,56"; nulo vira "—".
  String money(int? cents) {
    if (cents == null) return '—';
    return '${cents < 0 ? '-' : ''}$prefix${amount(cents.abs())}$suffix';
  }

  /// Texto → centavos ("1.234,56" → 123456), ou nulo se não der. Sem o
  /// separador decimal no texto, o ponto também vale como decimal ("12.5").
  int? parseMoney(String text) {
    var t = text.replaceAll(RegExp(r'[^0-9,.]'), '');
    if (t.isEmpty) return null;
    if (t.contains(decimalSeparator)) {
      t = t.replaceAll(thousandsSeparator, '').replaceAll(decimalSeparator, '.');
    } else if (decimalSeparator == '.') {
      t = t.replaceAll(thousandsSeparator, '');
    }
    final v = double.tryParse(t);
    return v == null ? null : (v * 100).round();
  }

  // v1.12.0 "Kit Brasil": os formatadores brasileiros (os mesmos `ss_cpf`, `ss_cnpj`, `ss_cep`, `ss_phone_br`,
  // `ss_boleto` e `ss_nfe_key` da gem). O formato é o do Brasil em qualquer idioma; parcial quando incompleto.

  /// "60472138553" → "604.721.385-53".
  String cpf(String? text) => SsBr.formatCpf(text);

  /// "11222333000181" → "11.222.333/0001-81" (o alfanumérico com as letras em maiúscula).
  String cnpj(String? text) => SsBr.formatCnpj(text);

  /// "01310100" → "01310-100".
  String cep(String? text) => SsBr.formatCep(text);

  /// "11987654321" → "(11) 98765-4321"; "+5511987654321" → "+55 (11) 98765-4321".
  String phoneBr(String? text) => SsBr.formatPhone(text);

  /// Linha digitável em blocos (47 ou 48 dígitos; o código de barras de 44 vira a linha).
  String boleto(String? text) => SsBr.formatBoleto(text);

  /// Chave de acesso da NF-e em 11 blocos de 4.
  String nfeKey(String? text) => SsBr.formatNfeKey(text);

  SsFormats copyWith({
    String? currencySymbol,
    String? decimalSeparator,
    String? thousandsSeparator,
    bool? symbolAfter,
    bool? symbolSpace,
    Locale? locale,
    String? currencyCode,
  }) => SsFormats(
    currencySymbol: currencySymbol ?? this.currencySymbol,
    decimalSeparator: decimalSeparator ?? this.decimalSeparator,
    thousandsSeparator: thousandsSeparator ?? this.thousandsSeparator,
    symbolAfter: symbolAfter ?? this.symbolAfter,
    symbolSpace: symbolSpace ?? this.symbolSpace,
    locale: locale ?? this.locale,
    currencyCode: currencyCode ?? this.currencyCode,
  );

  /// O do [SsFormatsScope] acima, ou [brl].
  static SsFormats of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SsFormatsScope>()?.formats ?? brl;

  @override
  bool operator ==(Object other) =>
      other is SsFormats &&
      other.currencySymbol == currencySymbol &&
      other.decimalSeparator == decimalSeparator &&
      other.thousandsSeparator == thousandsSeparator &&
      other.symbolAfter == symbolAfter &&
      other.symbolSpace == symbolSpace &&
      other.locale == locale &&
      other.currencyCode == currencyCode;

  @override
  int get hashCode =>
      Object.hash(currencySymbol, decimalSeparator, thousandsSeparator, symbolAfter, symbolSpace, locale, currencyCode);
}

/// Troca a moeda e os separadores dos componentes abaixo dele.
class SsFormatsScope extends InheritedWidget {
  const SsFormatsScope({super.key, required this.formats, required super.child});

  final SsFormats formats;

  @override
  bool updateShouldNotify(SsFormatsScope old) => old.formats != formats;
}

// v1.9 · produto: padrões (pt) das funções de texto (constantes, para o construtor).
String _v19NotifUnreadCount(int n) => n == 1 ? '1 não lida' : '$n não lidas';
String _v19AssistantRemaining(int n) => n == 1 ? '1 mensagem restante' : '$n mensagens restantes';
// v1.9 · paridade web: os textos pt de padrão (constantes, para o construtor).
String _syncFailedCountPt(int n) => n == 1 ? '1 com erro' : '$n com erro';
String _syncedAtPt(String time) => 'Sincronizado às $time';
String _syncedOnPt(String date) => 'Sincronizado em $date';
// v1.10.0: os textos pt de padrão (constantes, para o construtor).
String _v1100FilterRemovePt(String filter, String value) => 'Tirar o filtro $filter: $value';
String _v1100FilterButtonPt(int n) => n == 0 ? 'Filtros' : (n == 1 ? 'Filtros, 1 ativo' : 'Filtros, $n ativos');
String _v1100FilterShowResultsPt(int n) =>
    n == 0 ? 'Nenhum resultado' : (n == 1 ? 'Mostrar 1 resultado' : 'Mostrar $n resultados');
String _v1100TreeCountPt(int n) => n == 1 ? '1 item' : '$n itens';

String _newsMorePt(int n) =>
    n == 1 ? 'E mais 1 novidade em Ver todas as novidades.' : 'E mais $n novidades em Ver todas as novidades.';
String _newsMoreEn(int n) =>
    n == 1 ? 'And 1 more update in See all updates.' : 'And $n more updates in See all updates.';
String _newsMoreEs(int n) =>
    n == 1 ? 'Y 1 novedad más en Ver todas las novedades.' : 'Y $n novedades más en Ver todas las novedades.';

String _v1480PasswordMinLengthPt(int n) => 'Use pelo menos $n caracteres';

String _v1480LogoutPendingTitlePt(int n) => n == 1 ? 'Sair com 1 item sem enviar?' : 'Sair com $n itens sem enviar?';

// v1.50.0: "Esqueci a senha" e escolher empresa (pt).
String _v1500ForgotLinkValidityPt(Duration d) => d.inMinutes < 60
    ? 'Ele vale por ${d.inMinutes} minutos.'
    : d.inHours == 1
    ? 'Ele vale por 1 hora.'
    : 'Ele vale por ${d.inHours} horas.';
String _v1500ForgotSentMessagePt(String e) =>
    'Se existir uma conta com $e, o link para criar uma senha nova chega em instantes (olhe também o spam). '
    'Abra o link e escolha a senha; depois é só entrar aqui.';
String _v1500CompanyEnteringPt(String c) => 'Entrando em $c…';
String _v1500CompanyDeclinedPt(String c) => 'Convite de $c recusado.';
String _v1500CompanyNoneMessagePt(bool c) => c
    ? 'Você ainda não está em nenhuma empresa. Crie a sua, aceite um convite ou entre com o código que recebeu de '
          'quem gerencia a equipe.'
    : 'Você ainda não está em nenhuma empresa. Aceite um convite ou entre com o código que recebeu de quem gerencia '
          'a equipe.';
String _v1500CompanyNoneNextPt(bool c) =>
    c ? 'Crie uma empresa, aceite um convite ou entre com um código.' : 'Aceite um convite ou entre com um código.';
String _v1510SessionsLastUsedPt(String w) => 'último uso $w';

String _v1510SessionsSincePt(String w) => 'desde $w';

String _v1510SessionsRevokeMessagePt(String d) => '$d vai precisar entrar de novo.';

String _v11230AttentionCountPt(int n) => '$n coisas pedem atenção';
