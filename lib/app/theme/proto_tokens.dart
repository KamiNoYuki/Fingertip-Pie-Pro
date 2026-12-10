// 原型 token（08 `design/tokens.dart` 的组件级映射）。
//
// 规则（Codex 审查五 U26 决定）：08 的值只作视觉映射参考，
// 不能整文件替换正式项目的 `AppColors`；新增组件的原型色先落这里，
// 各页面施工时再按组件补齐。浅色/深色成对出现；08 未单列深色值的，
// 沿用浅色值（见 `阶段三/token-映射表.md`）。
//
// 注意：`AppColors`（旧设计体系的粗语义色）本批不动——它仍喂给所有
// 现有页面；等各页面按原型重写后，在批 7 收尾时再对账处理。

import 'package:flutter/material.dart';

import 'navigation_tokens.dart';

@immutable
class ProtoTokens extends ThemeExtension<ProtoTokens> {
  const ProtoTokens({
    required this.gold,
    required this.ink,
    required this.muted,
    required this.surface,
    required this.pageBackground,
    required this.divider,
    required this.focus,
    required this.toastFill,
    required this.toastText,
    required this.pullText,
    required this.pullReady,
    required this.pullTrack,
    required this.pullProgress,
    required this.stateStroke,
    required this.stateWave,
    required this.stateStar,
    required this.loginScrollBg,
    required this.loginGlassFill,
    required this.loginOutline,
    required this.loginShadow,
    required this.loginInk,
    required this.loginAccentBar,
    required this.loginMuted,
    required this.loginFieldFill,
    required this.loginFieldBorder,
    required this.loginFieldFocusBorder,
    required this.loginFieldIcon,
    required this.loginFieldDisabledFill,
    required this.loginError,
    required this.loginSubmit,
    required this.loginSubmitDisabledFill,
    required this.loginSubmitLoading,
    required this.loginSubmitDisabledText,
    required this.loginConsentBorder,
    required this.loginConsentGold,
    required this.loginConsentChecked,
    required this.loginConsentBoxFill,
    required this.gateViewBg,
    required this.gateCard,
    required this.gateLine,
    required this.gateAccent,
    required this.gateSoft,
    required this.settingsViewBg,
    required this.settingsMuted,
    required this.settingsLine,
    required this.settingsIconBg,
    required this.settingsAccent,
    required this.settingsSectionMark,
    required this.settingsChevron,
    required this.settingsDestructiveTitle,
    required this.settingsDestructiveIconFill,
    required this.settingsDestructiveIconText,
    required this.settingsModalFill,
    required this.settingsModalInk,
    required this.settingsModalMuted,
    required this.settingsModalLine,
    required this.settingsModalIconBg,
    required this.settingsModalAccent,
    required this.settingsLogoutIconFill,
    required this.settingsLogoutIconText,
    required this.settingsDanger,
    required this.settingsPrimary,
    required this.settingsRadioBorder,
    required this.settingsRadioSelected,
    required this.settingsOverlayBg,
    required this.settingsDialogBorder,
    required this.navigation,
    // -- 广场（08 `plaza_page.dart` / `activity_row.dart` / `side_indicator.dart`）--
    required this.plazaSearchFill,
    required this.plazaSearchPlaceholder,
    required this.plazaSearchIcon,
    required this.plazaSearchClear,
    required this.plazaQueueFill,
    required this.plazaQueueBorder,
    required this.plazaQueueText,
    required this.plazaMenuFill,
    required this.plazaMenuBorder,
    required this.plazaMenuChosenFill,
    required this.plazaMenuChosenText,
    required this.plazaMenuShadow,
    required this.plazaBodyText,
    required this.plazaMetaText,
    required this.plazaHintText,
    required this.plazaCapacityText,
    required this.plazaFractionText,
    required this.plazaProgressTrack,
    required this.plazaProgressFill,
    required this.plazaEmptyTitle,
    required this.plazaEmptyDesc,
    required this.plazaStateText,
    required this.plazaStateTitle,
    required this.plazaActionBorder,
    required this.plazaActionFill,
    required this.plazaActionText,
    required this.plazaMoreBorder,
    required this.plazaMoreFill,
    required this.plazaMoreIcon,
    required this.plazaMoreText,
    required this.plazaRibbonFill,
    required this.plazaRibbonText,
    required this.plazaRibbonBorder,
    required this.plazaCoverPlaceholder,
    required this.plazaSkeletonBlock,
    required this.plazaSkeletonShine,
    required this.plazaSideTrackFill,
    required this.plazaSideTrackHoldingFill,
    required this.plazaSideTrackHoldingBorder,
    required this.plazaSideDot,
    required this.plazaPickerBorder,
    required this.plazaPickerOptionText,
    required this.plazaPickerPreviewText,
    required this.plazaPickerCaptionFill,
    required this.plazaPickerShadow,
    required this.plazaPickerShadow2,
    required this.plazaPickerPreviewShadow,
    required this.plazaPickerGradientTop,
    required this.plazaPickerGradientBottom,
    required this.plazaPickerPreviewGradient1,
    required this.plazaPickerPreviewGradient2,
    required this.plazaPickerPreviewGradient3,
    required this.plazaBrandMarkA,
    required this.plazaBrandMarkB,
    // -- 详情（08 `detail_page.dart` 的 `_Light` / `PlazaColorsDark` 的 `dt-*`）--
    required this.detailView,
    required this.detailHeadBorder,
    required this.detailHeadText,
    required this.detailPhotoBg,
    required this.detailPlateFill,
    required this.detailPlateText,
    required this.detailTitle,
    required this.detailChipFill,
    required this.detailChipText,
    required this.detailChipGoldFill,
    required this.detailChipGoldText,
    required this.detailChipBlueFill,
    required this.detailChipBlueText,
    required this.detailChipGreenFill,
    required this.detailChipGreenText,
    required this.detailOpenNote,
    required this.detailCapBorder,
    required this.detailCapFill,
    required this.detailCapIcon,
    required this.detailCapTop,
    required this.detailCapStrong,
    required this.detailBarTrack,
    required this.detailBarFill,
    required this.detailPanelFill,
    required this.detailPanelBorder,
    required this.detailEyebrow,
    required this.detailSignRowDivider,
    required this.detailSignSub,
    required this.detailSmallBtnFill,
    required this.detailSmallBtnText,
    required this.detailSmallBtnBorder,
    required this.detailSmallBtnDisabledFill,
    required this.detailSmallBtnDisabledText,
    required this.detailSmallBtnDisabledBorder,
    required this.detailInlineOk,
    required this.detailInlineMuted,
    required this.detailQuickDivider,
    required this.detailQuickIcon,
    required this.detailQuickLabel,
    required this.detailQuickStrong,
    required this.detailWayfinderBorder,
    required this.detailWayfinderFill,
    required this.detailWayfinderLabel,
    required this.detailWayfinderLabelFill,
    required this.detailJumpBtn,
    required this.detailJumpIconFill,
    required this.detailJumpIcon,
    required this.detailReadTitle,
    required this.detailReadTitleMark,
    required this.detailReadDivider,
    required this.detailSecHead,
    required this.detailSecNote,
    required this.detailRowKey,
    required this.detailRowVal,
    required this.detailMiniHeading,
    required this.detailRuleFill,
    required this.detailRuleText,
    required this.detailRemainingVal,
    required this.detailParagraph,
    required this.detailCourseFill,
    required this.detailCourseBorder,
    required this.detailCourseIconFill,
    required this.detailCourseIcon,
    required this.detailCourseSmall,
    required this.detailStickyFill,
    required this.detailStickyBorder,
    required this.detailStickyNote,
    required this.detailPrimary,
    required this.detailSecondaryText,
    required this.detailSecondaryBorder,
    required this.detailBtnDisabledFill,
    required this.detailBtnDisabledText,
    required this.detailBtnDisabledBorder,
    required this.detailRegistered,
    required this.detailRegisteredSmall,
    required this.detailRegisteredDot,
    required this.detailPreNoticeBorder,
    required this.detailPreNoticeFill,
    required this.detailPreNoticeText,
    required this.detailPreNoticeIcon,
    required this.detailPreNoticeClose,
    required this.detailModalOverlay,
    required this.detailSheetFill,
    required this.detailSheetHeading,
    required this.detailSheetText,
    required this.detailSheetInputBorder,
    required this.detailSheetInputFill,
    required this.detailSheetInputText,
    required this.detailChoiceBorder,
    required this.detailChoiceFill,
    required this.detailChoiceText,
    required this.detailChoiceAccent,
    required this.detailRatingBorder,
    required this.detailRatingText,
    required this.detailRatingFill,
    required this.detailRatingActive,
    required this.detailError,
    // -- 队列（08 `queue_page.dart` 的 `_Light` / `PlazaColorsDark` 的 `q-*`）--
    required this.queueView,
    required this.queueHeadBorder,
    required this.queueHeadTitle,
    required this.queueSelectMode,
    required this.queueGroupMark,
    required this.queueGroupTitle,
    required this.queueGroupCount,
    required this.queueGroupLine,
    required this.queueItemDivider,
    required this.queueItemSelectedFill,
    required this.queueCoverBg,
    required this.queueTitle,
    required this.queueBadgeWaitingFill,
    required this.queueBadgeWaitingText,
    required this.queueBadgeSuccessFill,
    required this.queueBadgeSuccessText,
    required this.queueBadgeErrorFill,
    required this.queueBadgeErrorText,
    required this.queueBadgeUncertainFill,
    required this.queueBadgeUncertainText,
    required this.queueBadgeMutedFill,
    required this.queueBadgeMutedText,
    required this.queueRole,
    required this.queueLine,
    required this.queueLineIcon,
    required this.queueMessage,
    required this.queueItemActionBorder,
    required this.queueItemActionText,
    required this.queueEmpty,
    required this.queueEmptyIconFill,
    required this.queueEmptyIconText,
    required this.queueEmptyStrong,
    required this.queueEmptyBtn,
    required this.queueFooterFill,
    required this.queueFooterBorder,
    required this.queueCount,
    required this.queueCountB,
    required this.queueToolbarBtn,
    required this.queueToolbarBtnDivider,
    required this.queueToolbarBtnDisabled,
    // -- 个人中心业务页（08 `PfColors` / `PfColorsDark`）--
    required this.pfBg,
    required this.pfCard,
    required this.pfText,
    required this.pfMuted,
    required this.pfLine,
    required this.pfAccent,
    required this.pfSoft,
    required this.pfShadow,
    required this.pfPrimary,
    required this.pfPrimaryDisabledFill,
    required this.pfPrimaryDisabledText,
    required this.pfOutlineBorder,
    required this.pfTagFill,
    required this.pfTagText,
    required this.pfTagWarmFill,
    required this.pfTagWarmText,
    required this.pfTagLiveFill,
    required this.pfTagLiveText,
    required this.pfTagPositiveFill,
    required this.pfTagPositiveText,
    required this.pfTagMutedFill,
    required this.pfTagMutedText,
    required this.pfArrow,
    required this.pfInfoText,
    required this.pfErrorBg,
    required this.pfErrorText,
    required this.pfHistoryBtnBg,
    required this.pfScannerFrom,
    required this.pfScannerTo,
    required this.pfScannerStrong,
    required this.pfScannerSpan,
    required this.pfFrameCorner,
    required this.pfGlyph,
    required this.pfScanLine,
    required this.pfHaloBorder,
    required this.pfHaloRing35,
    required this.pfHaloRing70,
    required this.pfBatchDot,
    required this.pfStar,
    required this.pfResultDot,
    required this.pfSpinnerTrack,
    required this.pfEmptyIcon,
    required this.profileTitle,
    required this.profileRoleFill,
    required this.profileRoleText,
    required this.profileDetails,
    required this.profileSchool,
    required this.profileInterestFill,
    required this.profileInterestBorder,
    required this.profileInterestText,
    required this.profileAvatarBg,
    required this.profileOverviewFill,
    required this.profileOverviewBorder,
    required this.profileOverviewTitle,
    required this.profileLink,
    required this.profileMetricDivider,
    required this.profileMetricFirst,
    required this.profileMetricValue,
    required this.profileActionIcon,
    required this.profileActionDivider,
    required this.profileActionLabel,
    required this.profileBadgeDot,
    required this.profileSettings,
    required this.profileDialogFill,
    required this.profileDialogBorder,
    required this.profileDialogHeadBorder,
    required this.profileDialogTitle,
    required this.profileDialogClose,
    required this.profileDialogOverlay,
    required this.profileIdentityFill,
    required this.profileDialogName,
    required this.profileTypeText,
    required this.profileTagFill,
    required this.profileTagBorder,
    required this.profileTagText,
    required this.profileSectionTitle,
    required this.profileSectionBorder,
    required this.profileRowLabel,
    required this.profileRowValue,
    required this.extraViewBg,
    required this.extraCard,
    required this.extraInk,
    required this.extraMuted,
    required this.extraLine,
    required this.extraAccent,
    required this.extraSoft,
    required this.extraGold13,
    required this.extraGold14,
    required this.extraGold16,
    required this.extraGold18,
    required this.extraGold5,
    required this.extraLogo,
    required this.extraSectionMark,
    required this.extraDialogOverlay,
    // -- 日程（08 schedule_page.dart / schedule_grid.dart / schedule_agenda.dart / schedule_dialogs.dart / schedule_editor.dart）--
    required this.scheduleAddBorder,
    required this.scheduleAddText,
    required this.scheduleAgendaLabel,
    required this.scheduleColHead,
    required this.scheduleDetailActionBorder,
    required this.scheduleDetailActionFill,
    required this.scheduleDetailCaption,
    required this.scheduleDetailDelete,
    required this.scheduleDetailDeleteBorder,
    required this.scheduleDetailDemo,
    required this.scheduleDetailDialogFill,
    required this.scheduleDetailEyebrow,
    required this.scheduleDetailFooterBorder,
    required this.scheduleDetailIconFill,
    required this.scheduleDetailIconText,
    required this.scheduleDetailLabel,
    required this.scheduleDetailRowBorder,
    required this.scheduleDetailSub,
    required this.scheduleDetailTitle,
    required this.scheduleDetailTopBorder,
    required this.scheduleDetailTopFill,
    required this.scheduleDetailValue,
    required this.scheduleDialogFill,
    required this.scheduleDialogText,
    required this.scheduleEditorBadgeFill,
    required this.scheduleEditorBadgeText,
    required this.scheduleEditorBorder,
    required this.scheduleEditorCancelBorder,
    required this.scheduleEditorCancelText,
    required this.scheduleEditorClear,
    required this.scheduleEditorCloseFill,
    required this.scheduleEditorCloseText,
    required this.scheduleEditorCount,
    required this.scheduleEditorError,
    required this.scheduleEditorFieldBorder,
    required this.scheduleEditorFieldFill,
    required this.scheduleEditorFocusBorder,
    required this.scheduleEditorFocusRing,
    required this.scheduleEditorHeading,
    required this.scheduleEditorInputText,
    required this.scheduleEditorLabel,
    required this.scheduleEditorMarker,
    required this.scheduleEditorMeta,
    required this.scheduleEditorPlaceholder,
    required this.scheduleEditorPreset,
    required this.scheduleEditorRequired,
    required this.scheduleEditorSave,
    required this.scheduleEditorSaveBorder,
    required this.scheduleEditorWeekBorder,
    required this.scheduleEditorWeekCheckedBorder,
    required this.scheduleEditorWeekCheckedFill,
    required this.scheduleEditorWeekCheckedText,
    required this.scheduleEditorWeekText,
    required this.scheduleGenericBorder,
    required this.scheduleGenericText,
    required this.scheduleMenuBorder,
    required this.scheduleMenuCheck,
    required this.scheduleMenuOption,
    required this.scheduleMenuSelectedFill,
    required this.scheduleMenuSelectedText,
    required this.scheduleMenuSmall,
    required this.scheduleOverlay,
    required this.scheduleSegmentActiveFill,
    required this.scheduleSegmentActiveText,
    required this.scheduleSegmentFill,
    required this.scheduleSegmentText,
    required this.scheduleStatBorder,
    required this.scheduleStatFirst,
    required this.scheduleStatLabel,
    required this.scheduleTermSmall,
    required this.scheduleTimeSub,
    required this.scheduleTimeText,
    required this.scheduleTodayBorder,
    required this.scheduleTodayFill,
    required this.scheduleTodayText,
    required this.scheduleTodayText2,
    required this.scheduleTodayUnderline,
    required this.scheduleWeekActiveFill,
    required this.scheduleWeekActiveText,
    required this.scheduleWeekText,
    required this.extraDanger,
  });


  /// 原型字体（08 `PlazaText.fontFamily`；子集已随 `assets/fonts/` 打包）。
  static const String fontFamily = 'Noto Sans SC';

  static const light = ProtoTokens(
    gold: Color(0xFFF39A00),
    ink: Color(0xFF171C22),
    muted: Color(0xFF58616A),
    surface: Color(0xFFFBFBFA),
    pageBackground: Color(0xFFE9E8E5),
    divider: Color(0xFFF1F1F0),
    focus: Color(0xFFCC7A00),
    toastFill: Color(0xFF24282C),
    toastText: Color(0xFFFFFFFF),
    pullText: Color(0xFF77736D),
    pullReady: Color(0xFFAE6B00),
    pullTrack: Color(0xFFE8E4DC),
    pullProgress: Color(0xFFE69A15),
    stateStroke: Color(0xFF333333),
    stateWave: Color(0xFF454545),
    stateStar: Color(0xFFEE9904),
    // -- 登录（08 `login_page.dart` 的 `_Light`）--
    loginScrollBg: Color(0xFFE9E0D9),
    loginGlassFill: Color(0x8AFFFDF8),
    loginOutline: Color(0x6BDDD5CB),
    loginShadow: Color(0x0D33261B),
    loginInk: Color(0xFF302C28),
    loginAccentBar: Color(0xFFED9A21),
    loginMuted: Color(0xFF756E66),
    loginFieldFill: Color(0xFFFFFDFA),
    loginFieldBorder: Color(0xFFE8E0D8),
    // 11 版 `.u-input:focus-within`：边框 `--u-gold`（浅 #d68b2a）+ 2px 13% 外发光。
    loginFieldFocusBorder: Color(0xFFD68B2A),
    loginFieldIcon: Color(0xFF6F6963),
    loginFieldDisabledFill: Color(0xFFF4F1ED),
    loginError: Color(0xFFB9312C),
    loginSubmit: Color(0xFFC77A19),
    loginSubmitDisabledFill: Color(0xFFD5D1CD),
    loginSubmitLoading: Color(0xFFD89B4E),
    loginSubmitDisabledText: Color(0xFFFFFFFF),
    loginConsentBorder: Color(0xFFB6A99B),
    loginConsentGold: Color(0xFF966015),
    loginConsentChecked: Color(0xFFC77A19),
    loginConsentBoxFill: Color(0xFFFFFDFA),
    // -- Gate（08 `gate_page.dart` 的 `_Light`；ink/muted/primary 与登录组共用）--
    gateViewBg: Color(0xFFFBFAF8),
    gateCard: Color(0xFFFFFDFA),
    gateLine: Color(0xFFECE6DE),
    gateAccent: Color(0xFFA96819),
    gateSoft: Color(0xFFFBF0E3),
    // -- 设置（08 `settings_page.dart` 的 `_Light`；ink 与登录组共用）--
    settingsViewBg: Color(0xFFFBFAF8),
    settingsMuted: Color(0xFF817971),
    settingsLine: Color(0xFFEBE6DF),
    settingsIconBg: Color(0xFFFCF2E7),
    settingsAccent: Color(0xFFAA681E),
    settingsSectionMark: Color(0xFFEAAA53),
    settingsChevron: Color(0xFFAAA199),
    settingsDestructiveTitle: Color(0xFFB25448),
    settingsDestructiveIconFill: Color(0xFFFBEFEB),
    settingsDestructiveIconText: Color(0xFFB25448),
    settingsModalFill: Color(0xFFFFFDFA),
    settingsModalInk: Color(0xFF302C28),
    settingsModalMuted: Color(0xFF827A72),
    settingsModalLine: Color(0xFFEEE9E2),
    settingsModalIconBg: Color(0xFFFBF1E5),
    settingsModalAccent: Color(0xFFA9671C),
    settingsLogoutIconFill: Color(0xFFFBEFEA),
    settingsLogoutIconText: Color(0xFFB25448),
    settingsDanger: Color(0xFFB9584E),
    settingsPrimary: Color(0xFFD38A28),
    settingsRadioBorder: Color(0xFFC8BDB1),
    settingsRadioSelected: Color(0xFFD89436),
    settingsOverlayBg: Color(0x6126201A),
    settingsDialogBorder: Color(0x1F9A774E),
    // -- 底部导航（08 `bottom_nav.dart`；激活文字/底）--
    navigation: NavigationTokens.light,
    // -- 广场 --
    plazaSearchFill: Color(0xFFF0F1F1),
    plazaSearchPlaceholder: Color(0xFF747B7D),
    plazaSearchIcon: Color(0xFF525A60),
    plazaSearchClear: Color(0xFF6F777C),
    plazaQueueFill: Color(0xFFFFFFFF),
    plazaQueueBorder: Color(0xFFE4E7E8),
    plazaQueueText: Color(0xFF191E24),
    plazaMenuFill: Color(0xFFFFFFFF),
    plazaMenuBorder: Color(0xFFECEBE7),
    plazaMenuChosenFill: Color(0xFFFFF3E2),
    plazaMenuChosenText: Color(0xFFA55E00),
    plazaMenuShadow: Color(0x251C1E1F),
    plazaBodyText: Color(0xFF191E24),
    plazaMetaText: Color(0xFF252A30),
    plazaHintText: Color(0xFF70777B),
    plazaCapacityText: Color(0xFF4D545B),
    plazaFractionText: Color(0xFF626A70),
    plazaProgressTrack: Color(0xFFE5E5E8),
    plazaProgressFill: Color(0xFFF29C09),
    plazaEmptyTitle: Color(0xFF202120),
    plazaEmptyDesc: Color(0xFF626262),
    plazaStateText: Color(0xFF626D74),
    plazaStateTitle: Color(0xFF333C41),
    plazaActionBorder: Color(0xFFDED8CE),
    plazaActionFill: Color(0xFFFBFAF8),
    plazaActionText: Color(0xFF554C3D),
    plazaMoreBorder: Color(0xFFE6DED4),
    plazaMoreFill: Color(0xFFFBF8F3),
    plazaMoreIcon: Color(0xFFDF8B00),
    plazaMoreText: Color(0xFF222326),
    plazaRibbonFill: Color(0xFFFFF8E8),
    plazaRibbonText: Color(0xFF6C3D08),
    plazaRibbonBorder: Color(0xFFEAD0A1),
    plazaCoverPlaceholder: Color(0xFFE9E8E2),
    plazaSkeletonBlock: Color(0xFFEEECE8),
    plazaSkeletonShine: Color(0xFFF7F5F2),
    plazaSideTrackFill: Color(0xFFFAF7F1),
    plazaSideTrackHoldingFill: Color(0xFFFFF2DF),
    plazaSideTrackHoldingBorder: Color(0xFFF4D08B),
    plazaSideDot: Color(0xFF999EA0),
    plazaPickerBorder: Color(0xFFF4CB86),
    plazaPickerOptionText: Color(0xFF414347),
    plazaPickerPreviewText: Color(0xFF262117),
    plazaPickerCaptionFill: Color(0xFF24272B),
    plazaPickerShadow: Color(0x2B755015),
    plazaPickerShadow2: Color(0x1C765221),
    plazaPickerPreviewShadow: Color(0x4ADAA033),
    plazaPickerGradientTop: Color(0xFFFFFDF9),
    plazaPickerGradientBottom: Color(0xFFFFF4E1),
    plazaPickerPreviewGradient1: Color(0xFFFFF3C8),
    plazaPickerPreviewGradient2: Color(0xFFFFD979),
    plazaPickerPreviewGradient3: Color(0xFFFFEDB8),
    plazaBrandMarkA: Color(0xFFF7A000),
    plazaBrandMarkB: Color(0xFFF4A000),
    // -- 详情 --
    detailView: Color(0xFFFBFAF8),
    detailHeadBorder: Color(0xFFF0EDE8),
    detailHeadText: Color(0xFF353330),
    detailPhotoBg: Color(0xFFF1E8DC),
    detailPlateFill: Color(0xF2FFFAF2),
    detailPlateText: Color(0xFF945700),
    detailTitle: Color(0xFF2D2B28),
    detailChipFill: Color(0xFFF0EFEC),
    detailChipText: Color(0xFF635E58),
    detailChipGoldFill: Color(0xFFFFF0DC),
    detailChipGoldText: Color(0xFF955200),
    detailChipBlueFill: Color(0xFFE9F2F7),
    detailChipBlueText: Color(0xFF165A7C),
    detailChipGreenFill: Color(0xFFE9F4EB),
    detailChipGreenText: Color(0xFF246B3B),
    detailOpenNote: Color(0xFFA45D06),
    detailCapBorder: Color(0xFFF0E4D5),
    detailCapFill: Color(0xFFFBF3EA),
    detailCapIcon: Color(0xFFCC7B16),
    detailCapTop: Color(0xFF655D54),
    detailCapStrong: Color(0xFFB8690B),
    detailBarTrack: Color(0xFFEADFD0),
    detailBarFill: Color(0xFFD9963E),
    detailPanelFill: Color(0xFFFFF8EF),
    detailPanelBorder: Color(0xFFEFDFCA),
    detailEyebrow: Color(0xFFA17848),
    detailSignRowDivider: Color(0xFFEDDFCF),
    detailSignSub: Color(0xFF7F756B),
    detailSmallBtnFill: Color(0xFFCB7A16),
    detailSmallBtnText: Color(0xFFFFFFFF),
    detailSmallBtnBorder: Color(0x00000000),
    detailSmallBtnDisabledFill: Color(0xFFEEECE9),
    detailSmallBtnDisabledText: Color(0xFF99938D),
    detailSmallBtnDisabledBorder: Color(0x00000000),
    detailInlineOk: Color(0xFF477351),
    detailInlineMuted: Color(0xFF8A847C),
    detailQuickDivider: Color(0xFFEFEDE9),
    detailQuickIcon: Color(0xFFA78156),
    detailQuickLabel: Color(0xFF7A746D),
    detailQuickStrong: Color(0xFF312F2C),
    detailWayfinderBorder: Color(0xFFEEE4D8),
    detailWayfinderFill: Color(0xFFFDFBF8),
    detailWayfinderLabel: Color(0xFF92785A),
    detailWayfinderLabelFill: Color(0xFFFBFAF8),
    detailJumpBtn: Color(0xFF574F47),
    detailJumpIconFill: Color(0xFFF8F0E6),
    detailJumpIcon: Color(0xFFAD7836),
    detailReadTitle: Color(0xFF34302C),
    detailReadTitleMark: Color(0xFFD5943A),
    detailReadDivider: Color(0xFFEEEAE5),
    detailSecHead: Color(0xFF85776A),
    detailSecNote: Color(0xFF81786F),
    detailRowKey: Color(0xFF8A8178),
    detailRowVal: Color(0xFF322F2B),
    detailMiniHeading: Color(0xFF82786F),
    detailRuleFill: Color(0xFFF7F1E9),
    detailRuleText: Color(0xFF755634),
    detailRemainingVal: Color(0xFF926012),
    detailParagraph: Color(0xFF514C47),
    detailCourseFill: Color(0xFFFBF6EF),
    detailCourseBorder: Color(0xFFF2E8DC),
    detailCourseIconFill: Color(0xFFF7E7D5),
    detailCourseIcon: Color(0xFFAA6B19),
    detailCourseSmall: Color(0xFF777069),
    detailStickyFill: Color(0xFFFFFDFA),
    detailStickyBorder: Color(0xFFEEEAE4),
    detailStickyNote: Color(0xFF726B63),
    detailPrimary: Color(0xFFD68418),
    detailSecondaryText: Color(0xFF9A590B),
    detailSecondaryBorder: Color(0xFFDDA356),
    detailBtnDisabledFill: Color(0xFFEEECE9),
    detailBtnDisabledText: Color(0xFF99938D),
    detailBtnDisabledBorder: Color(0xFFEEECE9),
    detailRegistered: Color(0xFF397348),
    detailRegisteredSmall: Color(0xFF8A8279),
    detailRegisteredDot: Color(0xFF64A671),
    detailPreNoticeBorder: Color(0xFFECDDCA),
    detailPreNoticeFill: Color(0xFFFFFAF3),
    detailPreNoticeText: Color(0xFF72502A),
    detailPreNoticeIcon: Color(0xFFB37629),
    detailPreNoticeClose: Color(0xFF9B8A78),
    detailModalOverlay: Color(0x6629251F),
    detailSheetFill: Color(0xFFFFFDFA),
    detailSheetHeading: Color(0xFF262422),
    detailSheetText: Color(0xFF625C55),
    detailSheetInputBorder: Color(0xFFE5DDD2),
    detailSheetInputFill: Color(0xFFFCFAF7),
    detailSheetInputText: Color(0xFF292724),
    detailChoiceBorder: Color(0xFFEAD8BF),
    detailChoiceFill: Color(0xFFFFF8EF),
    detailChoiceText: Color(0xFF765025),
    detailChoiceAccent: Color(0xFFC87B18),
    detailRatingBorder: Color(0xFFEBD5B7),
    detailRatingText: Color(0xFF9A5B0D),
    detailRatingFill: Color(0xFFFFFAF3),
    detailRatingActive: Color(0xFFE1952D),
    detailError: Color(0xFFA83F2D),
    // -- 队列 --
    queueView: Color(0xFFFBFAF8),
    queueHeadBorder: Color(0xFFF0ECE7),
    queueHeadTitle: Color(0xFF292724),
    queueSelectMode: Color(0xFF98601F),
    queueGroupMark: Color(0xFFD4861E),
    queueGroupTitle: Color(0xFF302C28),
    queueGroupCount: Color(0xFFC77712),
    queueGroupLine: Color(0xFFF0DFCB),
    queueItemDivider: Color(0xFFF0ECE7),
    queueItemSelectedFill: Color(0xFFFBEAD9),
    queueCoverBg: Color(0xFFF2E8DC),
    queueTitle: Color(0xFF2D2A27),
    queueBadgeWaitingFill: Color(0xFFFCE9D1),
    queueBadgeWaitingText: Color(0xFF995405),
    queueBadgeSuccessFill: Color(0xFFE9F3E9),
    queueBadgeSuccessText: Color(0xFF2B713B),
    queueBadgeErrorFill: Color(0xFFF8E9E7),
    queueBadgeErrorText: Color(0xFFA34739),
    queueBadgeUncertainFill: Color(0xFFFBECD7),
    queueBadgeUncertainText: Color(0xFF985D12),
    queueBadgeMutedFill: Color(0xFFF0EEEB),
    queueBadgeMutedText: Color(0xFF706B64),
    queueRole: Color(0xFF655E56),
    queueLine: Color(0xFF6D655C),
    queueLineIcon: Color(0xFFA88662),
    queueMessage: Color(0xFF71675F),
    queueItemActionBorder: Color(0xFFEBE4DB),
    queueItemActionText: Color(0xFFB6680C),
    queueEmpty: Color(0xFF80766B),
    queueEmptyIconFill: Color(0xFFFBF1E5),
    queueEmptyIconText: Color(0xFFBF7B23),
    queueEmptyStrong: Color(0xFF403A34),
    queueEmptyBtn: Color(0xFFA76516),
    queueFooterFill: Color(0xFFFFFDFA),
    queueFooterBorder: Color(0xFFEEEAE4),
    queueCount: Color(0xFF635B53),
    queueCountB: Color(0xFFC67514),
    queueToolbarBtn: Color(0xFF5D544A),
    queueToolbarBtnDivider: Color(0xFFEEE6DC),
    queueToolbarBtnDisabled: Color(0xFFB5AEA7),
    // -- 个人中心业务页 --
    pfBg: Color(0xFFFBFAF8),
    pfCard: Color(0xFFFFFDFA),
    pfText: Color(0xFF2C2926),
    pfMuted: Color(0xFF80766B),
    pfLine: Color(0xFFEEE8E1),
    pfAccent: Color(0xFFB87014),
    pfSoft: Color(0xFFFBF1E3),
    pfShadow: Color(0x093C2A16),
    pfPrimary: Color(0xFFC77A19),
    pfPrimaryDisabledFill: Color(0xFFE7E3DD),
    pfPrimaryDisabledText: Color(0xFF9A9187),
    pfOutlineBorder: Color(0xFFD7AD78),
    pfTagFill: Color(0xFFF4F1EC),
    pfTagText: Color(0xFF6F675E),
    pfTagWarmFill: Color(0xFFFBEFDF),
    pfTagWarmText: Color(0xFFA46012),
    pfTagLiveFill: Color(0xFFEAF3E9),
    pfTagLiveText: Color(0xFF467147),
    pfTagPositiveFill: Color(0xFFEAF3ED),
    pfTagPositiveText: Color(0xFF477258),
    pfTagMutedFill: Color(0xFFF0EFED),
    pfTagMutedText: Color(0xFF807B75),
    pfArrow: Color(0xFFB9AEA1),
    pfInfoText: Color(0xFF815C30),
    pfErrorBg: Color(0xFFFBEDEB),
    pfErrorText: Color(0xFFA33C35),
    pfHistoryBtnBg: Color(0xFFF8F4EE),
    pfScannerFrom: Color(0xFFF1E9DE),
    pfScannerTo: Color(0xFFF7F2EB),
    pfScannerStrong: Color(0xFF675A4B),
    pfScannerSpan: Color(0xFF988779),
    pfFrameCorner: Color(0xFFC47A23),
    pfGlyph: Color(0xFFBC8C53),
    pfScanLine: Color(0xFFD9902D),
    pfHaloBorder: Color(0x50CAA879),
    pfHaloRing35: Color(0x59EAD9C4),
    pfHaloRing70: Color(0x5EF0E3D6),
    pfBatchDot: Color(0xFFDFA355),
    pfStar: Color(0xFFD39237),
    pfResultDot: Color(0xFF77A277),
    pfSpinnerTrack: Color(0xFFEAD7BD),
    pfEmptyIcon: Color(0xFFC28740),
    profileTitle: Color(0xFF252525),
    profileRoleFill: Color(0xFFFFE8CF),
    profileRoleText: Color(0xFF754314),
    profileDetails: Color(0xFF985600),
    profileSchool: Color(0xFF292A28),
    profileInterestFill: Color(0xFFFFF5EB),
    profileInterestBorder: Color(0xFFE9CCB2),
    profileInterestText: Color(0xFF65482F),
    profileAvatarBg: Color(0xFFEADED0),
    profileOverviewFill: Color(0xFFFBF1EB),
    profileOverviewBorder: Color(0xFFF9EDE5),
    profileOverviewTitle: Color(0xFF2D2D2B),
    profileLink: Color(0xFF995900),
    profileMetricDivider: Color(0xFFDFD1C5),
    profileMetricFirst: Color(0xFFCC7B1A),
    profileMetricValue: Color(0xFF393936),
    profileActionIcon: Color(0xFF8C4E19),
    profileActionDivider: Color(0xFFE8E1DF),
    profileActionLabel: Color(0xFF252624),
    profileBadgeDot: Color(0xFFE5484D),
    profileSettings: Color(0xFF343431),
    profileDialogFill: Color(0xFFFFFDFA),
    profileDialogBorder: Color(0xFFF0E9DF),
    profileDialogHeadBorder: Color(0xFFF0E9DF),
    profileDialogTitle: Color(0xFF282725),
    profileDialogClose: Color(0xFF6F6E69),
    profileDialogOverlay: Color(0x66242320),
    profileIdentityFill: Color(0xFFFCF5EF),
    profileDialogName: Color(0xFF282725),
    profileTypeText: Color(0xFF704110),
    profileTagFill: Color(0x8CFFFAF5),
    profileTagBorder: Color(0xFFE8CDB1),
    profileTagText: Color(0xFF704F30),
    profileSectionTitle: Color(0xFF65594C),
    profileSectionBorder: Color(0xFFF0EDE8),
    profileRowLabel: Color(0xFF8A8178),
    profileRowValue: Color(0xFF322F2B),
    extraViewBg: Color(0xFFFBFAF8),
    extraCard: Color(0xFFFFFDFA),
    extraInk: Color(0xFF302C28),
    extraMuted: Color(0xFF756E66),
    extraLine: Color(0xFFECE6DE),
    extraAccent: Color(0xFFA96819),
    extraSoft: Color(0xFFFBF0E3),
    extraGold13: Color(0x21D68B2A),
    extraGold14: Color(0x24D68B2A),
    extraGold16: Color(0x29D68B2A),
    extraGold18: Color(0x2ED68B2A),
    extraGold5: Color(0x0DD68B2A),
    extraLogo: Color(0xFFD98B22),
    extraSectionMark: Color(0xFFE7A247),
    extraDialogOverlay: Color(0x731E1914),
    scheduleAddBorder: Color(0xFFED9A0B),
    scheduleAddText: Color(0xFFBA6D00),
    scheduleAgendaLabel: Color(0xFF666666),
    scheduleColHead: Color(0xFF242728),
    scheduleDetailActionBorder: Color(0xFF985B00),
    scheduleDetailActionFill: Color(0xFFA45F00),
    scheduleDetailCaption: Color(0xFF81817B),
    scheduleDetailDelete: Color(0xFFA4483E),
    scheduleDetailDeleteBorder: Color(0xFFEADBD7),
    scheduleDetailDemo: Color(0xFF82847F),
    scheduleDetailDialogFill: Color(0xFFFFFFFF),
    scheduleDetailEyebrow: Color(0xFF77766F),
    scheduleDetailFooterBorder: Color(0xFFF0EFEC),
    scheduleDetailIconFill: Color(0xFFF6F5F2),
    scheduleDetailIconText: Color(0xFF77736B),
    scheduleDetailLabel: Color(0xFF747772),
    scheduleDetailRowBorder: Color(0xFFF0EFED),
    scheduleDetailSub: Color(0xFF5D605B),
    scheduleDetailTitle: Color(0xFF252624),
    scheduleDetailTopBorder: Color(0xFFE8E1DF),
    scheduleDetailTopFill: Color(0xFFFFFFFF),
    scheduleDetailValue: Color(0xFF282A27),
    scheduleDialogFill: Color(0xFFFBFBFA),
    scheduleDialogText: Color(0xFF444444),
    scheduleEditorBadgeFill: Color(0xFFFFF2DF),
    scheduleEditorBadgeText: Color(0xFF785000),
    scheduleEditorBorder: Color(0xFFEEECE7),
    scheduleEditorCancelBorder: Color(0xFFE1DFD8),
    scheduleEditorCancelText: Color(0xFF454744),
    scheduleEditorClear: Color(0xFF8D5D14),
    scheduleEditorCloseFill: Color(0xFFF0F1F1),
    scheduleEditorCloseText: Color(0xFF51565A),
    scheduleEditorCount: Color(0xFF626968),
    scheduleEditorError: Color(0xFFA12020),
    scheduleEditorFieldBorder: Color(0xFFE4E5E2),
    scheduleEditorFieldFill: Color(0xFFF7F7F5),
    scheduleEditorFocusBorder: Color(0xFFD49327),
    scheduleEditorFocusRing: Color(0xFFF8E5C1),
    scheduleEditorHeading: Color(0xFF171C22),
    scheduleEditorInputText: Color(0xFF202326),
    scheduleEditorLabel: Color(0xFF26292B),
    scheduleEditorMarker: Color(0xFFE99B10),
    scheduleEditorMeta: Color(0xFF6A6E6D),
    scheduleEditorPlaceholder: Color(0xFF696E6C),
    scheduleEditorPreset: Color(0xFF77500D),
    scheduleEditorRequired: Color(0xFFA76200),
    scheduleEditorSave: Color(0xFFA45F00),
    scheduleEditorSaveBorder: Color(0xFF985B00),
    scheduleEditorWeekBorder: Color(0xFFE7E7E3),
    scheduleEditorWeekCheckedBorder: Color(0xFFE6BB78),
    scheduleEditorWeekCheckedFill: Color(0xFFFFF2DF),
    scheduleEditorWeekCheckedText: Color(0xFF784700),
    scheduleEditorWeekText: Color(0xFF454A49),
    scheduleGenericBorder: Color(0xFFE3DED5),
    scheduleGenericText: Color(0xFF343536),
    scheduleMenuBorder: Color(0xFFE8E6E0),
    scheduleMenuCheck: Color(0xFF945B00),
    scheduleMenuOption: Color(0xFF363B3A),
    scheduleMenuSelectedFill: Color(0xFFFFF2DF),
    scheduleMenuSelectedText: Color(0xFF784700),
    scheduleMenuSmall: Color(0xFF606664),
    scheduleOverlay: Color(0x541C2023),
    scheduleSegmentActiveFill: Color(0xFFFFF0DC),
    scheduleSegmentActiveText: Color(0xFF885300),
    scheduleSegmentFill: Color(0xFFF0F1F1),
    scheduleSegmentText: Color(0xFF40464A),
    scheduleStatBorder: Color(0xFFEBE9E5),
    scheduleStatFirst: Color(0xFFA96200),
    scheduleStatLabel: Color(0xFF4D5457),
    scheduleTermSmall: Color(0xFF555555),
    scheduleTimeSub: Color(0xFF4F5557),
    scheduleTimeText: Color(0xFF212426),
    scheduleTodayBorder: Color(0xFFEFAD43),
    scheduleTodayFill: Color(0xFFFFEED6),
    scheduleTodayText: Color(0xFF915800),
    scheduleTodayText2: Color(0xFF985900),
    scheduleTodayUnderline: Color(0xFFE79A0B),
    scheduleWeekActiveFill: Color(0xFFFFF0DF),
    scheduleWeekActiveText: Color(0xFF845000),
    scheduleWeekText: Color(0xFF26292B),
    extraDanger: Color(0xFFB9584E),
  );


  static const dark = ProtoTokens(
    gold: Color(0xFFE8A441),
    ink: Color(0xFFF1E9DF),
    muted: Color(0xFFBDB3A8),
    surface: Color(0xFF1C1B19),
    pageBackground: Color(0xFF121313),
    divider: Color(0xFF3A3732),
    focus: Color(0xFFE8A441),
    // 08 深色无覆盖，沿用浅色值。
    toastFill: Color(0xFF24282C),
    toastText: Color(0xFFFFFFFF),
    pullText: Color(0xFFDDDCDA),
    pullReady: Color(0xFFF6E1C1),
    pullTrack: Color(0xFFE8E4DC),
    pullProgress: Color(0xFFE69A15),
    // 08 `state_artwork.dart` 用固定色、无深色变体；深色下描边
    // 与深底对比极低（08 原样行为），用户已定先保留原样（2026-11-19）。
    stateStroke: Color(0xFF333333),
    stateWave: Color(0xFF454545),
    stateStar: Color(0xFFEE9904),
    // -- 登录深色（08 `PlazaColorsDark` 的 `u-*`）--
    loginScrollBg: Color(0xFF1B1917),
    loginGlassFill: Color(0xA3302B27),
    loginOutline: Color(0x8068594B),
    // 08 深色登录卡无阴影（filter:none）。
    loginShadow: Color(0x00000000),
    loginInk: Color(0xFFF2ECE5),
    loginAccentBar: Color(0xFFED9A21),
    loginMuted: Color(0xFFC2B7AB),
    loginFieldFill: Color(0xFF25221F),
    loginFieldBorder: Color(0xFF5A4D41),
    // 11 版深色 `--u-gold` #d6943d。
    loginFieldFocusBorder: Color(0xFFD6943D),
    loginFieldIcon: Color(0xFFC2B7AB),
    loginFieldDisabledFill: Color(0xFF282420),
    loginError: Color(0xFFFFAAA0),
    loginSubmit: Color(0xFFB8741D),
    loginSubmitDisabledFill: Color(0xFF5B5146),
    loginSubmitLoading: Color(0xFF93632B),
    loginSubmitDisabledText: Color(0xFFE7DCD0),
    loginConsentBorder: Color(0xFF8D7966),
    loginConsentGold: Color(0xFFE9B06B),
    loginConsentChecked: Color(0xFFB8741D),
    loginConsentBoxFill: Color(0xFF302B27),
    // -- Gate 深色（08 `PlazaColorsDark` 的 `u-*`）--
    gateViewBg: Color(0xFF211F1C),
    gateCard: Color(0xFF302B27),
    gateLine: Color(0xFF49413A),
    gateAccent: Color(0xFFE9B06B),
    gateSoft: Color(0xFF44352A),
    // -- 设置深色（08 `PlazaColorsDark` 的 `s-*`）--
    settingsViewBg: Color(0xFF211F1C),
    settingsMuted: Color(0xFFB5ABA1),
    settingsLine: Color(0xFF3D3832),
    settingsIconBg: Color(0xFF3A3026),
    settingsAccent: Color(0xFFE8AC64),
    settingsSectionMark: Color(0xFFEAAA53),
    settingsChevron: Color(0xFFAAA199),
    settingsDestructiveTitle: Color(0xFFEFA99E),
    settingsDestructiveIconFill: Color(0xFF49312E),
    settingsDestructiveIconText: Color(0xFFE8A69B),
    settingsModalFill: Color(0xFF302B27),
    settingsModalInk: Color(0xFFF4EDE5),
    settingsModalMuted: Color(0xFFBFB4AA),
    settingsModalLine: Color(0xFF49413B),
    settingsModalIconBg: Color(0xFF47382B),
    settingsModalAccent: Color(0xFFEFB56D),
    settingsLogoutIconFill: Color(0xFFFBEFEA),
    settingsLogoutIconText: Color(0xFFB25448),
    settingsDanger: Color(0xFFB9584E),
    settingsPrimary: Color(0xFFD38A28),
    settingsRadioBorder: Color(0xFFC8BDB1),
    settingsRadioSelected: Color(0xFFD89436),
    settingsOverlayBg: Color(0x6126201A),
    settingsDialogBorder: Color(0x1F9A774E),
    // -- 底部导航深色（08 `PlazaColorsDark`）--
    navigation: NavigationTokens.dark,
    // -- 广场 --
    plazaSearchFill: Color(0xFF302E2B),
    plazaSearchPlaceholder: Color(0xFFAEA59B),
    plazaSearchIcon: Color(0xFFD6CFC6),
    plazaSearchClear: Color(0xFFCACDCE),
    plazaQueueFill: Color(0xFF292621),
    plazaQueueBorder: Color(0xFF484038),
    plazaQueueText: Color(0xFFEEE4D8),
    plazaMenuFill: Color(0xFF292621),
    plazaMenuBorder: Color(0xFF484038),
    plazaMenuChosenFill: Color(0xFF493724),
    plazaMenuChosenText: Color(0xFFFFD29B),
    plazaMenuShadow: Color(0x25000000),
    plazaBodyText: Color(0xFFF1E9DF),
    plazaMetaText: Color(0xFFDED7CE),
    plazaHintText: Color(0xFFCACDCE),
    plazaCapacityText: Color(0xFFDED7CE),
    plazaFractionText: Color(0xFFD9DCDD),
    plazaProgressTrack: Color(0xFF49443E),
    plazaProgressFill: Color(0xFF6C5733),
    plazaEmptyTitle: Color(0xFFF1E9DF),
    plazaEmptyDesc: Color(0xFFC5BAB0),
    plazaStateText: Color(0xFFD9DCDE),
    plazaStateTitle: Color(0xFFF1E9DF),
    plazaActionBorder: Color(0xFF514C43),
    plazaActionFill: Color(0xFF221F19),
    plazaActionText: Color(0xFFE0DCD7),
    plazaMoreBorder: Color(0xFF544B40),
    plazaMoreFill: Color(0xFF261F15),
    plazaMoreIcon: Color(0xFFF6E2C1),
    plazaMoreText: Color(0xFFE7E8E9),
    plazaRibbonFill: Color(0xFF282113),
    plazaRibbonText: Color(0xFFF4DDC3),
    plazaRibbonBorder: Color(0xFF605034),
    plazaCoverPlaceholder: Color(0xFF292823),
    plazaSkeletonBlock: Color(0xFF302D29),
    plazaSkeletonShine: Color(0xFF45403A),
    plazaSideTrackFill: Color(0xFF302B25),
    plazaSideTrackHoldingFill: Color(0xFF281F13),
    plazaSideTrackHoldingBorder: Color(0xFF605134),
    plazaSideDot: Color(0xFF4D5051),
    plazaPickerBorder: Color(0xFF605034),
    plazaPickerOptionText: Color(0xFFDADBDD),
    plazaPickerPreviewText: Color(0xFFEDEAE4),
    plazaPickerCaptionFill: Color(0xFF24272B),
    plazaPickerShadow: Color(0x2B000000),
    plazaPickerShadow2: Color(0x1C000000),
    plazaPickerPreviewShadow: Color(0x4A000000),
    plazaPickerGradientTop: Color(0xFF282113),
    plazaPickerGradientBottom: Color(0xFF282013),
    plazaPickerPreviewGradient1: Color(0xFF342E18),
    plazaPickerPreviewGradient2: Color(0xFF453B21),
    plazaPickerPreviewGradient3: Color(0xFF342D18),
    plazaBrandMarkA: Color(0xFFF7A000),
    plazaBrandMarkB: Color(0xFFF4A000),
    // -- 详情 --
    detailView: Color(0xFF221F19),
    detailHeadBorder: Color(0xFF524C42),
    detailHeadText: Color(0xFFE9E8E7),
    detailPhotoBg: Color(0xFF251E16),
    detailPlateFill: Color(0xF0282018),
    detailPlateText: Color(0xFFF6D8AC),
    detailTitle: Color(0xFFE9E8E7),
    detailChipFill: Color(0xFF1F1E1B),
    detailChipText: Color(0xFFDDDBDA),
    detailChipGoldFill: Color(0xFF281F13),
    detailChipGoldText: Color(0xFFF6DEC1),
    detailChipBlueFill: Color(0xFF152025),
    detailChipBlueText: Color(0xFFC7E2EF),
    detailChipGreenFill: Color(0xFF18231A),
    detailChipGreenText: Color(0xFFCDE9D6),
    detailOpenNote: Color(0xFFF6DEC1),
    detailCapBorder: Color(0xFF5B4C38),
    detailCapFill: Color(0xFF281E13),
    detailCapIcon: Color(0xFFF2DEC4),
    detailCapTop: Color(0xFFDEDBD9),
    detailCapStrong: Color(0xFFF5DDC2),
    detailBarTrack: Color(0xFF2F281E),
    detailBarFill: Color(0xFF6C5333),
    detailPanelFill: Color(0xFF251F16),
    detailPanelBorder: Color(0xFF594D3A),
    detailEyebrow: Color(0xFFD8C8B6),
    detailSignRowDivider: Color(0xFF5B4B39),
    detailSignSub: Color(0xFFCFCCC9),
    detailSmallBtnFill: Color(0xFF534027),
    detailSmallBtnText: Color(0xFFFFFFFF),
    detailSmallBtnBorder: Color(0xFF7B6342),
    detailSmallBtnDisabledFill: Color(0xFF211E19),
    detailSmallBtnDisabledText: Color(0xFFCECCCA),
    detailSmallBtnDisabledBorder: Color(0xFF514B43),
    detailInlineOk: Color(0xFFD5E2D8),
    detailInlineMuted: Color(0xFFCECCCA),
    detailQuickDivider: Color(0xFF504C44),
    detailQuickIcon: Color(0xFFD5C8B9),
    detailQuickLabel: Color(0xFFCECCCA),
    detailQuickStrong: Color(0xFFE9E8E7),
    detailWayfinderBorder: Color(0xFF584B3B),
    detailWayfinderFill: Color(0xFF271F14),
    detailWayfinderLabel: Color(0xFFD2C8BC),
    detailWayfinderLabelFill: Color(0xFF221F19),
    detailJumpBtn: Color(0xFFDEDBD9),
    detailJumpIconFill: Color(0xFF271E14),
    detailJumpIcon: Color(0xFFEADDCC),
    detailReadTitle: Color(0xFFEAE8E7),
    detailReadTitleMark: Color(0xFF6C5433),
    detailReadDivider: Color(0xFF524B42),
    detailSecHead: Color(0xFFE9E8E7),
    detailSecNote: Color(0xFFCFCCC9),
    detailRowKey: Color(0xFFDDDBDA),
    detailRowVal: Color(0xFFE9E8E7),
    detailMiniHeading: Color(0xFFE9E8E7),
    detailRuleFill: Color(0xFF241E17),
    detailRuleText: Color(0xFFE0DBD7),
    detailRemainingVal: Color(0xFFE9E8E7),
    detailParagraph: Color(0xFFDDDBD9),
    detailCourseFill: Color(0xFF281F13),
    detailCourseBorder: Color(0xFF5D4C37),
    detailCourseIconFill: Color(0xFF281E13),
    detailCourseIcon: Color(0xFFF1DEC6),
    detailCourseSmall: Color(0xFFDDDBDA),
    detailStickyFill: Color(0xFF281F13),
    detailStickyBorder: Color(0xFF524C42),
    detailStickyNote: Color(0xFFDDDBD9),
    detailPrimary: Color(0xFFAB650F),
    detailSecondaryText: Color(0xFFF4DEC3),
    detailSecondaryBorder: Color(0xFF7B6242),
    detailBtnDisabledFill: Color(0xFF201E1B),
    detailBtnDisabledText: Color(0xFFCECCCA),
    detailBtnDisabledBorder: Color(0xFF4F4B45),
    detailRegistered: Color(0xFFD2E5D7),
    detailRegisteredSmall: Color(0xFFCFCCC9),
    detailRegisteredDot: Color(0xFF435B48),
    detailPreNoticeBorder: Color(0xFF5B4C38),
    detailPreNoticeFill: Color(0xFF281F13),
    detailPreNoticeText: Color(0xFFE8DCCE),
    detailPreNoticeIcon: Color(0xFFEDDDC9),
    detailPreNoticeClose: Color(0xFFD2CCC6),
    detailModalOverlay: Color(0x9E000000),
    detailSheetFill: Color(0xFF281F13),
    detailSheetHeading: Color(0xFFE9E8E7),
    detailSheetText: Color(0xFFDDDBD9),
    detailSheetInputBorder: Color(0xFF544C40),
    detailSheetInputFill: Color(0xFF251F16),
    detailSheetInputText: Color(0xFFE9E8E7),
    detailChoiceBorder: Color(0xFF5D4D37),
    detailChoiceFill: Color(0xFF281F13),
    detailChoiceText: Color(0xFFEADCCC),
    detailChoiceAccent: Color(0xFFC87B18),
    detailRatingBorder: Color(0xFF5F4D35),
    detailRatingText: Color(0xFFF3DEC3),
    detailRatingFill: Color(0xFF281F13),
    detailRatingActive: Color(0xFF6C5333),
    detailError: Color(0xFFECD0CB),
    // -- 队列 --
    queueView: Color(0xFF221F19),
    queueHeadBorder: Color(0xFF524B41),
    queueHeadTitle: Color(0xFFE9E8E7),
    queueSelectMode: Color(0xFFEEDDC8),
    queueGroupMark: Color(0xFF6C5333),
    queueGroupTitle: Color(0xFFEAE8E6),
    queueGroupCount: Color(0xFFF3DEC3),
    queueGroupLine: Color(0xFF33271A),
    queueItemDivider: Color(0xFF524B41),
    queueItemSelectedFill: Color(0xFF281D13),
    queueCoverBg: Color(0xFF251E16),
    queueTitle: Color(0xFFE9E8E7),
    queueBadgeWaitingFill: Color(0xFF281F13),
    queueBadgeWaitingText: Color(0xFFF6DDC1),
    queueBadgeSuccessFill: Color(0xFF182218),
    queueBadgeSuccessText: Color(0xFFCEE8D4),
    queueBadgeErrorFill: Color(0xFF271614),
    queueBadgeErrorText: Color(0xFFE9D1CE),
    queueBadgeUncertainFill: Color(0xFF281F13),
    queueBadgeUncertainText: Color(0xFFF2DEC5),
    queueBadgeMutedFill: Color(0xFF201E1B),
    queueBadgeMutedText: Color(0xFFDDDCDA),
    queueRole: Color(0xFFDEDBD9),
    queueLine: Color(0xFFDEDBD9),
    queueLineIcon: Color(0xFFD4C7BA),
    queueMessage: Color(0xFFDEDBD9),
    queueItemActionBorder: Color(0xFF554B3F),
    queueItemActionText: Color(0xFFF4DDC2),
    queueEmpty: Color(0xFFD0CCC8),
    queueEmptyIconFill: Color(0xFF281E13),
    queueEmptyIconText: Color(0xFFEFDEC8),
    queueEmptyStrong: Color(0xFFDEDBD8),
    queueEmptyBtn: Color(0xFFF1DDC5),
    queueFooterFill: Color(0xFF281F13),
    queueFooterBorder: Color(0xFF524C42),
    queueCount: Color(0xFFDEDBD9),
    queueCountB: Color(0xFFF3DDC4),
    queueToolbarBtn: Color(0xFFDFDBD8),
    queueToolbarBtnDivider: Color(0xFF2E271F),
    queueToolbarBtnDisabled: Color(0xFFC6C2BE),
    // -- 个人中心业务页 --
    pfBg: Color(0xFF1C1B19),
    pfCard: Color(0xFF302B27),
    pfText: Color(0xFFF2ECE5),
    pfMuted: Color(0xFFBDB3A8),
    pfLine: Color(0xFF49413A),
    pfAccent: Color(0xFFE6AD64),
    pfSoft: Color(0xFF44352A),
    pfShadow: Color(0x20000000),
    pfPrimary: Color(0xFFC77A19),
    pfPrimaryDisabledFill: Color(0xFF524A43),
    pfPrimaryDisabledText: Color(0xFFB8ADA3),
    pfOutlineBorder: Color(0xFF625243),
    pfTagFill: Color(0xFF403B36),
    pfTagText: Color(0xFFCFC4B7),
    pfTagWarmFill: Color(0xFF55402B),
    pfTagWarmText: Color(0xFFFAC586),
    pfTagLiveFill: Color(0xFF304537),
    pfTagLiveText: Color(0xFFACD3B3),
    pfTagPositiveFill: Color(0xFF304537),
    pfTagPositiveText: Color(0xFFACD3B3),
    pfTagMutedFill: Color(0xFF403B36),
    pfTagMutedText: Color(0xFFCFC4B7),
    pfArrow: Color(0xFFB9AEA1),
    pfInfoText: Color(0xFFEAC9A0),
    pfErrorBg: Color(0xFF53322E),
    pfErrorText: Color(0xFFFFB1A4),
    pfHistoryBtnBg: Color(0xFF3D3630),
    pfScannerFrom: Color(0xFF3B3027),
    pfScannerTo: Color(0xFF2A2521),
    pfScannerStrong: Color(0xFFECDECE),
    pfScannerSpan: Color(0xFFBDB0A1),
    pfFrameCorner: Color(0xFFC47A23),
    pfGlyph: Color(0xFFBC8C53),
    pfScanLine: Color(0xFFD9902D),
    pfHaloBorder: Color(0x449A7340),
    pfHaloRing35: Color(0x226A4A26),
    pfHaloRing70: Color(0x11725332),
    pfBatchDot: Color(0xFFDFA355),
    pfStar: Color(0xFFD39237),
    pfResultDot: Color(0xFF77A277),
    pfSpinnerTrack: Color(0xFFEAD7BD),
    pfEmptyIcon: Color(0xFFC28740),
    profileTitle: Color(0xFFE8E8E8),
    profileRoleFill: Color(0xFF281E13),
    profileRoleText: Color(0xFFF0DBC7),
    profileDetails: Color(0xFFF6DFC1),
    profileSchool: Color(0xFFE8E8E8),
    profileInterestFill: Color(0xFF281D13),
    profileInterestBorder: Color(0xFF5E4935),
    profileInterestText: Color(0xFFE6DBD1),
    profileAvatarBg: Color(0xFF2F271E),
    profileOverviewFill: Color(0xFF281B13),
    profileOverviewBorder: Color(0xFF604634),
    profileOverviewTitle: Color(0xFFE8E8E8),
    profileLink: Color(0xFFF6E0C1),
    profileMetricDivider: Color(0xFF55493F),
    profileMetricFirst: Color(0xFFEACAA4),
    profileMetricValue: Color(0xFFE9E9E8),
    profileActionIcon: Color(0xFFEFDAC7),
    profileActionDivider: Color(0xFF504744),
    profileActionLabel: Color(0xFFE8E9E8),
    profileBadgeDot: Color(0xFFE5484D),
    profileSettings: Color(0xFFE9E9E8),
    profileDialogFill: Color(0xFF26231F),
    profileDialogBorder: Color(0xFF574C3D),
    profileDialogHeadBorder: Color(0xFF554C3F),
    profileDialogTitle: Color(0xFFE9E8E7),
    profileDialogClose: Color(0xFFDCDCDB),
    profileDialogOverlay: Color(0x9E000000),
    profileIdentityFill: Color(0xFF312A23),
    profileDialogName: Color(0xFFE9E8E7),
    profileTypeText: Color(0xFFF1DCC6),
    profileTagFill: Color(0xFF3B3026),
    profileTagBorder: Color(0xFF685443),
    profileTagText: Color(0xFFEAD4BB),
    profileSectionTitle: Color(0xFFE9E8E7),
    profileSectionBorder: Color(0xFFF0EDE8),
    profileRowLabel: Color(0xFFDDDBDA),
    profileRowValue: Color(0xFFE9E8E7),
    extraViewBg: Color(0xFF211F1C),
    extraCard: Color(0xFF302B27),
    extraInk: Color(0xFFF2ECE5),
    extraMuted: Color(0xFFC2B7AB),
    extraLine: Color(0xFF49413A),
    extraAccent: Color(0xFFE9B06B),
    extraSoft: Color(0xFF44352A),
    extraGold13: Color(0x21D6943D),
    extraGold14: Color(0x24D6943D),
    extraGold16: Color(0x29D6943D),
    extraGold18: Color(0x2ED6943D),
    extraGold5: Color(0x0DD6943D),
    extraLogo: Color(0xFFD98B22),
    extraSectionMark: Color(0xFFE7A247),
    extraDialogOverlay: Color(0x9E000000),
    scheduleAddBorder: Color(0xFF7B6642),
    scheduleAddText: Color(0xFFF6E0C1),
    scheduleAgendaLabel: Color(0xFFDBDBDB),
    scheduleColHead: Color(0xFFE7E9E9),
    scheduleDetailActionBorder: Color(0xFF7B6442),
    scheduleDetailActionFill: Color(0xFF534127),
    scheduleDetailCaption: Color(0xFFCDCDCB),
    scheduleDetailDelete: Color(0xFFE8D1CE),
    scheduleDetailDeleteBorder: Color(0xFF55433E),
    scheduleDetailDemo: Color(0xFFDBDBDB),
    scheduleDetailDialogFill: Color(0xFF1D1D1D),
    scheduleDetailEyebrow: Color(0xFFCDCDCB),
    scheduleDetailFooterBorder: Color(0xFF4E4C46),
    scheduleDetailIconFill: Color(0xFF201F1A),
    scheduleDetailIconText: Color(0xFFDDDCDA),
    scheduleDetailLabel: Color(0xFFCCCDCB),
    scheduleDetailRowBorder: Color(0xFF4D4B47),
    scheduleDetailSub: Color(0xFFDBDCDB),
    scheduleDetailTitle: Color(0xFFE9E9E8),
    scheduleDetailTopBorder: Color(0xFF524C42),
    scheduleDetailTopFill: Color(0xFF1D1D1D),
    scheduleDetailValue: Color(0xFFE8E9E7),
    scheduleDialogFill: Color(0xFF1F1F1B),
    scheduleDialogText: Color(0xFFDBDBDB),
    scheduleEditorBadgeFill: Color(0xFF281F13),
    scheduleEditorBadgeText: Color(0xFFF6E4C1),
    scheduleEditorBorder: Color(0xFF504D44),
    scheduleEditorCancelBorder: Color(0xFF4F4D45),
    scheduleEditorCancelText: Color(0xFFDBDCDB),
    scheduleEditorClear: Color(0xFFF1E0C6),
    scheduleEditorCloseFill: Color(0xFF1D1E1E),
    scheduleEditorCloseText: Color(0xFFDADBDD),
    scheduleEditorCount: Color(0xFFDADCDC),
    scheduleEditorError: Color(0xFFEEC8C8),
    scheduleEditorFieldBorder: Color(0xFF4B4C48),
    scheduleEditorFieldFill: Color(0xFF1F1F1B),
    scheduleEditorFocusBorder: Color(0xFF7B6542),
    scheduleEditorFocusRing: Color(0xFF605134),
    scheduleEditorHeading: Color(0xFFE5E8EB),
    scheduleEditorInputText: Color(0xFFE6E8EA),
    scheduleEditorLabel: Color(0xFFE7E8E9),
    scheduleEditorMarker: Color(0xFF6C5733),
    scheduleEditorMeta: Color(0xFFDBDCDC),
    scheduleEditorPlaceholder: Color(0xFFDBDCDB),
    scheduleEditorPreset: Color(0xFFF2E1C4),
    scheduleEditorRequired: Color(0xFFF6E0C1),
    scheduleEditorSave: Color(0xFFAB650F),
    scheduleEditorSaveBorder: Color(0xFF7B6442),
    scheduleEditorWeekBorder: Color(0xFF4D4D47),
    scheduleEditorWeekCheckedBorder: Color(0xFF604F34),
    scheduleEditorWeekCheckedFill: Color(0xFF281F13),
    scheduleEditorWeekCheckedText: Color(0xFFF6E0C1),
    scheduleEditorWeekText: Color(0xFFDADCDC),
    scheduleGenericBorder: Color(0xFF514C43),
    scheduleGenericText: Color(0xFFE8E8E8),
    scheduleMenuBorder: Color(0xFF4F4D44),
    scheduleMenuCheck: Color(0xFFF6E1C1),
    scheduleMenuOption: Color(0xFFDADDDC),
    scheduleMenuSelectedFill: Color(0xFF281F13),
    scheduleMenuSelectedText: Color(0xFFF6E0C1),
    scheduleMenuSmall: Color(0xFFDADCDC),
    scheduleOverlay: Color(0x9E000000),
    scheduleSegmentActiveFill: Color(0xFF281F13),
    scheduleSegmentActiveText: Color(0xFFF6E1C1),
    scheduleSegmentFill: Color(0xFF2B2C2B),
    scheduleSegmentText: Color(0xFFD9DCDD),
    scheduleStatBorder: Color(0xFF4F4C45),
    scheduleStatFirst: Color(0xFFF6E0C1),
    scheduleStatLabel: Color(0xFFDADCDD),
    scheduleTermSmall: Color(0xFFDBDBDB),
    scheduleTimeSub: Color(0xFFDADCDD),
    scheduleTimeText: Color(0xFFE7E8E9),
    scheduleTodayBorder: Color(0xFF7B6542),
    scheduleTodayFill: Color(0xFF443423),
    scheduleTodayText: Color(0xFFF6E0C1),
    scheduleTodayText2: Color(0xFFFFD394),
    scheduleTodayUnderline: Color(0xFF6C5833),
    scheduleWeekActiveFill: Color(0xFF281E13),
    scheduleWeekActiveText: Color(0xFFF6E1C1),
    scheduleWeekText: Color(0xFFE7E8E9),
    extraDanger: Color(0xFFB9584E),
  );


  final Color gold;
  final Color ink;
  final Color muted;
  final Color surface;
  final Color pageBackground;
  final Color divider;
  final Color focus;
  final Color toastFill;
  final Color toastText;
  final Color pullText;
  final Color pullReady;
  final Color pullTrack;
  final Color pullProgress;
  final Color stateStroke;
  final Color stateWave;
  final Color stateStar;

  // -- 登录 --
  final Color loginScrollBg;
  final Color loginGlassFill;
  final Color loginOutline;
  final Color loginShadow;
  final Color loginInk;
  final Color loginAccentBar;
  final Color loginMuted;
  final Color loginFieldFill;
  final Color loginFieldBorder;
  final Color loginFieldFocusBorder;
  final Color loginFieldIcon;
  final Color loginFieldDisabledFill;
  final Color loginError;
  final Color loginSubmit;
  final Color loginSubmitDisabledFill;
  final Color loginSubmitLoading;
  final Color loginSubmitDisabledText;
  final Color loginConsentBorder;
  final Color loginConsentGold;
  final Color loginConsentChecked;
  final Color loginConsentBoxFill;

  // -- Gate --
  final Color gateViewBg;
  final Color gateCard;
  final Color gateLine;
  final Color gateAccent;
  final Color gateSoft;

  // -- 设置 --
  final Color settingsViewBg;
  final Color settingsMuted;
  final Color settingsLine;
  final Color settingsIconBg;
  final Color settingsAccent;
  final Color settingsSectionMark;
  final Color settingsChevron;
  final Color settingsDestructiveTitle;
  final Color settingsDestructiveIconFill;
  final Color settingsDestructiveIconText;
  final Color settingsModalFill;
  final Color settingsModalInk;
  final Color settingsModalMuted;
  final Color settingsModalLine;
  final Color settingsModalIconBg;
  final Color settingsModalAccent;
  final Color settingsLogoutIconFill;
  final Color settingsLogoutIconText;
  final Color settingsDanger;
  final Color settingsPrimary;
  final Color settingsRadioBorder;
  final Color settingsRadioSelected;
  final Color settingsOverlayBg;
  final Color settingsDialogBorder;

  // -- 底部导航 --
  final NavigationTokens navigation;

  // -- 广场 --
  final Color plazaSearchFill;
  final Color plazaSearchPlaceholder;
  final Color plazaSearchIcon;
  final Color plazaSearchClear;
  final Color plazaQueueFill;
  final Color plazaQueueBorder;
  final Color plazaQueueText;
  final Color plazaMenuFill;
  final Color plazaMenuBorder;
  final Color plazaMenuChosenFill;
  final Color plazaMenuChosenText;
  final Color plazaMenuShadow;
  final Color plazaBodyText;
  final Color plazaMetaText;
  final Color plazaHintText;
  final Color plazaCapacityText;
  final Color plazaFractionText;
  final Color plazaProgressTrack;
  final Color plazaProgressFill;
  final Color plazaEmptyTitle;
  final Color plazaEmptyDesc;
  final Color plazaStateText;
  final Color plazaStateTitle;
  final Color plazaActionBorder;
  final Color plazaActionFill;
  final Color plazaActionText;
  final Color plazaMoreBorder;
  final Color plazaMoreFill;
  final Color plazaMoreIcon;
  final Color plazaMoreText;
  final Color plazaRibbonFill;
  final Color plazaRibbonText;
  final Color plazaRibbonBorder;
  final Color plazaCoverPlaceholder;
  final Color plazaSkeletonBlock;
  final Color plazaSkeletonShine;
  final Color plazaSideTrackFill;
  final Color plazaSideTrackHoldingFill;
  final Color plazaSideTrackHoldingBorder;
  final Color plazaSideDot;
  final Color plazaPickerBorder;
  final Color plazaPickerOptionText;
  final Color plazaPickerPreviewText;
  final Color plazaPickerCaptionFill;
  final Color plazaPickerShadow;
  final Color plazaPickerShadow2;
  final Color plazaPickerPreviewShadow;
  final Color plazaPickerGradientTop;
  final Color plazaPickerGradientBottom;
  final Color plazaPickerPreviewGradient1;
  final Color plazaPickerPreviewGradient2;
  final Color plazaPickerPreviewGradient3;
  final Color plazaBrandMarkA;
  final Color plazaBrandMarkB;

  // -- 详情 --
  final Color detailView;
  final Color detailHeadBorder;
  final Color detailHeadText;
  final Color detailPhotoBg;
  final Color detailPlateFill;
  final Color detailPlateText;
  final Color detailTitle;
  final Color detailChipFill;
  final Color detailChipText;
  final Color detailChipGoldFill;
  final Color detailChipGoldText;
  final Color detailChipBlueFill;
  final Color detailChipBlueText;
  final Color detailChipGreenFill;
  final Color detailChipGreenText;
  final Color detailOpenNote;
  final Color detailCapBorder;
  final Color detailCapFill;
  final Color detailCapIcon;
  final Color detailCapTop;
  final Color detailCapStrong;
  final Color detailBarTrack;
  final Color detailBarFill;
  final Color detailPanelFill;
  final Color detailPanelBorder;
  final Color detailEyebrow;
  final Color detailSignRowDivider;
  final Color detailSignSub;
  final Color detailSmallBtnFill;
  final Color detailSmallBtnText;
  final Color detailSmallBtnBorder;
  final Color detailSmallBtnDisabledFill;
  final Color detailSmallBtnDisabledText;
  final Color detailSmallBtnDisabledBorder;
  final Color detailInlineOk;
  final Color detailInlineMuted;
  final Color detailQuickDivider;
  final Color detailQuickIcon;
  final Color detailQuickLabel;
  final Color detailQuickStrong;
  final Color detailWayfinderBorder;
  final Color detailWayfinderFill;
  final Color detailWayfinderLabel;
  final Color detailWayfinderLabelFill;
  final Color detailJumpBtn;
  final Color detailJumpIconFill;
  final Color detailJumpIcon;
  final Color detailReadTitle;
  final Color detailReadTitleMark;
  final Color detailReadDivider;
  final Color detailSecHead;
  final Color detailSecNote;
  final Color detailRowKey;
  final Color detailRowVal;
  final Color detailMiniHeading;
  final Color detailRuleFill;
  final Color detailRuleText;
  final Color detailRemainingVal;
  final Color detailParagraph;
  final Color detailCourseFill;
  final Color detailCourseBorder;
  final Color detailCourseIconFill;
  final Color detailCourseIcon;
  final Color detailCourseSmall;
  final Color detailStickyFill;
  final Color detailStickyBorder;
  final Color detailStickyNote;
  final Color detailPrimary;
  final Color detailSecondaryText;
  final Color detailSecondaryBorder;
  final Color detailBtnDisabledFill;
  final Color detailBtnDisabledText;
  final Color detailBtnDisabledBorder;
  final Color detailRegistered;
  final Color detailRegisteredSmall;
  final Color detailRegisteredDot;
  final Color detailPreNoticeBorder;
  final Color detailPreNoticeFill;
  final Color detailPreNoticeText;
  final Color detailPreNoticeIcon;
  final Color detailPreNoticeClose;
  final Color detailModalOverlay;
  final Color detailSheetFill;
  final Color detailSheetHeading;
  final Color detailSheetText;
  final Color detailSheetInputBorder;
  final Color detailSheetInputFill;
  final Color detailSheetInputText;
  final Color detailChoiceBorder;
  final Color detailChoiceFill;
  final Color detailChoiceText;
  final Color detailChoiceAccent;
  final Color detailRatingBorder;
  final Color detailRatingText;
  final Color detailRatingFill;
  final Color detailRatingActive;
  final Color detailError;
  final Color queueView;
  final Color queueHeadBorder;
  final Color queueHeadTitle;
  final Color queueSelectMode;
  final Color queueGroupMark;
  final Color queueGroupTitle;
  final Color queueGroupCount;
  final Color queueGroupLine;
  final Color queueItemDivider;
  final Color queueItemSelectedFill;
  final Color queueCoverBg;
  final Color queueTitle;
  final Color queueBadgeWaitingFill;
  final Color queueBadgeWaitingText;
  final Color queueBadgeSuccessFill;
  final Color queueBadgeSuccessText;
  final Color queueBadgeErrorFill;
  final Color queueBadgeErrorText;
  final Color queueBadgeUncertainFill;
  final Color queueBadgeUncertainText;
  final Color queueBadgeMutedFill;
  final Color queueBadgeMutedText;
  final Color queueRole;
  final Color queueLine;
  final Color queueLineIcon;
  final Color queueMessage;
  final Color queueItemActionBorder;
  final Color queueItemActionText;
  final Color queueEmpty;
  final Color queueEmptyIconFill;
  final Color queueEmptyIconText;
  final Color queueEmptyStrong;
  final Color queueEmptyBtn;
  final Color queueFooterFill;
  final Color queueFooterBorder;
  final Color queueCount;
  final Color queueCountB;
  final Color queueToolbarBtn;
  final Color queueToolbarBtnDivider;
  final Color queueToolbarBtnDisabled;
  final Color pfBg;
  final Color pfCard;
  final Color pfText;
  final Color pfMuted;
  final Color pfLine;
  final Color pfAccent;
  final Color pfSoft;
  final Color pfShadow;
  final Color pfPrimary;
  final Color pfPrimaryDisabledFill;
  final Color pfPrimaryDisabledText;
  final Color pfOutlineBorder;
  final Color pfTagFill;
  final Color pfTagText;
  final Color pfTagWarmFill;
  final Color pfTagWarmText;
  final Color pfTagLiveFill;
  final Color pfTagLiveText;
  final Color pfTagPositiveFill;
  final Color pfTagPositiveText;
  final Color pfTagMutedFill;
  final Color pfTagMutedText;
  final Color pfArrow;
  final Color pfInfoText;
  final Color pfErrorBg;
  final Color pfErrorText;
  final Color pfHistoryBtnBg;
  final Color pfScannerFrom;
  final Color pfScannerTo;
  final Color pfScannerStrong;
  final Color pfScannerSpan;
  final Color pfFrameCorner;
  final Color pfGlyph;
  final Color pfScanLine;
  final Color pfHaloBorder;
  final Color pfHaloRing35;
  final Color pfHaloRing70;
  final Color pfBatchDot;
  final Color pfStar;
  final Color pfResultDot;
  final Color pfSpinnerTrack;
  final Color pfEmptyIcon;
  final Color profileTitle;
  final Color profileRoleFill;
  final Color profileRoleText;
  final Color profileDetails;
  final Color profileSchool;
  final Color profileInterestFill;
  final Color profileInterestBorder;
  final Color profileInterestText;
  final Color profileAvatarBg;
  final Color profileOverviewFill;
  final Color profileOverviewBorder;
  final Color profileOverviewTitle;
  final Color profileLink;
  final Color profileMetricDivider;
  final Color profileMetricFirst;
  final Color profileMetricValue;
  final Color profileActionIcon;
  final Color profileActionDivider;
  final Color profileActionLabel;
  final Color profileBadgeDot;
  final Color profileSettings;
  final Color profileDialogFill;
  final Color profileDialogBorder;
  final Color profileDialogHeadBorder;
  final Color profileDialogTitle;
  final Color profileDialogClose;
  final Color profileDialogOverlay;
  final Color profileIdentityFill;
  final Color profileDialogName;
  final Color profileTypeText;
  final Color profileTagFill;
  final Color profileTagBorder;
  final Color profileTagText;
  final Color profileSectionTitle;
  final Color profileSectionBorder;
  final Color profileRowLabel;
  final Color profileRowValue;
  final Color extraViewBg;
  final Color extraCard;
  final Color extraInk;
  final Color extraMuted;
  final Color extraLine;
  final Color extraAccent;
  final Color extraSoft;
  final Color extraGold13;
  final Color extraGold14;
  final Color extraGold16;
  final Color extraGold18;
  final Color extraGold5;
  final Color extraLogo;
  final Color extraSectionMark;
  final Color extraDialogOverlay;
  final Color scheduleAddBorder;
  final Color scheduleAddText;
  final Color scheduleAgendaLabel;
  final Color scheduleColHead;
  final Color scheduleDetailActionBorder;
  final Color scheduleDetailActionFill;
  final Color scheduleDetailCaption;
  final Color scheduleDetailDelete;
  final Color scheduleDetailDeleteBorder;
  final Color scheduleDetailDemo;
  final Color scheduleDetailDialogFill;
  final Color scheduleDetailEyebrow;
  final Color scheduleDetailFooterBorder;
  final Color scheduleDetailIconFill;
  final Color scheduleDetailIconText;
  final Color scheduleDetailLabel;
  final Color scheduleDetailRowBorder;
  final Color scheduleDetailSub;
  final Color scheduleDetailTitle;
  final Color scheduleDetailTopBorder;
  final Color scheduleDetailTopFill;
  final Color scheduleDetailValue;
  final Color scheduleDialogFill;
  final Color scheduleDialogText;
  final Color scheduleEditorBadgeFill;
  final Color scheduleEditorBadgeText;
  final Color scheduleEditorBorder;
  final Color scheduleEditorCancelBorder;
  final Color scheduleEditorCancelText;
  final Color scheduleEditorClear;
  final Color scheduleEditorCloseFill;
  final Color scheduleEditorCloseText;
  final Color scheduleEditorCount;
  final Color scheduleEditorError;
  final Color scheduleEditorFieldBorder;
  final Color scheduleEditorFieldFill;
  final Color scheduleEditorFocusBorder;
  final Color scheduleEditorFocusRing;
  final Color scheduleEditorHeading;
  final Color scheduleEditorInputText;
  final Color scheduleEditorLabel;
  final Color scheduleEditorMarker;
  final Color scheduleEditorMeta;
  final Color scheduleEditorPlaceholder;
  final Color scheduleEditorPreset;
  final Color scheduleEditorRequired;
  final Color scheduleEditorSave;
  final Color scheduleEditorSaveBorder;
  final Color scheduleEditorWeekBorder;
  final Color scheduleEditorWeekCheckedBorder;
  final Color scheduleEditorWeekCheckedFill;
  final Color scheduleEditorWeekCheckedText;
  final Color scheduleEditorWeekText;
  final Color scheduleGenericBorder;
  final Color scheduleGenericText;
  final Color scheduleMenuBorder;
  final Color scheduleMenuCheck;
  final Color scheduleMenuOption;
  final Color scheduleMenuSelectedFill;
  final Color scheduleMenuSelectedText;
  final Color scheduleMenuSmall;
  final Color scheduleOverlay;
  final Color scheduleSegmentActiveFill;
  final Color scheduleSegmentActiveText;
  final Color scheduleSegmentFill;
  final Color scheduleSegmentText;
  final Color scheduleStatBorder;
  final Color scheduleStatFirst;
  final Color scheduleStatLabel;
  final Color scheduleTermSmall;
  final Color scheduleTimeSub;
  final Color scheduleTimeText;
  final Color scheduleTodayBorder;
  final Color scheduleTodayFill;
  final Color scheduleTodayText;
  final Color scheduleTodayText2;
  final Color scheduleTodayUnderline;
  final Color scheduleWeekActiveFill;
  final Color scheduleWeekActiveText;
  final Color scheduleWeekText;
  final Color extraDanger;

  @override
  ProtoTokens copyWith() => this;

  @override
  ProtoTokens lerp(covariant ProtoTokens? other, double t) {
    if (other == null) return this;
    return ProtoTokens(
      gold: Color.lerp(gold, other.gold, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      toastFill: Color.lerp(toastFill, other.toastFill, t)!,
      toastText: Color.lerp(toastText, other.toastText, t)!,
      pullText: Color.lerp(pullText, other.pullText, t)!,
      pullReady: Color.lerp(pullReady, other.pullReady, t)!,
      pullTrack: Color.lerp(pullTrack, other.pullTrack, t)!,
      pullProgress: Color.lerp(pullProgress, other.pullProgress, t)!,
      stateStroke: Color.lerp(stateStroke, other.stateStroke, t)!,
      stateWave: Color.lerp(stateWave, other.stateWave, t)!,
      stateStar: Color.lerp(stateStar, other.stateStar, t)!,
      loginScrollBg: Color.lerp(loginScrollBg, other.loginScrollBg, t)!,
      loginGlassFill: Color.lerp(loginGlassFill, other.loginGlassFill, t)!,
      loginOutline: Color.lerp(loginOutline, other.loginOutline, t)!,
      loginShadow: Color.lerp(loginShadow, other.loginShadow, t)!,
      loginInk: Color.lerp(loginInk, other.loginInk, t)!,
      loginAccentBar: Color.lerp(loginAccentBar, other.loginAccentBar, t)!,
      loginMuted: Color.lerp(loginMuted, other.loginMuted, t)!,
      loginFieldFill: Color.lerp(loginFieldFill, other.loginFieldFill, t)!,
      loginFieldBorder: Color.lerp(loginFieldBorder, other.loginFieldBorder, t)!,
      loginFieldFocusBorder:
          Color.lerp(loginFieldFocusBorder, other.loginFieldFocusBorder, t)!,
      loginFieldIcon: Color.lerp(loginFieldIcon, other.loginFieldIcon, t)!,
      loginFieldDisabledFill:
          Color.lerp(loginFieldDisabledFill, other.loginFieldDisabledFill, t)!,
      loginError: Color.lerp(loginError, other.loginError, t)!,
      loginSubmit: Color.lerp(loginSubmit, other.loginSubmit, t)!,
      loginSubmitDisabledFill:
          Color.lerp(loginSubmitDisabledFill, other.loginSubmitDisabledFill, t)!,
      loginSubmitLoading:
          Color.lerp(loginSubmitLoading, other.loginSubmitLoading, t)!,
      loginSubmitDisabledText:
          Color.lerp(loginSubmitDisabledText, other.loginSubmitDisabledText, t)!,
      loginConsentBorder:
          Color.lerp(loginConsentBorder, other.loginConsentBorder, t)!,
      loginConsentGold: Color.lerp(loginConsentGold, other.loginConsentGold, t)!,
      loginConsentChecked:
          Color.lerp(loginConsentChecked, other.loginConsentChecked, t)!,
      loginConsentBoxFill:
          Color.lerp(loginConsentBoxFill, other.loginConsentBoxFill, t)!,
      gateViewBg: Color.lerp(gateViewBg, other.gateViewBg, t)!,
      gateCard: Color.lerp(gateCard, other.gateCard, t)!,
      gateLine: Color.lerp(gateLine, other.gateLine, t)!,
      gateAccent: Color.lerp(gateAccent, other.gateAccent, t)!,
      gateSoft: Color.lerp(gateSoft, other.gateSoft, t)!,
      settingsViewBg: Color.lerp(settingsViewBg, other.settingsViewBg, t)!,
      settingsMuted: Color.lerp(settingsMuted, other.settingsMuted, t)!,
      settingsLine: Color.lerp(settingsLine, other.settingsLine, t)!,
      settingsIconBg: Color.lerp(settingsIconBg, other.settingsIconBg, t)!,
      settingsAccent: Color.lerp(settingsAccent, other.settingsAccent, t)!,
      settingsSectionMark:
          Color.lerp(settingsSectionMark, other.settingsSectionMark, t)!,
      settingsChevron: Color.lerp(settingsChevron, other.settingsChevron, t)!,
      settingsDestructiveTitle: Color.lerp(
        settingsDestructiveTitle,
        other.settingsDestructiveTitle,
        t,
      )!,
      settingsDestructiveIconFill: Color.lerp(
        settingsDestructiveIconFill,
        other.settingsDestructiveIconFill,
        t,
      )!,
      settingsDestructiveIconText: Color.lerp(
        settingsDestructiveIconText,
        other.settingsDestructiveIconText,
        t,
      )!,
      settingsModalFill: Color.lerp(settingsModalFill, other.settingsModalFill, t)!,
      settingsModalInk: Color.lerp(settingsModalInk, other.settingsModalInk, t)!,
      settingsModalMuted:
          Color.lerp(settingsModalMuted, other.settingsModalMuted, t)!,
      settingsModalLine: Color.lerp(settingsModalLine, other.settingsModalLine, t)!,
      settingsModalIconBg:
          Color.lerp(settingsModalIconBg, other.settingsModalIconBg, t)!,
      settingsModalAccent:
          Color.lerp(settingsModalAccent, other.settingsModalAccent, t)!,
      settingsLogoutIconFill:
          Color.lerp(settingsLogoutIconFill, other.settingsLogoutIconFill, t)!,
      settingsLogoutIconText: Color.lerp(
        settingsLogoutIconText,
        other.settingsLogoutIconText,
        t,
      )!,
      settingsDanger: Color.lerp(settingsDanger, other.settingsDanger, t)!,
      settingsPrimary: Color.lerp(settingsPrimary, other.settingsPrimary, t)!,
      settingsRadioBorder:
          Color.lerp(settingsRadioBorder, other.settingsRadioBorder, t)!,
      settingsRadioSelected:
          Color.lerp(settingsRadioSelected, other.settingsRadioSelected, t)!,
      settingsOverlayBg: Color.lerp(settingsOverlayBg, other.settingsOverlayBg, t)!,
      settingsDialogBorder:
          Color.lerp(settingsDialogBorder, other.settingsDialogBorder, t)!,
      navigation: navigation.lerp(other.navigation, t),
      // -- 广场 --
      plazaSearchFill: Color.lerp(plazaSearchFill, other.plazaSearchFill, t)!,
      plazaSearchPlaceholder: Color.lerp(plazaSearchPlaceholder, other.plazaSearchPlaceholder, t)!,
      plazaSearchIcon: Color.lerp(plazaSearchIcon, other.plazaSearchIcon, t)!,
      plazaSearchClear: Color.lerp(plazaSearchClear, other.plazaSearchClear, t)!,
      plazaQueueFill: Color.lerp(plazaQueueFill, other.plazaQueueFill, t)!,
      plazaQueueBorder: Color.lerp(plazaQueueBorder, other.plazaQueueBorder, t)!,
      plazaQueueText: Color.lerp(plazaQueueText, other.plazaQueueText, t)!,
      plazaMenuFill: Color.lerp(plazaMenuFill, other.plazaMenuFill, t)!,
      plazaMenuBorder: Color.lerp(plazaMenuBorder, other.plazaMenuBorder, t)!,
      plazaMenuChosenFill: Color.lerp(plazaMenuChosenFill, other.plazaMenuChosenFill, t)!,
      plazaMenuChosenText: Color.lerp(plazaMenuChosenText, other.plazaMenuChosenText, t)!,
      plazaMenuShadow: Color.lerp(plazaMenuShadow, other.plazaMenuShadow, t)!,
      plazaBodyText: Color.lerp(plazaBodyText, other.plazaBodyText, t)!,
      plazaMetaText: Color.lerp(plazaMetaText, other.plazaMetaText, t)!,
      plazaHintText: Color.lerp(plazaHintText, other.plazaHintText, t)!,
      plazaCapacityText: Color.lerp(plazaCapacityText, other.plazaCapacityText, t)!,
      plazaFractionText: Color.lerp(plazaFractionText, other.plazaFractionText, t)!,
      plazaProgressTrack: Color.lerp(plazaProgressTrack, other.plazaProgressTrack, t)!,
      plazaProgressFill: Color.lerp(plazaProgressFill, other.plazaProgressFill, t)!,
      plazaEmptyTitle: Color.lerp(plazaEmptyTitle, other.plazaEmptyTitle, t)!,
      plazaEmptyDesc: Color.lerp(plazaEmptyDesc, other.plazaEmptyDesc, t)!,
      plazaStateText: Color.lerp(plazaStateText, other.plazaStateText, t)!,
      plazaStateTitle: Color.lerp(plazaStateTitle, other.plazaStateTitle, t)!,
      plazaActionBorder: Color.lerp(plazaActionBorder, other.plazaActionBorder, t)!,
      plazaActionFill: Color.lerp(plazaActionFill, other.plazaActionFill, t)!,
      plazaActionText: Color.lerp(plazaActionText, other.plazaActionText, t)!,
      plazaMoreBorder: Color.lerp(plazaMoreBorder, other.plazaMoreBorder, t)!,
      plazaMoreFill: Color.lerp(plazaMoreFill, other.plazaMoreFill, t)!,
      plazaMoreIcon: Color.lerp(plazaMoreIcon, other.plazaMoreIcon, t)!,
      plazaMoreText: Color.lerp(plazaMoreText, other.plazaMoreText, t)!,
      plazaRibbonFill: Color.lerp(plazaRibbonFill, other.plazaRibbonFill, t)!,
      plazaRibbonText: Color.lerp(plazaRibbonText, other.plazaRibbonText, t)!,
      plazaRibbonBorder: Color.lerp(plazaRibbonBorder, other.plazaRibbonBorder, t)!,
      plazaCoverPlaceholder: Color.lerp(plazaCoverPlaceholder, other.plazaCoverPlaceholder, t)!,
      plazaSkeletonBlock: Color.lerp(plazaSkeletonBlock, other.plazaSkeletonBlock, t)!,
      plazaSkeletonShine: Color.lerp(plazaSkeletonShine, other.plazaSkeletonShine, t)!,
      plazaSideTrackFill: Color.lerp(plazaSideTrackFill, other.plazaSideTrackFill, t)!,
      plazaSideTrackHoldingFill: Color.lerp(plazaSideTrackHoldingFill, other.plazaSideTrackHoldingFill, t)!,
      plazaSideTrackHoldingBorder: Color.lerp(plazaSideTrackHoldingBorder, other.plazaSideTrackHoldingBorder, t)!,
      plazaSideDot: Color.lerp(plazaSideDot, other.plazaSideDot, t)!,
      plazaPickerBorder: Color.lerp(plazaPickerBorder, other.plazaPickerBorder, t)!,
      plazaPickerOptionText: Color.lerp(plazaPickerOptionText, other.plazaPickerOptionText, t)!,
      plazaPickerPreviewText: Color.lerp(plazaPickerPreviewText, other.plazaPickerPreviewText, t)!,
      plazaPickerCaptionFill: Color.lerp(plazaPickerCaptionFill, other.plazaPickerCaptionFill, t)!,
      plazaPickerShadow: Color.lerp(plazaPickerShadow, other.plazaPickerShadow, t)!,
      plazaPickerShadow2: Color.lerp(plazaPickerShadow2, other.plazaPickerShadow2, t)!,
      plazaPickerPreviewShadow: Color.lerp(plazaPickerPreviewShadow, other.plazaPickerPreviewShadow, t)!,
      plazaPickerGradientTop: Color.lerp(plazaPickerGradientTop, other.plazaPickerGradientTop, t)!,
      plazaPickerGradientBottom: Color.lerp(plazaPickerGradientBottom, other.plazaPickerGradientBottom, t)!,
      plazaPickerPreviewGradient1: Color.lerp(plazaPickerPreviewGradient1, other.plazaPickerPreviewGradient1, t)!,
      plazaPickerPreviewGradient2: Color.lerp(plazaPickerPreviewGradient2, other.plazaPickerPreviewGradient2, t)!,
      plazaPickerPreviewGradient3: Color.lerp(plazaPickerPreviewGradient3, other.plazaPickerPreviewGradient3, t)!,
      plazaBrandMarkA: Color.lerp(plazaBrandMarkA, other.plazaBrandMarkA, t)!,
      plazaBrandMarkB: Color.lerp(plazaBrandMarkB, other.plazaBrandMarkB, t)!,
      // -- 详情 --
      detailView: Color.lerp(detailView, other.detailView, t)!,
      detailHeadBorder: Color.lerp(detailHeadBorder, other.detailHeadBorder, t)!,
      detailHeadText: Color.lerp(detailHeadText, other.detailHeadText, t)!,
      detailPhotoBg: Color.lerp(detailPhotoBg, other.detailPhotoBg, t)!,
      detailPlateFill: Color.lerp(detailPlateFill, other.detailPlateFill, t)!,
      detailPlateText: Color.lerp(detailPlateText, other.detailPlateText, t)!,
      detailTitle: Color.lerp(detailTitle, other.detailTitle, t)!,
      detailChipFill: Color.lerp(detailChipFill, other.detailChipFill, t)!,
      detailChipText: Color.lerp(detailChipText, other.detailChipText, t)!,
      detailChipGoldFill: Color.lerp(detailChipGoldFill, other.detailChipGoldFill, t)!,
      detailChipGoldText: Color.lerp(detailChipGoldText, other.detailChipGoldText, t)!,
      detailChipBlueFill: Color.lerp(detailChipBlueFill, other.detailChipBlueFill, t)!,
      detailChipBlueText: Color.lerp(detailChipBlueText, other.detailChipBlueText, t)!,
      detailChipGreenFill: Color.lerp(detailChipGreenFill, other.detailChipGreenFill, t)!,
      detailChipGreenText: Color.lerp(detailChipGreenText, other.detailChipGreenText, t)!,
      detailOpenNote: Color.lerp(detailOpenNote, other.detailOpenNote, t)!,
      detailCapBorder: Color.lerp(detailCapBorder, other.detailCapBorder, t)!,
      detailCapFill: Color.lerp(detailCapFill, other.detailCapFill, t)!,
      detailCapIcon: Color.lerp(detailCapIcon, other.detailCapIcon, t)!,
      detailCapTop: Color.lerp(detailCapTop, other.detailCapTop, t)!,
      detailCapStrong: Color.lerp(detailCapStrong, other.detailCapStrong, t)!,
      detailBarTrack: Color.lerp(detailBarTrack, other.detailBarTrack, t)!,
      detailBarFill: Color.lerp(detailBarFill, other.detailBarFill, t)!,
      detailPanelFill: Color.lerp(detailPanelFill, other.detailPanelFill, t)!,
      detailPanelBorder: Color.lerp(detailPanelBorder, other.detailPanelBorder, t)!,
      detailEyebrow: Color.lerp(detailEyebrow, other.detailEyebrow, t)!,
      detailSignRowDivider: Color.lerp(detailSignRowDivider, other.detailSignRowDivider, t)!,
      detailSignSub: Color.lerp(detailSignSub, other.detailSignSub, t)!,
      detailSmallBtnFill: Color.lerp(detailSmallBtnFill, other.detailSmallBtnFill, t)!,
      detailSmallBtnText: Color.lerp(detailSmallBtnText, other.detailSmallBtnText, t)!,
      detailSmallBtnBorder: Color.lerp(detailSmallBtnBorder, other.detailSmallBtnBorder, t)!,
      detailSmallBtnDisabledFill: Color.lerp(detailSmallBtnDisabledFill, other.detailSmallBtnDisabledFill, t)!,
      detailSmallBtnDisabledText: Color.lerp(detailSmallBtnDisabledText, other.detailSmallBtnDisabledText, t)!,
      detailSmallBtnDisabledBorder: Color.lerp(detailSmallBtnDisabledBorder, other.detailSmallBtnDisabledBorder, t)!,
      detailInlineOk: Color.lerp(detailInlineOk, other.detailInlineOk, t)!,
      detailInlineMuted: Color.lerp(detailInlineMuted, other.detailInlineMuted, t)!,
      detailQuickDivider: Color.lerp(detailQuickDivider, other.detailQuickDivider, t)!,
      detailQuickIcon: Color.lerp(detailQuickIcon, other.detailQuickIcon, t)!,
      detailQuickLabel: Color.lerp(detailQuickLabel, other.detailQuickLabel, t)!,
      detailQuickStrong: Color.lerp(detailQuickStrong, other.detailQuickStrong, t)!,
      detailWayfinderBorder: Color.lerp(detailWayfinderBorder, other.detailWayfinderBorder, t)!,
      detailWayfinderFill: Color.lerp(detailWayfinderFill, other.detailWayfinderFill, t)!,
      detailWayfinderLabel: Color.lerp(detailWayfinderLabel, other.detailWayfinderLabel, t)!,
      detailWayfinderLabelFill: Color.lerp(detailWayfinderLabelFill, other.detailWayfinderLabelFill, t)!,
      detailJumpBtn: Color.lerp(detailJumpBtn, other.detailJumpBtn, t)!,
      detailJumpIconFill: Color.lerp(detailJumpIconFill, other.detailJumpIconFill, t)!,
      detailJumpIcon: Color.lerp(detailJumpIcon, other.detailJumpIcon, t)!,
      detailReadTitle: Color.lerp(detailReadTitle, other.detailReadTitle, t)!,
      detailReadTitleMark: Color.lerp(detailReadTitleMark, other.detailReadTitleMark, t)!,
      detailReadDivider: Color.lerp(detailReadDivider, other.detailReadDivider, t)!,
      detailSecHead: Color.lerp(detailSecHead, other.detailSecHead, t)!,
      detailSecNote: Color.lerp(detailSecNote, other.detailSecNote, t)!,
      detailRowKey: Color.lerp(detailRowKey, other.detailRowKey, t)!,
      detailRowVal: Color.lerp(detailRowVal, other.detailRowVal, t)!,
      detailMiniHeading: Color.lerp(detailMiniHeading, other.detailMiniHeading, t)!,
      detailRuleFill: Color.lerp(detailRuleFill, other.detailRuleFill, t)!,
      detailRuleText: Color.lerp(detailRuleText, other.detailRuleText, t)!,
      detailRemainingVal: Color.lerp(detailRemainingVal, other.detailRemainingVal, t)!,
      detailParagraph: Color.lerp(detailParagraph, other.detailParagraph, t)!,
      detailCourseFill: Color.lerp(detailCourseFill, other.detailCourseFill, t)!,
      detailCourseBorder: Color.lerp(detailCourseBorder, other.detailCourseBorder, t)!,
      detailCourseIconFill: Color.lerp(detailCourseIconFill, other.detailCourseIconFill, t)!,
      detailCourseIcon: Color.lerp(detailCourseIcon, other.detailCourseIcon, t)!,
      detailCourseSmall: Color.lerp(detailCourseSmall, other.detailCourseSmall, t)!,
      detailStickyFill: Color.lerp(detailStickyFill, other.detailStickyFill, t)!,
      detailStickyBorder: Color.lerp(detailStickyBorder, other.detailStickyBorder, t)!,
      detailStickyNote: Color.lerp(detailStickyNote, other.detailStickyNote, t)!,
      detailPrimary: Color.lerp(detailPrimary, other.detailPrimary, t)!,
      detailSecondaryText: Color.lerp(detailSecondaryText, other.detailSecondaryText, t)!,
      detailSecondaryBorder: Color.lerp(detailSecondaryBorder, other.detailSecondaryBorder, t)!,
      detailBtnDisabledFill: Color.lerp(detailBtnDisabledFill, other.detailBtnDisabledFill, t)!,
      detailBtnDisabledText: Color.lerp(detailBtnDisabledText, other.detailBtnDisabledText, t)!,
      detailBtnDisabledBorder: Color.lerp(detailBtnDisabledBorder, other.detailBtnDisabledBorder, t)!,
      detailRegistered: Color.lerp(detailRegistered, other.detailRegistered, t)!,
      detailRegisteredSmall: Color.lerp(detailRegisteredSmall, other.detailRegisteredSmall, t)!,
      detailRegisteredDot: Color.lerp(detailRegisteredDot, other.detailRegisteredDot, t)!,
      detailPreNoticeBorder: Color.lerp(detailPreNoticeBorder, other.detailPreNoticeBorder, t)!,
      detailPreNoticeFill: Color.lerp(detailPreNoticeFill, other.detailPreNoticeFill, t)!,
      detailPreNoticeText: Color.lerp(detailPreNoticeText, other.detailPreNoticeText, t)!,
      detailPreNoticeIcon: Color.lerp(detailPreNoticeIcon, other.detailPreNoticeIcon, t)!,
      detailPreNoticeClose: Color.lerp(detailPreNoticeClose, other.detailPreNoticeClose, t)!,
      detailModalOverlay: Color.lerp(detailModalOverlay, other.detailModalOverlay, t)!,
      detailSheetFill: Color.lerp(detailSheetFill, other.detailSheetFill, t)!,
      detailSheetHeading: Color.lerp(detailSheetHeading, other.detailSheetHeading, t)!,
      detailSheetText: Color.lerp(detailSheetText, other.detailSheetText, t)!,
      detailSheetInputBorder: Color.lerp(detailSheetInputBorder, other.detailSheetInputBorder, t)!,
      detailSheetInputFill: Color.lerp(detailSheetInputFill, other.detailSheetInputFill, t)!,
      detailSheetInputText: Color.lerp(detailSheetInputText, other.detailSheetInputText, t)!,
      detailChoiceBorder: Color.lerp(detailChoiceBorder, other.detailChoiceBorder, t)!,
      detailChoiceFill: Color.lerp(detailChoiceFill, other.detailChoiceFill, t)!,
      detailChoiceText: Color.lerp(detailChoiceText, other.detailChoiceText, t)!,
      detailChoiceAccent: Color.lerp(detailChoiceAccent, other.detailChoiceAccent, t)!,
      detailRatingBorder: Color.lerp(detailRatingBorder, other.detailRatingBorder, t)!,
      detailRatingText: Color.lerp(detailRatingText, other.detailRatingText, t)!,
      detailRatingFill: Color.lerp(detailRatingFill, other.detailRatingFill, t)!,
      detailRatingActive: Color.lerp(detailRatingActive, other.detailRatingActive, t)!,
      detailError: Color.lerp(detailError, other.detailError, t)!,
      // -- 队列 --
      queueView: Color.lerp(queueView, other.queueView, t)!,
      queueHeadBorder: Color.lerp(queueHeadBorder, other.queueHeadBorder, t)!,
      queueHeadTitle: Color.lerp(queueHeadTitle, other.queueHeadTitle, t)!,
      queueSelectMode: Color.lerp(queueSelectMode, other.queueSelectMode, t)!,
      queueGroupMark: Color.lerp(queueGroupMark, other.queueGroupMark, t)!,
      queueGroupTitle: Color.lerp(queueGroupTitle, other.queueGroupTitle, t)!,
      queueGroupCount: Color.lerp(queueGroupCount, other.queueGroupCount, t)!,
      queueGroupLine: Color.lerp(queueGroupLine, other.queueGroupLine, t)!,
      queueItemDivider: Color.lerp(queueItemDivider, other.queueItemDivider, t)!,
      queueItemSelectedFill: Color.lerp(queueItemSelectedFill, other.queueItemSelectedFill, t)!,
      queueCoverBg: Color.lerp(queueCoverBg, other.queueCoverBg, t)!,
      queueTitle: Color.lerp(queueTitle, other.queueTitle, t)!,
      queueBadgeWaitingFill: Color.lerp(queueBadgeWaitingFill, other.queueBadgeWaitingFill, t)!,
      queueBadgeWaitingText: Color.lerp(queueBadgeWaitingText, other.queueBadgeWaitingText, t)!,
      queueBadgeSuccessFill: Color.lerp(queueBadgeSuccessFill, other.queueBadgeSuccessFill, t)!,
      queueBadgeSuccessText: Color.lerp(queueBadgeSuccessText, other.queueBadgeSuccessText, t)!,
      queueBadgeErrorFill: Color.lerp(queueBadgeErrorFill, other.queueBadgeErrorFill, t)!,
      queueBadgeErrorText: Color.lerp(queueBadgeErrorText, other.queueBadgeErrorText, t)!,
      queueBadgeUncertainFill: Color.lerp(queueBadgeUncertainFill, other.queueBadgeUncertainFill, t)!,
      queueBadgeUncertainText: Color.lerp(queueBadgeUncertainText, other.queueBadgeUncertainText, t)!,
      queueBadgeMutedFill: Color.lerp(queueBadgeMutedFill, other.queueBadgeMutedFill, t)!,
      queueBadgeMutedText: Color.lerp(queueBadgeMutedText, other.queueBadgeMutedText, t)!,
      queueRole: Color.lerp(queueRole, other.queueRole, t)!,
      queueLine: Color.lerp(queueLine, other.queueLine, t)!,
      queueLineIcon: Color.lerp(queueLineIcon, other.queueLineIcon, t)!,
      queueMessage: Color.lerp(queueMessage, other.queueMessage, t)!,
      queueItemActionBorder: Color.lerp(queueItemActionBorder, other.queueItemActionBorder, t)!,
      queueItemActionText: Color.lerp(queueItemActionText, other.queueItemActionText, t)!,
      queueEmpty: Color.lerp(queueEmpty, other.queueEmpty, t)!,
      queueEmptyIconFill: Color.lerp(queueEmptyIconFill, other.queueEmptyIconFill, t)!,
      queueEmptyIconText: Color.lerp(queueEmptyIconText, other.queueEmptyIconText, t)!,
      queueEmptyStrong: Color.lerp(queueEmptyStrong, other.queueEmptyStrong, t)!,
      queueEmptyBtn: Color.lerp(queueEmptyBtn, other.queueEmptyBtn, t)!,
      queueFooterFill: Color.lerp(queueFooterFill, other.queueFooterFill, t)!,
      queueFooterBorder: Color.lerp(queueFooterBorder, other.queueFooterBorder, t)!,
      queueCount: Color.lerp(queueCount, other.queueCount, t)!,
      queueCountB: Color.lerp(queueCountB, other.queueCountB, t)!,
      queueToolbarBtn: Color.lerp(queueToolbarBtn, other.queueToolbarBtn, t)!,
      queueToolbarBtnDivider: Color.lerp(queueToolbarBtnDivider, other.queueToolbarBtnDivider, t)!,
      queueToolbarBtnDisabled: Color.lerp(queueToolbarBtnDisabled, other.queueToolbarBtnDisabled, t)!,
      // -- 个人中心业务页 --
      pfBg: Color.lerp(pfBg, other.pfBg, t)!,
      pfCard: Color.lerp(pfCard, other.pfCard, t)!,
      pfText: Color.lerp(pfText, other.pfText, t)!,
      pfMuted: Color.lerp(pfMuted, other.pfMuted, t)!,
      pfLine: Color.lerp(pfLine, other.pfLine, t)!,
      pfAccent: Color.lerp(pfAccent, other.pfAccent, t)!,
      pfSoft: Color.lerp(pfSoft, other.pfSoft, t)!,
      pfShadow: Color.lerp(pfShadow, other.pfShadow, t)!,
      pfPrimary: Color.lerp(pfPrimary, other.pfPrimary, t)!,
      pfPrimaryDisabledFill: Color.lerp(pfPrimaryDisabledFill, other.pfPrimaryDisabledFill, t)!,
      pfPrimaryDisabledText: Color.lerp(pfPrimaryDisabledText, other.pfPrimaryDisabledText, t)!,
      pfOutlineBorder: Color.lerp(pfOutlineBorder, other.pfOutlineBorder, t)!,
      pfTagFill: Color.lerp(pfTagFill, other.pfTagFill, t)!,
      pfTagText: Color.lerp(pfTagText, other.pfTagText, t)!,
      pfTagWarmFill: Color.lerp(pfTagWarmFill, other.pfTagWarmFill, t)!,
      pfTagWarmText: Color.lerp(pfTagWarmText, other.pfTagWarmText, t)!,
      pfTagLiveFill: Color.lerp(pfTagLiveFill, other.pfTagLiveFill, t)!,
      pfTagLiveText: Color.lerp(pfTagLiveText, other.pfTagLiveText, t)!,
      pfTagPositiveFill: Color.lerp(pfTagPositiveFill, other.pfTagPositiveFill, t)!,
      pfTagPositiveText: Color.lerp(pfTagPositiveText, other.pfTagPositiveText, t)!,
      pfTagMutedFill: Color.lerp(pfTagMutedFill, other.pfTagMutedFill, t)!,
      pfTagMutedText: Color.lerp(pfTagMutedText, other.pfTagMutedText, t)!,
      pfArrow: Color.lerp(pfArrow, other.pfArrow, t)!,
      pfInfoText: Color.lerp(pfInfoText, other.pfInfoText, t)!,
      pfErrorBg: Color.lerp(pfErrorBg, other.pfErrorBg, t)!,
      pfErrorText: Color.lerp(pfErrorText, other.pfErrorText, t)!,
      pfHistoryBtnBg: Color.lerp(pfHistoryBtnBg, other.pfHistoryBtnBg, t)!,
      pfScannerFrom: Color.lerp(pfScannerFrom, other.pfScannerFrom, t)!,
      pfScannerTo: Color.lerp(pfScannerTo, other.pfScannerTo, t)!,
      pfScannerStrong: Color.lerp(pfScannerStrong, other.pfScannerStrong, t)!,
      pfScannerSpan: Color.lerp(pfScannerSpan, other.pfScannerSpan, t)!,
      pfFrameCorner: Color.lerp(pfFrameCorner, other.pfFrameCorner, t)!,
      pfGlyph: Color.lerp(pfGlyph, other.pfGlyph, t)!,
      pfScanLine: Color.lerp(pfScanLine, other.pfScanLine, t)!,
      pfHaloBorder: Color.lerp(pfHaloBorder, other.pfHaloBorder, t)!,
      pfHaloRing35: Color.lerp(pfHaloRing35, other.pfHaloRing35, t)!,
      pfHaloRing70: Color.lerp(pfHaloRing70, other.pfHaloRing70, t)!,
      pfBatchDot: Color.lerp(pfBatchDot, other.pfBatchDot, t)!,
      pfStar: Color.lerp(pfStar, other.pfStar, t)!,
      pfResultDot: Color.lerp(pfResultDot, other.pfResultDot, t)!,
      pfSpinnerTrack: Color.lerp(pfSpinnerTrack, other.pfSpinnerTrack, t)!,
      pfEmptyIcon: Color.lerp(pfEmptyIcon, other.pfEmptyIcon, t)!,
      profileTitle: Color.lerp(profileTitle, other.profileTitle, t)!,
      profileRoleFill: Color.lerp(profileRoleFill, other.profileRoleFill, t)!,
      profileRoleText: Color.lerp(profileRoleText, other.profileRoleText, t)!,
      profileDetails: Color.lerp(profileDetails, other.profileDetails, t)!,
      profileSchool: Color.lerp(profileSchool, other.profileSchool, t)!,
      profileInterestFill: Color.lerp(profileInterestFill, other.profileInterestFill, t)!,
      profileInterestBorder: Color.lerp(profileInterestBorder, other.profileInterestBorder, t)!,
      profileInterestText: Color.lerp(profileInterestText, other.profileInterestText, t)!,
      profileAvatarBg: Color.lerp(profileAvatarBg, other.profileAvatarBg, t)!,
      profileOverviewFill: Color.lerp(profileOverviewFill, other.profileOverviewFill, t)!,
      profileOverviewBorder: Color.lerp(profileOverviewBorder, other.profileOverviewBorder, t)!,
      profileOverviewTitle: Color.lerp(profileOverviewTitle, other.profileOverviewTitle, t)!,
      profileLink: Color.lerp(profileLink, other.profileLink, t)!,
      profileMetricDivider: Color.lerp(profileMetricDivider, other.profileMetricDivider, t)!,
      profileMetricFirst: Color.lerp(profileMetricFirst, other.profileMetricFirst, t)!,
      profileMetricValue: Color.lerp(profileMetricValue, other.profileMetricValue, t)!,
      profileActionIcon: Color.lerp(profileActionIcon, other.profileActionIcon, t)!,
      profileActionDivider: Color.lerp(profileActionDivider, other.profileActionDivider, t)!,
      profileActionLabel: Color.lerp(profileActionLabel, other.profileActionLabel, t)!,
      profileBadgeDot: Color.lerp(profileBadgeDot, other.profileBadgeDot, t)!,
      profileSettings: Color.lerp(profileSettings, other.profileSettings, t)!,
      profileDialogFill: Color.lerp(profileDialogFill, other.profileDialogFill, t)!,
      profileDialogBorder: Color.lerp(profileDialogBorder, other.profileDialogBorder, t)!,
      profileDialogHeadBorder: Color.lerp(profileDialogHeadBorder, other.profileDialogHeadBorder, t)!,
      profileDialogTitle: Color.lerp(profileDialogTitle, other.profileDialogTitle, t)!,
      profileDialogClose: Color.lerp(profileDialogClose, other.profileDialogClose, t)!,
      profileDialogOverlay: Color.lerp(profileDialogOverlay, other.profileDialogOverlay, t)!,
      profileIdentityFill: Color.lerp(profileIdentityFill, other.profileIdentityFill, t)!,
      profileDialogName: Color.lerp(profileDialogName, other.profileDialogName, t)!,
      profileTypeText: Color.lerp(profileTypeText, other.profileTypeText, t)!,
      profileTagFill: Color.lerp(profileTagFill, other.profileTagFill, t)!,
      profileTagBorder: Color.lerp(profileTagBorder, other.profileTagBorder, t)!,
      profileTagText: Color.lerp(profileTagText, other.profileTagText, t)!,
      profileSectionTitle: Color.lerp(profileSectionTitle, other.profileSectionTitle, t)!,
      profileSectionBorder: Color.lerp(profileSectionBorder, other.profileSectionBorder, t)!,
      profileRowLabel: Color.lerp(profileRowLabel, other.profileRowLabel, t)!,
      profileRowValue: Color.lerp(profileRowValue, other.profileRowValue, t)!,
      extraViewBg: Color.lerp(extraViewBg, other.extraViewBg, t)!,
      extraCard: Color.lerp(extraCard, other.extraCard, t)!,
      extraInk: Color.lerp(extraInk, other.extraInk, t)!,
      extraMuted: Color.lerp(extraMuted, other.extraMuted, t)!,
      extraLine: Color.lerp(extraLine, other.extraLine, t)!,
      extraAccent: Color.lerp(extraAccent, other.extraAccent, t)!,
      extraSoft: Color.lerp(extraSoft, other.extraSoft, t)!,
      extraGold13: Color.lerp(extraGold13, other.extraGold13, t)!,
      extraGold14: Color.lerp(extraGold14, other.extraGold14, t)!,
      extraGold16: Color.lerp(extraGold16, other.extraGold16, t)!,
      extraGold18: Color.lerp(extraGold18, other.extraGold18, t)!,
      extraGold5: Color.lerp(extraGold5, other.extraGold5, t)!,
      extraLogo: Color.lerp(extraLogo, other.extraLogo, t)!,
      extraSectionMark: Color.lerp(extraSectionMark, other.extraSectionMark, t)!,
      extraDialogOverlay: Color.lerp(extraDialogOverlay, other.extraDialogOverlay, t)!,
      scheduleAddBorder: Color.lerp(scheduleAddBorder, other.scheduleAddBorder, t)!,
      scheduleAddText: Color.lerp(scheduleAddText, other.scheduleAddText, t)!,
      scheduleAgendaLabel: Color.lerp(scheduleAgendaLabel, other.scheduleAgendaLabel, t)!,
      scheduleColHead: Color.lerp(scheduleColHead, other.scheduleColHead, t)!,
      scheduleDetailActionBorder: Color.lerp(scheduleDetailActionBorder, other.scheduleDetailActionBorder, t)!,
      scheduleDetailActionFill: Color.lerp(scheduleDetailActionFill, other.scheduleDetailActionFill, t)!,
      scheduleDetailCaption: Color.lerp(scheduleDetailCaption, other.scheduleDetailCaption, t)!,
      scheduleDetailDelete: Color.lerp(scheduleDetailDelete, other.scheduleDetailDelete, t)!,
      scheduleDetailDeleteBorder: Color.lerp(scheduleDetailDeleteBorder, other.scheduleDetailDeleteBorder, t)!,
      scheduleDetailDemo: Color.lerp(scheduleDetailDemo, other.scheduleDetailDemo, t)!,
      scheduleDetailDialogFill: Color.lerp(scheduleDetailDialogFill, other.scheduleDetailDialogFill, t)!,
      scheduleDetailEyebrow: Color.lerp(scheduleDetailEyebrow, other.scheduleDetailEyebrow, t)!,
      scheduleDetailFooterBorder: Color.lerp(scheduleDetailFooterBorder, other.scheduleDetailFooterBorder, t)!,
      scheduleDetailIconFill: Color.lerp(scheduleDetailIconFill, other.scheduleDetailIconFill, t)!,
      scheduleDetailIconText: Color.lerp(scheduleDetailIconText, other.scheduleDetailIconText, t)!,
      scheduleDetailLabel: Color.lerp(scheduleDetailLabel, other.scheduleDetailLabel, t)!,
      scheduleDetailRowBorder: Color.lerp(scheduleDetailRowBorder, other.scheduleDetailRowBorder, t)!,
      scheduleDetailSub: Color.lerp(scheduleDetailSub, other.scheduleDetailSub, t)!,
      scheduleDetailTitle: Color.lerp(scheduleDetailTitle, other.scheduleDetailTitle, t)!,
      scheduleDetailTopBorder: Color.lerp(scheduleDetailTopBorder, other.scheduleDetailTopBorder, t)!,
      scheduleDetailTopFill: Color.lerp(scheduleDetailTopFill, other.scheduleDetailTopFill, t)!,
      scheduleDetailValue: Color.lerp(scheduleDetailValue, other.scheduleDetailValue, t)!,
      scheduleDialogFill: Color.lerp(scheduleDialogFill, other.scheduleDialogFill, t)!,
      scheduleDialogText: Color.lerp(scheduleDialogText, other.scheduleDialogText, t)!,
      scheduleEditorBadgeFill: Color.lerp(scheduleEditorBadgeFill, other.scheduleEditorBadgeFill, t)!,
      scheduleEditorBadgeText: Color.lerp(scheduleEditorBadgeText, other.scheduleEditorBadgeText, t)!,
      scheduleEditorBorder: Color.lerp(scheduleEditorBorder, other.scheduleEditorBorder, t)!,
      scheduleEditorCancelBorder: Color.lerp(scheduleEditorCancelBorder, other.scheduleEditorCancelBorder, t)!,
      scheduleEditorCancelText: Color.lerp(scheduleEditorCancelText, other.scheduleEditorCancelText, t)!,
      scheduleEditorClear: Color.lerp(scheduleEditorClear, other.scheduleEditorClear, t)!,
      scheduleEditorCloseFill: Color.lerp(scheduleEditorCloseFill, other.scheduleEditorCloseFill, t)!,
      scheduleEditorCloseText: Color.lerp(scheduleEditorCloseText, other.scheduleEditorCloseText, t)!,
      scheduleEditorCount: Color.lerp(scheduleEditorCount, other.scheduleEditorCount, t)!,
      scheduleEditorError: Color.lerp(scheduleEditorError, other.scheduleEditorError, t)!,
      scheduleEditorFieldBorder: Color.lerp(scheduleEditorFieldBorder, other.scheduleEditorFieldBorder, t)!,
      scheduleEditorFieldFill: Color.lerp(scheduleEditorFieldFill, other.scheduleEditorFieldFill, t)!,
      scheduleEditorFocusBorder: Color.lerp(scheduleEditorFocusBorder, other.scheduleEditorFocusBorder, t)!,
      scheduleEditorFocusRing: Color.lerp(scheduleEditorFocusRing, other.scheduleEditorFocusRing, t)!,
      scheduleEditorHeading: Color.lerp(scheduleEditorHeading, other.scheduleEditorHeading, t)!,
      scheduleEditorInputText: Color.lerp(scheduleEditorInputText, other.scheduleEditorInputText, t)!,
      scheduleEditorLabel: Color.lerp(scheduleEditorLabel, other.scheduleEditorLabel, t)!,
      scheduleEditorMarker: Color.lerp(scheduleEditorMarker, other.scheduleEditorMarker, t)!,
      scheduleEditorMeta: Color.lerp(scheduleEditorMeta, other.scheduleEditorMeta, t)!,
      scheduleEditorPlaceholder: Color.lerp(scheduleEditorPlaceholder, other.scheduleEditorPlaceholder, t)!,
      scheduleEditorPreset: Color.lerp(scheduleEditorPreset, other.scheduleEditorPreset, t)!,
      scheduleEditorRequired: Color.lerp(scheduleEditorRequired, other.scheduleEditorRequired, t)!,
      scheduleEditorSave: Color.lerp(scheduleEditorSave, other.scheduleEditorSave, t)!,
      scheduleEditorSaveBorder: Color.lerp(scheduleEditorSaveBorder, other.scheduleEditorSaveBorder, t)!,
      scheduleEditorWeekBorder: Color.lerp(scheduleEditorWeekBorder, other.scheduleEditorWeekBorder, t)!,
      scheduleEditorWeekCheckedBorder: Color.lerp(scheduleEditorWeekCheckedBorder, other.scheduleEditorWeekCheckedBorder, t)!,
      scheduleEditorWeekCheckedFill: Color.lerp(scheduleEditorWeekCheckedFill, other.scheduleEditorWeekCheckedFill, t)!,
      scheduleEditorWeekCheckedText: Color.lerp(scheduleEditorWeekCheckedText, other.scheduleEditorWeekCheckedText, t)!,
      scheduleEditorWeekText: Color.lerp(scheduleEditorWeekText, other.scheduleEditorWeekText, t)!,
      scheduleGenericBorder: Color.lerp(scheduleGenericBorder, other.scheduleGenericBorder, t)!,
      scheduleGenericText: Color.lerp(scheduleGenericText, other.scheduleGenericText, t)!,
      scheduleMenuBorder: Color.lerp(scheduleMenuBorder, other.scheduleMenuBorder, t)!,
      scheduleMenuCheck: Color.lerp(scheduleMenuCheck, other.scheduleMenuCheck, t)!,
      scheduleMenuOption: Color.lerp(scheduleMenuOption, other.scheduleMenuOption, t)!,
      scheduleMenuSelectedFill: Color.lerp(scheduleMenuSelectedFill, other.scheduleMenuSelectedFill, t)!,
      scheduleMenuSelectedText: Color.lerp(scheduleMenuSelectedText, other.scheduleMenuSelectedText, t)!,
      scheduleMenuSmall: Color.lerp(scheduleMenuSmall, other.scheduleMenuSmall, t)!,
      scheduleOverlay: Color.lerp(scheduleOverlay, other.scheduleOverlay, t)!,
      scheduleSegmentActiveFill: Color.lerp(scheduleSegmentActiveFill, other.scheduleSegmentActiveFill, t)!,
      scheduleSegmentActiveText: Color.lerp(scheduleSegmentActiveText, other.scheduleSegmentActiveText, t)!,
      scheduleSegmentFill: Color.lerp(scheduleSegmentFill, other.scheduleSegmentFill, t)!,
      scheduleSegmentText: Color.lerp(scheduleSegmentText, other.scheduleSegmentText, t)!,
      scheduleStatBorder: Color.lerp(scheduleStatBorder, other.scheduleStatBorder, t)!,
      scheduleStatFirst: Color.lerp(scheduleStatFirst, other.scheduleStatFirst, t)!,
      scheduleStatLabel: Color.lerp(scheduleStatLabel, other.scheduleStatLabel, t)!,
      scheduleTermSmall: Color.lerp(scheduleTermSmall, other.scheduleTermSmall, t)!,
      scheduleTimeSub: Color.lerp(scheduleTimeSub, other.scheduleTimeSub, t)!,
      scheduleTimeText: Color.lerp(scheduleTimeText, other.scheduleTimeText, t)!,
      scheduleTodayBorder: Color.lerp(scheduleTodayBorder, other.scheduleTodayBorder, t)!,
      scheduleTodayFill: Color.lerp(scheduleTodayFill, other.scheduleTodayFill, t)!,
      scheduleTodayText: Color.lerp(scheduleTodayText, other.scheduleTodayText, t)!,
      scheduleTodayText2: Color.lerp(scheduleTodayText2, other.scheduleTodayText2, t)!,
      scheduleTodayUnderline: Color.lerp(scheduleTodayUnderline, other.scheduleTodayUnderline, t)!,
      scheduleWeekActiveFill: Color.lerp(scheduleWeekActiveFill, other.scheduleWeekActiveFill, t)!,
      scheduleWeekActiveText: Color.lerp(scheduleWeekActiveText, other.scheduleWeekActiveText, t)!,
      scheduleWeekText: Color.lerp(scheduleWeekText, other.scheduleWeekText, t)!,
      extraDanger: Color.lerp(extraDanger, other.extraDanger, t)!,
    );
  }
}

extension ProtoTokensOf on BuildContext {
  ProtoTokens get protoTokens =>
      Theme.of(this).extension<ProtoTokens>() ?? ProtoTokens.light;
}
