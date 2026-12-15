// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get feedHot => '人気';

  @override
  String get feedHotSubtitle => 'alphaXivで話題';

  @override
  String get feedTrending => 'トレンド';

  @override
  String get feedTrendingSubtitle => 'Hugging Faceで高評価';

  @override
  String get feedNew => '新着';

  @override
  String get feedNewSubtitle => '今週投稿された論文';

  @override
  String get feedForYou => 'おすすめ';

  @override
  String get feedForYouSubtitle => 'いいねした論文から選出';

  @override
  String feedArchiveSubtitle(String archive) {
    return '$archiveのリールすべて（新しい順）';
  }

  @override
  String feedTabLabel(String title, String subtitle) {
    return '$title、$subtitle';
  }

  @override
  String feedTabTooltip(String title, String subtitle) {
    return '$title：$subtitle';
  }

  @override
  String get trackAll => 'すべて';

  @override
  String get trackAi => 'AI';

  @override
  String get trackSecurity => 'セキュリティ';

  @override
  String get trackCloud => 'クラウド';

  @override
  String get trackApps => 'アプリ・ソフトウェア';

  @override
  String get trackRobotics => 'ロボティクス';

  @override
  String get trackScience => '科学';

  @override
  String get archiveAll => 'すべての分野';

  @override
  String get archiveCs => 'コンピュータサイエンス';

  @override
  String get archiveMath => '数学';

  @override
  String get archivePhysics => '物理学';

  @override
  String get archiveQBio => '定量生物学';

  @override
  String get archiveQFin => '計量ファイナンス';

  @override
  String get archiveStat => '統計学';

  @override
  String get archiveEess => '電気工学・システム科学';

  @override
  String get archiveEcon => '経済学';

  @override
  String get youSignIn => 'マイページ（ログイン）';

  @override
  String youSignedInAs(String name) {
    return 'マイページ、$nameでログイン中';
  }

  @override
  String get savedReels => '保存したリール';

  @override
  String get offlineDemo => 'オフラインデモ — サンプルのリールを表示中';

  @override
  String get loadingReels => 'リールを読み込み中';

  @override
  String get loadFailed => 'リールを読み込めませんでした。接続を確認してください。';

  @override
  String get noReels => 'まだリールがありません。';

  @override
  String get retry => '再試行';

  @override
  String get retryLoadingReels => 'リールを再読み込み';

  @override
  String get cancel => 'キャンセル';

  @override
  String get remove => '削除';

  @override
  String removeInterestTitle(String title) {
    return '$titleを削除しますか？';
  }

  @override
  String get removeInterestBody => 'リンクからいつでも追加し直せます。';

  @override
  String removeInterestTooltip(String title) {
    return '$titleを削除';
  }

  @override
  String get pushPromptTitle => '毎日のトップ論文を受け取りますか？';

  @override
  String get pushPromptBody =>
      'PaperReelsから1日1回、その日のトップ論文をお知らせできます。このあと、スマートフォンから通知の許可を求められます。通知はシステム設定からいつでもオフにできます。';

  @override
  String get notNow => '今はしない';

  @override
  String get pushTurnOn => 'オンにする';

  @override
  String get pushTurnOnTooltip => '毎日の通知をオンにする';

  @override
  String get backToFeed => 'フィードに戻る';

  @override
  String get savedTitle => '保存済み';

  @override
  String get savedEmpty => 'まだ何も保存されていません。\nリールのブックマークをタップすると、ここに保存されます。';

  @override
  String openReel(String title) {
    return 'リールを開く：$title';
  }

  @override
  String get backToSaved => '保存したリールに戻る';

  @override
  String get linkCopied => 'リンクをコピーしました';

  @override
  String reelSemantics(String title, String authors) {
    return '論文：$title。$authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors ほか$count名',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => '次のシーン';

  @override
  String get previousScene => '前のシーン';

  @override
  String get play => '再生';

  @override
  String get pause => '一時停止';

  @override
  String get paused => '一時停止中';

  @override
  String sceneOf(int current, int total) {
    return 'シーン$current（全$total）';
  }

  @override
  String hotRank(int rank) {
    return 'alphaXivで話題 #$rank';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '高評価 $count件',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => '音声オン';

  @override
  String get voiceOff => '音声オフ';

  @override
  String noticeLabel(String notice) {
    return '注記：$notice';
  }

  @override
  String get save => '保存';

  @override
  String get unsave => '保存を解除';

  @override
  String get share => '共有';

  @override
  String get like => 'いいね';

  @override
  String get unlike => 'いいねを取り消す';

  @override
  String readOn(String source) {
    return '$sourceで読む';
  }

  @override
  String get sourcePaper => '論文';

  @override
  String get discussOnAlphaxiv => 'alphaXivで議論する';

  @override
  String get endOfReel => 'リールの最後です。上にスワイプして次の論文へ';

  @override
  String get swipeUp => '上にスワイプして次の論文へ';

  @override
  String get reelInEnglish => '英語で表示中';

  @override
  String get signInTitle => 'PaperReelsにログイン';

  @override
  String get signInIntro =>
      'ログインは任意です。アカウントがなくてもすべての機能を使えます。ログインすると、保存した論文の同期、「おすすめ」に反映されるいいね、毎日のトップ論文の通知が使えるようになります。';

  @override
  String get checkingSignIn => 'ログイン方法を確認中';

  @override
  String get signInNotReady => 'ログイン機能は準備中です。いいねと保存した論文は、当面この端末に残ります。';

  @override
  String get continueWithApple => 'Appleで続ける';

  @override
  String get continueWithGoogle => 'Googleで続ける';

  @override
  String get continueWithEmail => 'メールで続ける';

  @override
  String get emailAddress => 'メールアドレス';

  @override
  String get sendCode => 'コードを送信';

  @override
  String get enterValidEmail => '有効なメールアドレスを入力してください。';

  @override
  String codeSent(String email) {
    return '$email に6桁のコードを送信しました。';
  }

  @override
  String get codeLabel => '6桁のコード';

  @override
  String get verifyAndSignIn => '確認してログイン';

  @override
  String get enterCode => '6桁のコードを入力してください。';

  @override
  String get otherSignInOptions => 'ほかのログイン方法';

  @override
  String get otherOptions => 'ほかの方法';

  @override
  String errorLine(String message) {
    return 'エラー：$message';
  }

  @override
  String get errorBadCode => 'コードが正しくありません。確認してもう一度お試しください。';

  @override
  String get errorTooManyTries => '試行回数が多すぎます。新しいコードをリクエストしてください。';

  @override
  String get errorNetwork => '接続できません。インターネット接続を確認して、もう一度お試しください。';

  @override
  String get errorMailNotConfigured => 'メールでのログインは現在ご利用いただけません。';

  @override
  String get errorGeneric => '問題が発生しました。もう一度お試しください。';

  @override
  String get youTitle => 'マイページ';

  @override
  String signedInAs(String name) {
    return '$nameでログイン中';
  }

  @override
  String get signOut => 'ログアウト';

  @override
  String get deleteAccount => 'アカウントを削除';

  @override
  String get deleteAccountTitle => 'アカウントを削除しますか？';

  @override
  String get deleteAccountBody => 'アカウント、同期した保存済みの論文、いいね、通知設定がサーバーから削除されます。';

  @override
  String get continueLabel => '続ける';

  @override
  String get deleteForeverTitle => 'この操作は取り消せません';

  @override
  String get deleteForeverBody => 'アカウントとそのデータは完全に削除されます。今すぐ削除しますか？';

  @override
  String get deleteForever => '完全に削除';

  @override
  String get language => '言語';

  @override
  String languageRowLabel(String name) {
    return '言語：$name';
  }

  @override
  String get welcomePickedForYou => 'あなたへのおすすめ';

  @override
  String welcomePickedFor(String audience) {
    return '$audience向けのおすすめ';
  }

  @override
  String get welcomeDefaultHeadline => '最新の研究を30秒のリールで。';

  @override
  String get welcomeChangeAnytime => 'いつでも変更できます。';

  @override
  String welcomeRemoveTooltip(String title) {
    return '$titleをフィードから削除';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return '$titleを残す';
  }

  @override
  String get gotIt => 'わかりました';

  @override
  String get getAppText => 'PaperReelsはアプリならもっと快適';

  @override
  String get getApp => 'アプリを入手';

  @override
  String get dismiss => '閉じる';

  @override
  String get updateTitle => 'PaperReelsをアップデート';

  @override
  String get updateDefaultMessage => 'PaperReelsの新しいバージョンがあります。';

  @override
  String updateBanner(String message) {
    return 'アップデートがあります。$message';
  }

  @override
  String get dismissUpdate => 'アップデートのお知らせを閉じる';

  @override
  String get updateReload => '再読み込み';

  @override
  String get updateOpenStore => 'ストアを開く';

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
    return '「$text」';
  }

  @override
  String get coreOpenQuote => '「';

  @override
  String get coreWhyKicker => 'なぜ重要か';

  @override
  String coreWhySummary(String text) {
    return 'なぜ重要か：$text';
  }

  @override
  String coreQuoteSummary(String text) {
    return '引用：$text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return '引用：$text（$by）';
  }

  @override
  String get coreBefore => 'ビフォー';

  @override
  String get coreAfter => 'アフター';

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
  String get storyTagQuiz => 'クイズ';

  @override
  String get storyHintTapAnswer => '答えをタップ';

  @override
  String get storyQuizTheAnswer => '正解は';

  @override
  String get storyQuizCorrect => '正解！';

  @override
  String get storyQuizNotQuite => '惜しい！';

  @override
  String get storyOptionCorrect => '正解';

  @override
  String get storyOptionWrong => '不正解';

  @override
  String get storyOptionPicked => 'あなたの選択';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text、$state';
  }

  @override
  String get storyTrue => '正しい';

  @override
  String get storyFalse => '誤り';

  @override
  String get storyTagTrueFalse => '正しい？誤り？';

  @override
  String get storyHintTapTrueFalse => '「正しい」か「誤り」をタップ';

  @override
  String get storyItIsTrue => '正しいです';

  @override
  String get storyItIsFalse => '誤りです';

  @override
  String get storyTagPoll => 'あなたの意見は？';

  @override
  String get storyHintTapVote => 'タップして投票';

  @override
  String get storyPollLocal => '投票はこの端末にだけ保存されます';

  @override
  String get storyTagGuess => '数字を当てよう';

  @override
  String get storyHintDragLock => 'ドラッグして決定';

  @override
  String get storyYourGuess => 'あなたの予想';

  @override
  String get storyLockInGuess => '予想を確定する';

  @override
  String get storyLockIn => '決定';

  @override
  String get storyRealNumber => '実際の数値';

  @override
  String get storySpotOn => 'ぴったり！';

  @override
  String storyGuessOff(String amount) {
    return '差：$amount';
  }

  @override
  String get storyTagFlipCard => 'めくってみよう';

  @override
  String get storyHintTapCard => 'カードをタップ';

  @override
  String storyCardFront(String text) {
    return 'カードの表：$text。タップでめくります。';
  }

  @override
  String storyCardBack(String text) {
    return 'カードの裏：$text。タップでめくります。';
  }

  @override
  String get storyQuestion => '質問';

  @override
  String get storyAnswer => '答え';

  @override
  String get storyHintTapAnswerReveal => 'タップで答えを表示';

  @override
  String get storyTagBeforeNow => '以前と今';

  @override
  String get storyHintDragHandle => 'つまみをドラッグ';

  @override
  String storyVersus(String before, String after) {
    return '$before 対 $after';
  }

  @override
  String get storyTagSideBySide => '並べて比較';

  @override
  String get storyHintTapSide => '片方をタップして強調';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'サプライズ';

  @override
  String get storyHintTapOpen => 'タップして開ける';

  @override
  String storyClosedGift(String teaser) {
    return '閉じたプレゼント：$teaser。タップして開けます。';
  }

  @override
  String get storyTagRecap => 'おさらい';

  @override
  String get storyHintShowAll => 'タップしてすべて表示';

  @override
  String get storyTagDidYouKnow => '知っていますか？';

  @override
  String get storyHintTapMore => 'タップして続きを見る';

  @override
  String get storyTagNextStep => '次の一歩';

  @override
  String get storyNextRead => '読む';

  @override
  String get storyNextTry => '試す';

  @override
  String get storyNextAsk => '質問する';

  @override
  String get storyNextShare => '共有';

  @override
  String get storyTagDialogue => '研究者vs懐疑派';

  @override
  String get storyHintNextLine => 'タップで次のセリフ';

  @override
  String get storyResearcher => '研究者';

  @override
  String get storySkeptic => '懐疑派';

  @override
  String get storyTagHeadline => '見出し';

  @override
  String get storyTagTakeaway => 'ポイント';

  @override
  String get storyTagHotTake => '大胆な主張';

  @override
  String get storyHintVerdict => 'タップして判定を見る';

  @override
  String get storyVerdictSupported => '論文はこれを裏付けています';

  @override
  String get storyVerdictUnsupported => '論文はこれを裏付けていません';

  @override
  String get storyVerdictPartly => '一部だけ裏付けられています';

  @override
  String get storyTagCountdown => 'カウントダウン';

  @override
  String get storyHintSkip => 'タップでスキップ';

  @override
  String get storyTagBoom => 'ドーン！';

  @override
  String get storyHintBurst => 'タップでもう一度';

  @override
  String get explainKickerDefinition => '定義';

  @override
  String explainForExample(String example) {
    return '例：$example';
  }

  @override
  String get explainKickerAnalogy => 'たとえ';

  @override
  String get explainIsLike => 'たとえるなら';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thingは$analogyのようなものです。$why';
  }

  @override
  String get explainKickerEli5 => 'やさしく言うと';

  @override
  String explainQuoted(String text) {
    return '「$text」';
  }

  @override
  String get explainKickerTldr => '要するに';

  @override
  String get explainKickerFaq => 'よくある質問';

  @override
  String get explainFaqQ => '問';

  @override
  String get explainFaqA => '答';

  @override
  String explainFaqSummary(String question, String answer) {
    return '質問：$question 答え：$answer';
  }

  @override
  String get explainKickerGlossary => '用語集';

  @override
  String get explainKickerMythFact => '誤解と事実';

  @override
  String get explainMyth => '誤解';

  @override
  String get explainFact => '事実';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return '誤解：$myth。事実：$fact';
  }

  @override
  String get explainKickerProsCons => '長所と短所';

  @override
  String get explainPros => '長所';

  @override
  String get explainCons => '短所';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title。長所：$pros。短所：$cons';
  }

  @override
  String get explainKickerCauseEffect => '原因と結果';

  @override
  String get explainCause => '原因';

  @override
  String get explainEffect => '結果';

  @override
  String explainCauseLine(String text) {
    return '原因：$text';
  }

  @override
  String explainEffectLine(String text) {
    return '結果：$text';
  }

  @override
  String get explainKickerMatrix => '2×2マトリクス';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return '縦軸：$y。横軸：$x。4つの枠（読む順）：$cells。';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return '注目：$cell。';
  }

  @override
  String get explainKickerVenn => '重なり';

  @override
  String explainVennOnly(String name) {
    return '$nameのみ';
  }

  @override
  String get explainVennBoth => '両方';

  @override
  String get explainKickerChecklist => 'チェックリスト';

  @override
  String get explainDone => '完了';

  @override
  String get explainToDo => '未完了';

  @override
  String get explainNotDone => '未完了';

  @override
  String get explainKickerFlowchart => 'フローチャート';

  @override
  String get explainYes => 'はい';

  @override
  String get explainNo => 'いいえ';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title。開始：$start。質問：$question はい：$yes。いいえ：$no';
  }

  @override
  String get explainKickerPipeline => '処理の流れ';

  @override
  String explainStage(int number, String name) {
    return 'ステップ$number、$name';
  }

  @override
  String get explainKickerLayers => 'レイヤー';

  @override
  String get explainLayersTop => '最上層';

  @override
  String get explainLayersBase => '土台';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title、上から土台まで：$layers';
  }

  @override
  String get explainKickerTree => 'ツリー';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$rootの分かれ方：$branches';
  }

  @override
  String get explainKickerCycle => 'サイクル';

  @override
  String explainCycleBackTo(int first) {
    return 'そしてステップ$firstに戻る';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title：$stages、そして$firstに戻る';
  }

  @override
  String get explainKickerTimeline => 'タイムライン';

  @override
  String get metaVenuePeerReviewed => '査読付き学術誌';

  @override
  String get metaVenuePreprint => 'プレプリント（査読前）';

  @override
  String get metaVenueConference => '会議論文';

  @override
  String get metaVenueThesis => '学位論文';

  @override
  String metaLinkLabel(String label) {
    return '$label、ブラウザで開きます';
  }

  @override
  String get metaOpensInBrowser => 'ブラウザで開きます';

  @override
  String get metaDatasetPublic => '公開：ダウンロード可能';

  @override
  String get metaDatasetOnRequest => 'リクエストに応じて提供';

  @override
  String get metaDatasetPrivate => '非公開';

  @override
  String metaLimitSummary(String headline, String detail) {
    return '限界：$headline。$detail';
  }

  @override
  String get metaReproQuestion => '再現できますか？';

  @override
  String get metaReproReleased => 'コード公開済み';

  @override
  String get metaReproPartial => '一部のみ公開';

  @override
  String get metaReproNotReleased => '非公開';

  @override
  String metaEthicsSummary(String note) {
    return '倫理：$note';
  }

  @override
  String metaPaperId(String id) {
    return '論文 $id';
  }

  @override
  String chartCountsIn(String unit) {
    return '件数の単位：$unit';
  }

  @override
  String chartAcross(String label) {
    return '横軸：$label';
  }

  @override
  String chartValuesIn(String unit) {
    return '値の単位：$unit';
  }

  @override
  String chartSparkStart(String value) {
    return '開始 $value';
  }

  @override
  String chartSparkNow(String value) {
    return '現在 $value';
  }

  @override
  String get chartHollowDot => '白抜きの点：名前のないデータ';

  @override
  String chartRange(String value, String low, String high) {
    return '$value（$low〜$high）';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value（$low〜$high）$unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '上昇',
      'down': '下降',
      'other': '変化なし',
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
      'up': '$last、$firstから上昇。推移：$trend',
      'down': '$last、$firstから下降。推移：$trend',
      'other': '$last、$firstから変化なし。推移：$trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$xLabelに対する$yLabel：$points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$min〜$maxの目盛りで$value';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percentパーセント $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '100のうち$filled $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '$fromから$toに上昇',
      'down': '$fromから$toに下降',
      'other': '$fromから$toで変化なし',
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
      'up': '$change上昇、$fromから$toへ',
      'down': '$change下降、$fromから$toへ',
      'other': '変化なし：$fromから$to',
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
      other: '$kind、$count個の部位：$parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => '動物細胞';

  @override
  String get sciCellBacterium => '細菌';

  @override
  String get sciCellNeuron => 'ニューロン';

  @override
  String get sciCellVirus => 'ウイルス';

  @override
  String get sciCellGeneric => '細胞';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の部品からなる直列回路：$parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => '抵抗';

  @override
  String get sciPartCapacitor => 'コンデンサ';

  @override
  String get sciPartInductor => 'インダクタ';

  @override
  String get sciPartBattery => '電池';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'スイッチ';

  @override
  String get sciPartGround => '接地';

  @override
  String get sciPartOpamp => 'オペアンプ';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$xLabelに対する$yLabel：$points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$xLabelに対する$yLabel、領域：$regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$markerは$regionにあります';
  }

  @override
  String sciMean(String value) {
    return '平均 $value';
  }

  @override
  String sciSpread(String value) {
    return 'ばらつき $value';
  }

  @override
  String sciDistNormal(String label) {
    return '$labelの正規分布';
  }

  @override
  String sciDistSkewedRight(String label) {
    return '$labelの右に裾の長い分布';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return '$labelの左に裾の長い分布';
  }

  @override
  String sciDistBimodal(String label) {
    return '$labelの二峰性分布';
  }

  @override
  String sciDistUniform(String label) {
    return '$labelの一様分布';
  }

  @override
  String sciDistHeavyTail(String label) {
    return '$labelの裾の重い分布';
  }

  @override
  String sciDistOther(String label) {
    return '$labelの分布';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbolは$meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape：$measures';
  }

  @override
  String get sciShapeTriangle => '三角形';

  @override
  String get sciShapeRectangle => '長方形';

  @override
  String get sciShapeCircle => '円';

  @override
  String get sciShapePentagon => '五角形';

  @override
  String get sciShapeHexagon => '六角形';

  @override
  String get sciShapeCube => '立方体';

  @override
  String sciMagnitudeSummary(String items) {
    return '対数目盛：$items';
  }

  @override
  String get sciLogScaleNote => '対数目盛：目盛りごとに×10';

  @override
  String get sciRegionNorthAmerica => '北米';

  @override
  String get sciRegionSouthAmerica => '南米';

  @override
  String get sciRegionEurope => 'ヨーロッパ';

  @override
  String get sciRegionAfrica => 'アフリカ';

  @override
  String get sciRegionAsia => 'アジア';

  @override
  String get sciRegionOceania => 'オセアニア';

  @override
  String get sciRegionWorld => '全世界';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか所：$places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return '$rows行$cols列の行列：$cells';
  }

  @override
  String sciMatrixRow(int number) {
    return '$number行目';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '鎖状に並んだ$count個の原子：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '環状に並んだ$count個の原子：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '星形に並んだ$count個の原子：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の原子：$atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個のノード：$names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本のリンク：$links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeAから$nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count層：$layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$centerと、その周りを回る$count個の天体：$bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amountは$meaningに相当';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field：$label';
  }

  @override
  String sciStrength(String value) {
    return '強さ $value';
  }

  @override
  String get sciFieldRotation => '回転場';

  @override
  String get sciFieldSource => '湧き出し場';

  @override
  String get sciFieldSink => '吸い込み場';

  @override
  String get sciFieldSaddle => '鞍点場';

  @override
  String get sciFieldShear => 'せん断場';

  @override
  String get sciFieldUniform => '一様場';

  @override
  String get sciFieldOther => 'ベクトル場';

  @override
  String sciFrequency(String value) {
    return '周波数 $value';
  }

  @override
  String sciAmplitude(String value) {
    return '振幅 $value';
  }

  @override
  String get sciWaveSine => '正弦波';

  @override
  String get sciWaveSquare => '矩形波';

  @override
  String get sciWaveSawtooth => 'のこぎり波';

  @override
  String get sciWavePulse => 'パルス波';

  @override
  String get sciWaveDecay => '減衰波';

  @override
  String get sciWaveChirp => 'チャープ';

  @override
  String get sciWaveOther => '波';

  @override
  String get navHome => 'ホーム';

  @override
  String get filterTopics => 'トピックで絞り込む';

  @override
  String filterTopicsOn(String name) {
    return 'トピックで絞り込む（現在：$name）';
  }
}
