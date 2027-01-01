/// Design system "Lista Clara" da MinhaSuite.
/// `import 'package:componentes_ui/componentes_ui.dart';`
library;

export 'src/app_theme.dart';
export 'src/density.dart';
export 'src/format.dart';
export 'src/illustrations.dart';
export 'src/motion.dart';
export 'src/motion_view.dart';
export 'src/safe_list_padding.dart';
export 'src/section.dart';
export 'src/skeleton.dart';
export 'src/space.dart';
export 'src/ss_action_button.dart';
export 'src/ss_async.dart';
export 'src/ss_async_sliver.dart';
export 'src/ss_aurora.dart';
export 'src/ss_auth_folhinha.dart';
export 'src/ss_auth_layout.dart';
export 'src/ss_badge.dart';
export 'src/ss_button.dart';
export 'src/ss_calendar.dart';
export 'src/ss_card.dart';
export 'src/ss_charts.dart';
export 'src/ss_chat.dart';
export 'src/ss_color_picker.dart';
export 'src/ss_command.dart';
export 'src/ss_compare.dart';
export 'src/ss_context_menu.dart';
export 'src/ss_controls.dart';
export 'src/ss_dialogs.dart';
export 'src/ss_empty_state.dart';
export 'src/ss_error_view.dart';
export 'src/ss_fields.dart';
export 'src/ss_fit.dart';
export 'src/ss_fly.dart';
export 'src/ss_gauge.dart';
export 'src/ss_soil_moisture.dart';
export 'src/ss_weekly_hours.dart';
export 'src/ss_hero.dart';
export 'src/ss_kanban.dart';
export 'src/ss_line_chart.dart';
export 'src/ss_list.dart';
export 'src/ss_menu.dart';
export 'src/ss_menu_layout.dart';
export 'src/ss_nav_bar.dart';
export 'src/ss_net_image.dart';
export 'src/ss_odometer.dart';
export 'src/ss_offer.dart';
export 'src/ss_offline.dart';
export 'src/ss_onboarding.dart';
export 'src/ss_open_card.dart';
export 'src/ss_palette_picker.dart';
export 'src/ss_picker.dart';
export 'src/ss_plan.dart';
export 'src/ss_plans_layout.dart';
export 'src/ss_money_text.dart';
export 'src/ss_progress.dart';
export 'src/ss_rows.dart';
export 'src/ss_scramble_text.dart';
export 'src/ss_screen_header.dart';
export 'src/ss_section_header.dart';
export 'src/ss_selection.dart';
export 'src/ss_shareable.dart';
export 'src/ss_sheet.dart';
export 'src/ss_stat.dart';
export 'src/ss_stepper.dart';
export 'src/ss_strings.dart';
export 'src/ss_swipe.dart';
export 'src/ss_sync.dart';
export 'src/ss_timeline.dart';
export 'src/ss_tip.dart';
export 'src/ss_toast.dart';
export 'src/ss_value_tile.dart';
export 'src/v09/a.dart';
export 'src/v09/b.dart';
export 'src/v10/controles.dart';
export 'src/v10/dados.dart';
export 'src/v10/casa.dart';
export 'src/v10/estrutura.dart';
export 'src/v10/tela.dart';
export 'src/v12/cards.dart';
export 'src/v13/paineis.dart';
export 'src/v13/textos.dart';
export 'src/v14/pecas.dart';
export 'src/v15/amount.dart';
export 'src/v15/bar_chart.dart' hide ssBarRange, ssBarExtremes;
export 'src/v15/chat_action.dart';
export 'src/v15/icons.dart';
export 'src/v15/privacy.dart';
export 'src/v15/progress_row.dart';
export 'src/v16/chart_legend.dart';
export 'src/v16/compare_table.dart';
export 'src/v16/diverging_bars.dart';
export 'src/v16/input_chip.dart';
export 'src/v16/rating.dart';
export 'src/v18/speed_dial.dart';
export 'src/v19/image_viewer.dart';
export 'src/v191/pecas.dart';
export 'src/v192/pecas.dart';
export 'src/v20/pecas.dart';
export 'src/v21/cue.dart';
export 'src/v24/ai_insight_card.dart';
export 'src/v27/side_menu.dart';
// v1.6: ajuda no menu lateral (Aprenda e Novidades).
export 'src/v160/help_menu.dart';
export 'src/v170/auth_cartaz.dart';
// v1.8: cartão de conquista.
export 'src/v180/achievement_card.dart';
export 'src/v27/chart_markers.dart' show SsChartMarker, SsChartMarkerKind;
export 'src/v28/day_strip.dart';
export 'src/v100/fonts.dart';
export 'src/version.dart';
export 'src/v130/appearance.dart';
// v1.5.2: sino de avisos (era a v0.25 do branch onda7).
export 'src/v25/bell.dart';
// v1.9 · movimento: skeleton que vira conteúdo e remoção com desfazer animado.
export 'src/v19/movimento/skeleton_switch.dart';
export 'src/v19/movimento/undoable_removal.dart';
// v1.94 · movimento: item que entra abrindo espaço e sai encolhendo (par do ss-animated-list).
export 'src/v19/movimento/animated_item.dart';
// v1.102 · botão de curtir com o coração que enche como líquido (par do Ss::LikeButtonComponent).
export 'src/v11020/like_button.dart';
// v1.117 · troca de conteúdo com efeito em registro (par do Ss::SwapComponent / ss-swap).
export 'src/v11170/swap.dart';
// v1.9 · transições: lista → detalhe, voltar preditivo, troca de dados nos gráficos,
// ilustrações dos estados vazios e a regra de comemoração.
export 'src/v19/transicoes/open_container.dart';
export 'src/v19/transicoes/predictive_back.dart';
export 'src/v19/transicoes/chart_transition.dart';
export 'src/v19/transicoes/illustrations.dart';
export 'src/v19/transicoes/celebration.dart';
// v1.9 · paridade_app: gantt, tour, assistente, período, código, etiquetas, histórico, depoimento,
// pessoa, mosaico, novidades, esqueleto por forma, lista + detalhe e a casca adaptável.
export 'src/v19/paridade_app/paridade_app.dart';
// v1.9 · produto: central de notificações, assistente com IA e formas de capturar.
export 'src/v19/produto/assistant_view.dart';
export 'src/v19/produto/capture_hub.dart';
export 'src/v19/produto/notification_center.dart';
// v1.9 · paridade web: a busca do menu lateral (SsSideMenu(search:)) e o cartão da fila de sincronização.
export 'src/v19/paridade_web/side_search.dart' show SsSideMenuSearch;
export 'src/v19/paridade_web/sync_panel.dart';
// v1.10.0: os pares Flutter que faltavam (cartão de produto, filtros, tarefa longa, árvore e balão).
export 'src/v1100/filter_sheet.dart';
export 'src/v1100/job_progress.dart';
export 'src/v1100/popover.dart';
export 'src/v1100/product_card.dart';
export 'src/v1100/tree_view.dart';
// v1.11.0 "adaptativa": a plataforma (SsPlatform, SsPlatformScope) e o botão de entrar com a Apple.
export 'src/v1110/apple_button.dart';
export 'src/v1110/platform.dart';
// v1.12.0 "Kit Brasil": Pix, boleto, CEP, CPF/CNPJ, NF-e, o QR puro-Dart e o colar inteligente.
export 'src/v1120/br.dart';
export 'src/v1120/fields.dart';
export 'src/v1120/nfe_card.dart';
export 'src/v1120/paste_detector.dart';
export 'src/v1120/pix_card.dart';
export 'src/v1120/qr.dart';
export 'src/v1120/smart_paste.dart';
export 'src/v1120/strings.dart';
// v1.13.0 "confiança na IA e suíte": explicar o valor, prévia da ação da IA, desde a última visita, continuar no outro
// aparelho, a suíte, o conflito, o valor falado e os textos.
export 'src/v1130/ai_action_preview.dart';
export 'src/v1130/conflict_resolver.dart';
export 'src/v1130/continue_on.dart';
export 'src/v1130/explain.dart';
export 'src/v1130/since_last_visit.dart';
export 'src/v1130/speech.dart';
export 'src/v1130/spoken_amount.dart';
export 'src/v1130/strings.dart';
export 'src/v1130/suite_switcher.dart';
// v1.14.0 "interface e animação": gráfico que se arrasta, período × anterior, linha que se expande, folha com 3
// alturas, fundo de manchas, check que se desenha, cartão que inclina e a troca de aba com eixo compartilhado.
export 'src/v1140/detent_sheet.dart';
export 'src/v1140/expandable_row.dart';
export 'src/v1140/mesh_background.dart';
export 'src/v1140/period_compare.dart';
export 'src/v1140/scrub.dart';
export 'src/v1140/shared_axis.dart';
export 'src/v1140/strings.dart';
export 'src/v1140/success_check.dart';
export 'src/v1140/tilt_card.dart';
// v1.14.7: a escala redonda dos gráficos e o vazio com tudo zero.
export 'src/v1147/chart_scale.dart';
// v1.16.0: novidades depois de entrar (showSsNewsDialog ↔ Ss::NewsDialogComponent).
export 'src/v1160/news_dialog.dart';
// v1.22.0: grade de escala (SsRosterGrid ↔ Ss::RosterGridComponent) com a lista do dia no celular.
export 'src/v1220/roster_grid.dart';
// v1.30.0: fichas de ordenação para lista que não é tabela (SsSortChips + SsSortArrow; o SsDataTable usa as mesmas).
export 'src/v1300/sort_chips.dart';
// v1.47.0: a primeira abertura única dos apps (modal de novidades → "O que mudou" → passeio).
export 'src/v1470/first_run.dart';
// v1.48.0: peças de conta (folha de trocar/criar senha, sair com itens sem enviar, excluir conta com EXCLUIR).
export 'src/v1480/account.dart';
// v1.50.0: "Esqueci a senha" (pedir link + senha nova) e escolher/entrar em empresa, iguais nos apps.
export 'src/v1500/company_chooser.dart';
export 'src/v1500/password_reset.dart';
// v1.51.0: tela de Sessões (SsSession + SsSessionsView, corpo comum ou sliver; a API é do app, por callback).
export 'src/v1510/sessions.dart';
// v1.57.0: o teto da fonte do sistema (SsTextScaleClamp, ssMaxTextScale), o mesmo valor da auditoria.
export 'src/v1570/text_scale.dart';
// v1.61.0: a caixa da IA (SsAiInbox, SsAiInboxItem) e o cartão de aprovação (SsApprovalCard), com os textos
// (SsAgentStrings).
export 'src/v1610/ai_inbox.dart';
export 'src/v1610/approval_card.dart';
export 'src/v1610/strings.dart';
// v1.70.0: o voto "Útil / Não útil" num aviso da IA (SsFeedbackVote), com os textos (SsFeedbackStrings).
export 'src/v1700/feedback_vote.dart';
export 'src/v1700/strings.dart';
// v1.75.0: o bloqueio por biometria/PIN do app (SsLockGate, SsLockResult, ssConfirmLockToggle), com os textos
// (SsLockStrings); o app autentica pelo plugin dele, por callback.
export 'src/v1750/lock_gate.dart';
export 'src/v1750/strings.dart';
export 'src/v1780/strings.dart';
// v1.84.0: troca de tema claro ↔ escuro em círculo a partir do toque (SsThemeReveal no builder do MaterialApp).
export 'src/v1840/theme_reveal.dart' show SsThemeReveal, SsThemeRevealState;
// v1.93.0: o ímã, que puxa de leve o filho para o mouse (SsMagnetic; no botão, SsButton(magnetic: true)).
export 'src/v1930/magnetic.dart' show SsMagnetic;
export 'src/v11140/focus.dart' show SsFocusRing, SsBackKey, ssOkKeys, ssOkHold, ssFocusVisible;
export 'src/v11150/tv_notice.dart' show SsTvNotice, SsTvNoticeLevel, SsTvNoticeAction;
// v1.118.0: a confirmação na TV (Cancelar com o foco, Voltar e 10 s sem tecla cancelam).
export 'src/v11180/tv_confirm.dart' show SsTvConfirm;
// v1.116.0: acordar o quiosque/protetor pelo teclado e pelo controle remoto da TV.
export 'src/v11160/key_wake.dart' show SsKeyWake;
export 'src/v11160/focus_edge.dart' show SsFocusEdge;
// v1.123.0: hierarquia da tela inicial (ui-design 4b): a marca do herói, o respiro do botão flutuante dado pelo
// pacote (SsFabScaffold/SsFabScope) e a linha que resume os avisos com a folha da lista.
export 'src/v11230/hierarquia.dart'
    show SsHeroSlot, SsFabScope, SsFabScaffold, SsAttentionLine, SsAttentionItem, SsAttentionAction;
// v1.125.0: a tela de ponta a ponta (ui-design 6b): o helper do main e as barras do sistema pelo tema.
export 'src/v11250/system_bars.dart' show ssEdgeToEdge, SsSystemBars;
// v1.132.0: a luz ambiente da foto de destaque (SsAmbientLight, também pela opção ambient: do SsSliverHeader) e o
// halo atrás do número de destaque só no escuro (SsHalo, também pela opção halo: do SsHeroCard), ui-design 6b.
export 'src/v11320/ambient_light.dart' show SsAmbientLight, SsHalo;
// v1.139.0: o cartão da guia/boleto a pagar (SsBoletoCard, par do Ss::BoletoCardComponent): valor, vencimento,
// composição com total, a linha digitável em blocos com o copiar e o estado (em aberto, vencido, pago, expirado).
export 'src/v11390/boleto_card.dart' show SsBoletoCard, SsBoletoRow, SsBoletoStatus;
