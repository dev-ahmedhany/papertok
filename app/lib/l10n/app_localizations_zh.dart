// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get feedHot => '热门';

  @override
  String get feedHotSubtitle => 'alphaXiv 热议';

  @override
  String get feedTrending => '趋势';

  @override
  String get feedTrendingSubtitle => 'Hugging Face 投票';

  @override
  String get feedNew => '最新';

  @override
  String get feedNewSubtitle => '本周提交';

  @override
  String get feedForYou => '推荐';

  @override
  String get feedForYouSubtitle => '根据你的点赞推荐';

  @override
  String feedArchiveSubtitle(String archive) {
    return '$archive的全部短片，最新在前';
  }

  @override
  String feedTabLabel(String title, String subtitle) {
    return '$title，$subtitle';
  }

  @override
  String feedTabTooltip(String title, String subtitle) {
    return '$title：$subtitle';
  }

  @override
  String get trackAll => '全部';

  @override
  String get trackAi => 'AI';

  @override
  String get trackSecurity => '安全';

  @override
  String get trackCloud => '云计算';

  @override
  String get trackApps => '应用与软件';

  @override
  String get trackRobotics => '机器人';

  @override
  String get trackScience => '科学';

  @override
  String get archiveAll => '全部领域';

  @override
  String get archiveCs => '计算机科学';

  @override
  String get archiveMath => '数学';

  @override
  String get archivePhysics => '物理学';

  @override
  String get archiveQBio => '定量生物学';

  @override
  String get archiveQFin => '定量金融';

  @override
  String get archiveStat => '统计学';

  @override
  String get archiveEess => '电气工程与系统科学';

  @override
  String get archiveEcon => '经济学';

  @override
  String get youSignIn => '我的（登录）';

  @override
  String youSignedInAs(String name) {
    return '我的，已登录：$name';
  }

  @override
  String get savedReels => '收藏的短片';

  @override
  String get offlineDemo => '离线演示 — 正在显示示例短片';

  @override
  String get loadingReels => '正在加载短片';

  @override
  String get loadFailed => '无法加载短片。请检查网络连接。';

  @override
  String get noReels => '这里还没有短片。';

  @override
  String get retry => '重试';

  @override
  String get retryLoadingReels => '重新加载短片';

  @override
  String get cancel => '取消';

  @override
  String get remove => '移除';

  @override
  String removeInterestTitle(String title) {
    return '移除“$title”？';
  }

  @override
  String get removeInterestBody => '你可以通过它的链接再次添加。';

  @override
  String removeInterestTooltip(String title) {
    return '移除“$title”';
  }

  @override
  String get pushPromptTitle => '要接收每日热门论文吗？';

  @override
  String get pushPromptBody =>
      'PaperReels 每天可以给你发一条热门论文通知。接下来手机会请求通知权限。你可以随时在系统设置中关闭。';

  @override
  String get notNow => '暂不';

  @override
  String get pushTurnOn => '开启';

  @override
  String get pushTurnOnTooltip => '开启每日通知';

  @override
  String get backToFeed => '返回信息流';

  @override
  String get savedTitle => '收藏';

  @override
  String get savedEmpty => '还没有收藏。\n点按短片上的书签，就能收藏到这里。';

  @override
  String openReel(String title) {
    return '打开短片：$title';
  }

  @override
  String get backToSaved => '返回收藏的短片';

  @override
  String get linkCopied => '链接已复制';

  @override
  String reelSemantics(String title, String authors) {
    return '论文：$title。$authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors 及另外 $count 人',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => '下一个场景';

  @override
  String get previousScene => '上一个场景';

  @override
  String get play => '播放';

  @override
  String get pause => '暂停';

  @override
  String get paused => '已暂停';

  @override
  String sceneOf(int current, int total) {
    return '第 $current 个场景，共 $total 个';
  }

  @override
  String hotRank(int rank) {
    return 'alphaXiv 热议 #$rank';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 票',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => '语音已开启';

  @override
  String get voiceOff => '语音已关闭';

  @override
  String noticeLabel(String notice) {
    return '提示：$notice';
  }

  @override
  String get save => '收藏';

  @override
  String get unsave => '取消收藏';

  @override
  String get share => '分享';

  @override
  String get like => '点赞';

  @override
  String get unlike => '取消点赞';

  @override
  String readOn(String source) {
    return '在 $source 阅读';
  }

  @override
  String get sourcePaper => '论文';

  @override
  String get discussOnAlphaxiv => '在 alphaXiv 讨论';

  @override
  String get endOfReel => '短片结束。向上滑动查看下一篇论文';

  @override
  String get swipeUp => '向上滑动查看下一篇论文';

  @override
  String get reelInEnglish => '以英文显示';

  @override
  String get signInTitle => '登录 PaperReels';

  @override
  String get signInIntro =>
      '登录是可选的。没有账号也能使用全部功能。登录后，收藏的论文会同步，你的点赞会让“推荐”更懂你，还能收到每日热门论文通知。';

  @override
  String get checkingSignIn => '正在检查登录方式';

  @override
  String get signInNotReady => '登录功能正在准备中。你的点赞和收藏的论文暂时保存在这台设备上。';

  @override
  String get continueWithApple => '通过 Apple 继续';

  @override
  String get continueWithGoogle => '通过 Google 继续';

  @override
  String get continueWithEmail => '通过邮箱继续';

  @override
  String get emailAddress => '邮箱地址';

  @override
  String get sendCode => '发送验证码';

  @override
  String get enterValidEmail => '请输入有效的邮箱地址。';

  @override
  String codeSent(String email) {
    return '我们已向 $email 发送了 6 位验证码。';
  }

  @override
  String get codeLabel => '6 位验证码';

  @override
  String get verifyAndSignIn => '验证并登录';

  @override
  String get enterCode => '请输入 6 位验证码。';

  @override
  String get otherSignInOptions => '其他登录方式';

  @override
  String get otherOptions => '其他方式';

  @override
  String errorLine(String message) {
    return '错误：$message';
  }

  @override
  String get errorBadCode => '验证码不正确。请检查后重试。';

  @override
  String get errorTooManyTries => '尝试次数过多。请重新获取验证码。';

  @override
  String get errorNetwork => '没有网络连接。请检查网络后重试。';

  @override
  String get errorMailNotConfigured => '邮箱登录暂时不可用。';

  @override
  String get errorGeneric => '出了点问题。请重试。';

  @override
  String get youTitle => '我的';

  @override
  String signedInAs(String name) {
    return '已登录：$name';
  }

  @override
  String get signOut => '退出登录';

  @override
  String get deleteAccount => '删除账号';

  @override
  String get deleteAccountTitle => '要删除你的账号吗？';

  @override
  String get deleteAccountBody => '这会从我们的服务器上删除你的账号、同步的收藏论文、点赞和通知设置。';

  @override
  String get continueLabel => '继续';

  @override
  String get deleteForeverTitle => '此操作无法撤销';

  @override
  String get deleteForeverBody => '你的账号及其数据将被永久删除。确定要立即删除吗？';

  @override
  String get deleteForever => '永久删除';

  @override
  String get language => '语言';

  @override
  String languageRowLabel(String name) {
    return '语言：$name';
  }

  @override
  String get welcomePickedForYou => '为你精选';

  @override
  String welcomePickedFor(String audience) {
    return '为$audience精选';
  }

  @override
  String get welcomeDefaultHeadline => '用 30 秒短片了解最新研究。';

  @override
  String get welcomeChangeAnytime => '可随时更改。';

  @override
  String welcomeRemoveTooltip(String title) {
    return '从我的信息流中移除“$title”';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return '保留“$title”';
  }

  @override
  String get gotIt => '知道了';

  @override
  String get getAppText => 'PaperReels 应用体验更佳';

  @override
  String get getApp => '下载应用';

  @override
  String get dismiss => '关闭';

  @override
  String get updateTitle => '更新 PaperReels';

  @override
  String get updateDefaultMessage => 'PaperReels 有新版本了。';

  @override
  String updateBanner(String message) {
    return '有可用更新。$message';
  }

  @override
  String get dismissUpdate => '关闭更新提示';

  @override
  String get updateReload => '重新加载';

  @override
  String get updateOpenStore => '打开应用商店';

  @override
  String coreLabelled(String label, String text) {
    return '$label：$text';
  }

  @override
  String coreTitleThenText(String title, String text) {
    return '$title。$text';
  }

  @override
  String get coreListSeparator => '、';

  @override
  String coreQuoted(String text) {
    return '“$text”';
  }

  @override
  String get coreOpenQuote => '“';

  @override
  String get coreWhyKicker => '为什么重要';

  @override
  String coreWhySummary(String text) {
    return '为什么重要：$text';
  }

  @override
  String coreQuoteSummary(String text) {
    return '引用：$text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return '引用：$text —— $by';
  }

  @override
  String get coreBefore => '之前';

  @override
  String get coreAfter => '之后';

  @override
  String coreCompareSummary(
    String beforeLabel,
    String before,
    String afterLabel,
    String after,
  ) {
    return '$beforeLabel：$before。$afterLabel：$after';
  }

  @override
  String get storyTagQuiz => '小测验';

  @override
  String get storyHintTapAnswer => '点按选择答案';

  @override
  String get storyQuizTheAnswer => '答案揭晓';

  @override
  String get storyQuizCorrect => '答对了';

  @override
  String get storyQuizNotQuite => '差一点';

  @override
  String get storyOptionCorrect => '正确';

  @override
  String get storyOptionWrong => '错误';

  @override
  String get storyOptionPicked => '你的选择';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text，$state';
  }

  @override
  String get storyTrue => '对';

  @override
  String get storyFalse => '错';

  @override
  String get storyTagTrueFalse => '是对是错？';

  @override
  String get storyHintTapTrueFalse => '点按“对”或“错”';

  @override
  String get storyItIsTrue => '这是对的';

  @override
  String get storyItIsFalse => '这是错的';

  @override
  String get storyTagPoll => '你怎么看';

  @override
  String get storyHintTapVote => '点按投票';

  @override
  String get storyPollLocal => '你的投票只保存在本设备上';

  @override
  String get storyTagGuess => '猜数字';

  @override
  String get storyHintDragLock => '拖动后锁定';

  @override
  String get storyYourGuess => '你的猜测';

  @override
  String get storyLockInGuess => '锁定我的猜测';

  @override
  String get storyLockIn => '锁定';

  @override
  String get storyRealNumber => '实际数值';

  @override
  String get storySpotOn => '猜得真准！';

  @override
  String storyGuessOff(String amount) {
    return '相差 $amount';
  }

  @override
  String get storyTagFlipCard => '翻翻卡';

  @override
  String get storyHintTapCard => '点按卡片';

  @override
  String storyCardFront(String text) {
    return '卡片正面：$text。点按翻面。';
  }

  @override
  String storyCardBack(String text) {
    return '卡片背面：$text。点按翻面。';
  }

  @override
  String get storyQuestion => '问题';

  @override
  String get storyAnswer => '答案';

  @override
  String get storyHintTapAnswerReveal => '点按查看答案';

  @override
  String get storyTagBeforeNow => '过去与现在';

  @override
  String get storyHintDragHandle => '拖动滑块';

  @override
  String storyVersus(String before, String after) {
    return '$before 对比 $after';
  }

  @override
  String get storyTagSideBySide => '并排对比';

  @override
  String get storyHintTapSide => '点按一侧查看';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => '惊喜';

  @override
  String get storyHintTapOpen => '点按打开';

  @override
  String storyClosedGift(String teaser) {
    return '未拆开的礼物：$teaser。点按打开。';
  }

  @override
  String get storyTagRecap => '回顾';

  @override
  String get storyHintShowAll => '点按显示全部';

  @override
  String get storyTagDidYouKnow => '你知道吗？';

  @override
  String get storyHintTapMore => '点按查看更多';

  @override
  String get storyTagNextStep => '下一步';

  @override
  String get storyNextRead => '阅读';

  @override
  String get storyNextTry => '试一试';

  @override
  String get storyNextAsk => '提问';

  @override
  String get storyNextShare => '分享';

  @override
  String get storyTagDialogue => '研究者 vs 质疑者';

  @override
  String get storyHintNextLine => '点按查看下一句';

  @override
  String get storyResearcher => '研究者';

  @override
  String get storySkeptic => '质疑者';

  @override
  String get storyTagHeadline => '头条';

  @override
  String get storyTagTakeaway => '要点';

  @override
  String get storyTagHotTake => '大胆观点';

  @override
  String get storyHintVerdict => '点按查看结论';

  @override
  String get storyVerdictSupported => '论文支持这一说法';

  @override
  String get storyVerdictUnsupported => '论文不支持这一说法';

  @override
  String get storyVerdictPartly => '仅部分得到支持';

  @override
  String get storyTagCountdown => '倒计时';

  @override
  String get storyHintSkip => '点按跳过';

  @override
  String get storyTagBoom => '砰！';

  @override
  String get storyHintBurst => '点按再来一次';

  @override
  String get explainKickerDefinition => '定义';

  @override
  String explainForExample(String example) {
    return '例如：$example';
  }

  @override
  String get explainKickerAnalogy => '打个比方';

  @override
  String get explainIsLike => '就像';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing就像$analogy。$why';
  }

  @override
  String get explainKickerEli5 => '大白话讲解';

  @override
  String explainQuoted(String text) {
    return '“$text”';
  }

  @override
  String get explainKickerTldr => '简而言之';

  @override
  String get explainKickerFaq => '常见问题';

  @override
  String get explainFaqQ => '问';

  @override
  String get explainFaqA => '答';

  @override
  String explainFaqSummary(String question, String answer) {
    return '问：$question 答：$answer';
  }

  @override
  String get explainKickerGlossary => '术语表';

  @override
  String get explainKickerMythFact => '误区还是事实';

  @override
  String get explainMyth => '误区';

  @override
  String get explainFact => '事实';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return '误区：$myth。事实：$fact';
  }

  @override
  String get explainKickerProsCons => '优点与缺点';

  @override
  String get explainPros => '优点';

  @override
  String get explainCons => '缺点';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title。优点：$pros。缺点：$cons';
  }

  @override
  String get explainKickerCauseEffect => '因果关系';

  @override
  String get explainCause => '原因';

  @override
  String get explainEffect => '结果';

  @override
  String explainCauseLine(String text) {
    return '原因：$text';
  }

  @override
  String explainEffectLine(String text) {
    return '结果：$text';
  }

  @override
  String get explainKickerMatrix => '2×2 矩阵';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return '纵轴：$y。横轴：$x。四个格子（按阅读顺序）：$cells。';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return '重点：$cell。';
  }

  @override
  String get explainKickerVenn => '交集';

  @override
  String explainVennOnly(String name) {
    return '仅$name';
  }

  @override
  String get explainVennBoth => '两者共有';

  @override
  String get explainKickerChecklist => '清单';

  @override
  String get explainDone => '已完成';

  @override
  String get explainToDo => '待完成';

  @override
  String get explainNotDone => '未完成';

  @override
  String get explainKickerFlowchart => '流程图';

  @override
  String get explainYes => '是';

  @override
  String get explainNo => '否';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title。开始：$start。问题：$question 是：$yes。否：$no';
  }

  @override
  String get explainKickerPipeline => '流程';

  @override
  String explainStage(int number, String name) {
    return '第 $number 步，$name';
  }

  @override
  String get explainKickerLayers => '层级';

  @override
  String get explainLayersTop => '顶层';

  @override
  String get explainLayersBase => '底层';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title，从顶层到底层：$layers';
  }

  @override
  String get explainKickerTree => '树状图';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root分为：$branches';
  }

  @override
  String get explainKickerCycle => '循环';

  @override
  String explainCycleBackTo(int first) {
    return '然后回到第 $first 步';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title：$stages，然后回到$first';
  }

  @override
  String get explainKickerTimeline => '时间线';

  @override
  String get metaVenuePeerReviewed => '同行评审期刊';

  @override
  String get metaVenuePreprint => '预印本，尚未经过同行评审';

  @override
  String get metaVenueConference => '会议论文';

  @override
  String get metaVenueThesis => '学位论文';

  @override
  String metaLinkLabel(String label) {
    return '$label，在浏览器中打开';
  }

  @override
  String get metaOpensInBrowser => '在浏览器中打开';

  @override
  String get metaDatasetPublic => '公开：可下载';

  @override
  String get metaDatasetOnRequest => '可向作者索取';

  @override
  String get metaDatasetPrivate => '未公开';

  @override
  String metaLimitSummary(String headline, String detail) {
    return '局限：$headline。$detail';
  }

  @override
  String get metaReproQuestion => '能复现吗？';

  @override
  String get metaReproReleased => '代码已公开';

  @override
  String get metaReproPartial => '部分公开';

  @override
  String get metaReproNotReleased => '未公开';

  @override
  String metaEthicsSummary(String note) {
    return '伦理：$note';
  }

  @override
  String metaPaperId(String id) {
    return '论文 $id';
  }

  @override
  String chartCountsIn(String unit) {
    return '计数单位：$unit';
  }

  @override
  String chartAcross(String label) {
    return '横轴：$label';
  }

  @override
  String chartValuesIn(String unit) {
    return '数值单位：$unit';
  }

  @override
  String chartSparkStart(String value) {
    return '起点 $value';
  }

  @override
  String chartSparkNow(String value) {
    return '当前 $value';
  }

  @override
  String get chartHollowDot => '空心点：未命名的数据点';

  @override
  String chartRange(String value, String low, String high) {
    return '$value（$low 至 $high）';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value（$low 至 $high）$unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '上升',
      'down': '下降',
      'other': '不变',
    });
    return '$_temp0';
  }

  @override
  String chartSparklineSummary(
    String direction,
    String last,
    String first,
    String trend,
  ) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '$last，较 $first 上升。趋势：$trend',
      'down': '$last，较 $first 下降。趋势：$trend',
      'other': '$last，与 $first 持平。趋势：$trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel与$xLabel的关系：$points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value，刻度范围 $min 到 $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '百分之$percent $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '100 个中有 $filled 个$label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '从 $from 上升到 $to',
      'down': '从 $from 下降到 $to',
      'other': '没有变化，从 $from 到 $to',
    });
    return '$_temp0';
  }

  @override
  String chartDeltaSummaryBy(
    String direction,
    String from,
    String to,
    String change,
  ) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '上升 $change，从 $from 到 $to',
      'down': '下降 $change，从 $from 到 $to',
      'other': '没有变化：$from 到 $to',
    });
    return '$_temp0';
  }

  @override
  String chartLabelled(String label, String text) {
    return '$label：$text';
  }

  @override
  String sciCellSummary(int count, String kind, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$kind，共 $count 个部分：$parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => '动物细胞';

  @override
  String get sciCellBacterium => '细菌';

  @override
  String get sciCellNeuron => '神经元';

  @override
  String get sciCellVirus => '病毒';

  @override
  String get sciCellGeneric => '细胞';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '由 $count 个元件组成的串联电路：$parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => '电阻';

  @override
  String get sciPartCapacitor => '电容';

  @override
  String get sciPartInductor => '电感';

  @override
  String get sciPartBattery => '电池';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => '开关';

  @override
  String get sciPartGround => '接地';

  @override
  String get sciPartOpamp => '运算放大器';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel与$xLabel的关系：$points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel与$xLabel的相图，区域：$regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker位于$region';
  }

  @override
  String sciMean(String value) {
    return '均值 $value';
  }

  @override
  String sciSpread(String value) {
    return '离散度 $value';
  }

  @override
  String sciDistNormal(String label) {
    return '$label的正态分布';
  }

  @override
  String sciDistSkewedRight(String label) {
    return '$label的右偏分布';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return '$label的左偏分布';
  }

  @override
  String sciDistBimodal(String label) {
    return '$label的双峰分布';
  }

  @override
  String sciDistUniform(String label) {
    return '$label的均匀分布';
  }

  @override
  String sciDistHeavyTail(String label) {
    return '$label的重尾分布';
  }

  @override
  String sciDistOther(String label) {
    return '$label的分布';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol 表示$meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape：$measures';
  }

  @override
  String get sciShapeTriangle => '三角形';

  @override
  String get sciShapeRectangle => '矩形';

  @override
  String get sciShapeCircle => '圆';

  @override
  String get sciShapePentagon => '五边形';

  @override
  String get sciShapeHexagon => '六边形';

  @override
  String get sciShapeCube => '立方体';

  @override
  String sciMagnitudeSummary(String items) {
    return '对数刻度：$items';
  }

  @override
  String get sciLogScaleNote => '对数刻度：每格 ×10';

  @override
  String get sciRegionNorthAmerica => '北美洲';

  @override
  String get sciRegionSouthAmerica => '南美洲';

  @override
  String get sciRegionEurope => '欧洲';

  @override
  String get sciRegionAfrica => '非洲';

  @override
  String get sciRegionAsia => '亚洲';

  @override
  String get sciRegionOceania => '大洋洲';

  @override
  String get sciRegionWorld => '全球';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个地点：$places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return '$rows 行 $cols 列的矩阵：$cells';
  }

  @override
  String sciMatrixRow(int number) {
    return '第 $number 行';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个原子排成链状：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个原子排成环状：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个原子排成星状：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个原子：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个节点：$names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条连线：$links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA 到 $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 层：$layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center，有 $count 个天体绕其运行：$bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount相当于$meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field：$label';
  }

  @override
  String sciStrength(String value) {
    return '强度 $value';
  }

  @override
  String get sciFieldRotation => '旋转场';

  @override
  String get sciFieldSource => '源场';

  @override
  String get sciFieldSink => '汇场';

  @override
  String get sciFieldSaddle => '鞍点场';

  @override
  String get sciFieldShear => '剪切场';

  @override
  String get sciFieldUniform => '均匀场';

  @override
  String get sciFieldOther => '向量场';

  @override
  String sciFrequency(String value) {
    return '频率 $value';
  }

  @override
  String sciAmplitude(String value) {
    return '振幅 $value';
  }

  @override
  String get sciWaveSine => '正弦波';

  @override
  String get sciWaveSquare => '方波';

  @override
  String get sciWaveSawtooth => '锯齿波';

  @override
  String get sciWavePulse => '脉冲波';

  @override
  String get sciWaveDecay => '衰减波';

  @override
  String get sciWaveChirp => '啁啾信号';

  @override
  String get sciWaveOther => '波';

  @override
  String get navHome => '首页';

  @override
  String get filterTopics => '按主题筛选';

  @override
  String filterTopicsOn(String name) {
    return '按主题筛选，当前：$name';
  }
}
