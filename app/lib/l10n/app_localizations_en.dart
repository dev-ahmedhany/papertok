// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get feedHot => 'Hot';

  @override
  String get feedHotSubtitle => 'Hot on alphaXiv';

  @override
  String get feedTrending => 'Trending';

  @override
  String get feedTrendingSubtitle => 'Hugging Face upvotes';

  @override
  String get feedNew => 'New';

  @override
  String get feedNewSubtitle => 'Submitted this week';

  @override
  String get feedForYou => 'For you';

  @override
  String get feedForYouSubtitle => 'Picked from your likes';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'All $archive reels, newest first';
  }

  @override
  String feedTabLabel(String title, String subtitle) {
    return '$title, $subtitle';
  }

  @override
  String feedTabTooltip(String title, String subtitle) {
    return '$title: $subtitle';
  }

  @override
  String get trackAll => 'All';

  @override
  String get trackAi => 'AI';

  @override
  String get trackSecurity => 'Security';

  @override
  String get trackCloud => 'Cloud';

  @override
  String get trackApps => 'Apps & Software';

  @override
  String get trackRobotics => 'Robotics';

  @override
  String get trackScience => 'Science';

  @override
  String get archiveAll => 'All topics';

  @override
  String get archiveCs => 'Computer Science';

  @override
  String get archiveMath => 'Mathematics';

  @override
  String get archivePhysics => 'Physics';

  @override
  String get archiveQBio => 'Quantitative Biology';

  @override
  String get archiveQFin => 'Quantitative Finance';

  @override
  String get archiveStat => 'Statistics';

  @override
  String get archiveEess => 'Electrical Engineering and Systems Science';

  @override
  String get archiveEcon => 'Economics';

  @override
  String get youSignIn => 'You (sign in)';

  @override
  String youSignedInAs(String name) {
    return 'You, signed in as $name';
  }

  @override
  String get savedReels => 'Saved reels';

  @override
  String get offlineDemo => 'Offline demo — showing sample reels';

  @override
  String get loadingReels => 'Loading reels';

  @override
  String get loadFailed => 'Couldn\'t load reels. Check your connection.';

  @override
  String get noReels => 'No reels here yet.';

  @override
  String get retry => 'Retry';

  @override
  String get retryLoadingReels => 'Retry loading reels';

  @override
  String get cancel => 'Cancel';

  @override
  String get remove => 'Remove';

  @override
  String removeInterestTitle(String title) {
    return 'Remove $title?';
  }

  @override
  String get removeInterestBody => 'You can pick it again from its link.';

  @override
  String removeInterestTooltip(String title) {
    return 'Remove $title';
  }

  @override
  String get pushPromptTitle => 'Get the daily top paper?';

  @override
  String get pushPromptBody =>
      'PaperReels can send one notification a day with the top paper. Your phone will ask for permission next. You can turn it off any time in system settings.';

  @override
  String get notNow => 'Not now';

  @override
  String get pushTurnOn => 'Turn on';

  @override
  String get pushTurnOnTooltip => 'Turn on daily notification';

  @override
  String get backToFeed => 'Back to feed';

  @override
  String get savedTitle => 'Saved';

  @override
  String get savedEmpty =>
      'Nothing saved yet.\nTap the bookmark on a reel to keep it here.';

  @override
  String openReel(String title) {
    return 'Open reel: $title';
  }

  @override
  String get backToSaved => 'Back to saved reels';

  @override
  String get linkCopied => 'Link copied';

  @override
  String reelSemantics(String title, String authors) {
    return 'Paper: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count more',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Next scene';

  @override
  String get previousScene => 'Previous scene';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get paused => 'Paused';

  @override
  String sceneOf(int current, int total) {
    return 'Scene $current of $total';
  }

  @override
  String hotRank(int rank) {
    return 'Hot on alphaXiv #$rank';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upvotes',
      one: '$count upvote',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'Voice on';

  @override
  String get voiceOff => 'Voice off';

  @override
  String noticeLabel(String notice) {
    return 'Notice: $notice';
  }

  @override
  String get save => 'Save';

  @override
  String get unsave => 'Unsave';

  @override
  String get share => 'Share';

  @override
  String get like => 'Like';

  @override
  String get unlike => 'Unlike';

  @override
  String readOn(String source) {
    return 'Read on $source';
  }

  @override
  String get sourcePaper => 'Paper';

  @override
  String get discussOnAlphaxiv => 'Discuss on alphaXiv';

  @override
  String get endOfReel => 'End of reel. Swipe up for the next paper';

  @override
  String get swipeUp => 'Swipe up for the next paper';

  @override
  String get reelInEnglish => 'Shown in English';

  @override
  String get signInTitle => 'Sign in to PaperReels';

  @override
  String get signInIntro =>
      'Optional. Everything works without an account. Signing in adds synced saved papers, likes that shape “For you”, and a daily top-paper notification.';

  @override
  String get checkingSignIn => 'Checking sign-in options';

  @override
  String get signInNotReady =>
      'Sign-in is being set up. Your likes and saved papers stay on this device for now.';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get emailAddress => 'Email address';

  @override
  String get sendCode => 'Send me a code';

  @override
  String get enterValidEmail => 'Enter a valid email address.';

  @override
  String codeSent(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get verifyAndSignIn => 'Verify and sign in';

  @override
  String get enterCode => 'Enter the 6-digit code.';

  @override
  String get otherSignInOptions => 'Other sign-in options';

  @override
  String get otherOptions => 'Other options';

  @override
  String errorLine(String message) {
    return 'Error: $message';
  }

  @override
  String get errorBadCode => 'That code is not right. Check it and try again.';

  @override
  String get errorTooManyTries => 'Too many tries. Ask for a new code.';

  @override
  String get errorNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get errorMailNotConfigured =>
      'Email sign-in is not available right now.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get youTitle => 'You';

  @override
  String signedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String get signOut => 'Sign out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'This removes your account, synced saved papers, likes and notification settings from our servers.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get deleteForeverTitle => 'This cannot be undone';

  @override
  String get deleteForeverBody =>
      'Your account and its data will be deleted permanently. Delete it now?';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get language => 'Language';

  @override
  String languageRowLabel(String name) {
    return 'Language: $name';
  }

  @override
  String get welcomePickedForYou => 'Picked for you';

  @override
  String welcomePickedFor(String audience) {
    return 'Picked for $audience';
  }

  @override
  String get welcomeDefaultHeadline => 'New research in 30-second reels.';

  @override
  String get welcomeChangeAnytime => 'Change anytime.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'Remove $title from my feeds';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'Keep $title';
  }

  @override
  String get gotIt => 'Got it';

  @override
  String get getAppText => 'PaperReels is better in the app';

  @override
  String get getApp => 'Get the app';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get updateTitle => 'Update PaperReels';

  @override
  String get updateDefaultMessage =>
      'A newer version of PaperReels is available.';

  @override
  String updateBanner(String message) {
    return 'Update available. $message';
  }

  @override
  String get dismissUpdate => 'Dismiss update notice';

  @override
  String get updateReload => 'Reload';

  @override
  String get updateOpenStore => 'Open the store';

  @override
  String coreLabelled(String label, String text) {
    return '$label: $text';
  }

  @override
  String coreTitleThenText(String title, String text) {
    return '$title. $text';
  }

  @override
  String get coreListSeparator => ', ';

  @override
  String coreQuoted(String text) {
    return '“$text”';
  }

  @override
  String get coreOpenQuote => '“';

  @override
  String get coreWhyKicker => 'Why it matters';

  @override
  String coreWhySummary(String text) {
    return 'Why it matters: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Quote: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Quote: $text — by $by';
  }

  @override
  String get coreBefore => 'Before';

  @override
  String get coreAfter => 'After';

  @override
  String coreCompareSummary(
    String beforeLabel,
    String before,
    String afterLabel,
    String after,
  ) {
    return '$beforeLabel: $before. $afterLabel: $after';
  }

  @override
  String get storyTagQuiz => 'Quiz';

  @override
  String get storyHintTapAnswer => 'Tap an answer';

  @override
  String get storyQuizTheAnswer => 'The answer';

  @override
  String get storyQuizCorrect => 'Correct';

  @override
  String get storyQuizNotQuite => 'Not quite';

  @override
  String get storyOptionCorrect => 'correct';

  @override
  String get storyOptionWrong => 'wrong';

  @override
  String get storyOptionPicked => 'your pick';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'True';

  @override
  String get storyFalse => 'False';

  @override
  String get storyTagTrueFalse => 'True or false?';

  @override
  String get storyHintTapTrueFalse => 'Tap True or False';

  @override
  String get storyItIsTrue => 'It is true';

  @override
  String get storyItIsFalse => 'It is false';

  @override
  String get storyTagPoll => 'Your take';

  @override
  String get storyHintTapVote => 'Tap to vote';

  @override
  String get storyPollLocal => 'Your vote stays on this device';

  @override
  String get storyTagGuess => 'Guess the number';

  @override
  String get storyHintDragLock => 'Drag, then lock in';

  @override
  String get storyYourGuess => 'Your guess';

  @override
  String get storyLockInGuess => 'Lock in my guess';

  @override
  String get storyLockIn => 'Lock in';

  @override
  String get storyRealNumber => 'The real number';

  @override
  String get storySpotOn => 'Spot on';

  @override
  String storyGuessOff(String amount) {
    return '$amount off';
  }

  @override
  String get storyTagFlipCard => 'Flip card';

  @override
  String get storyHintTapCard => 'Tap the card';

  @override
  String storyCardFront(String text) {
    return 'Card front: $text. Tap to flip.';
  }

  @override
  String storyCardBack(String text) {
    return 'Card back: $text. Tap to flip.';
  }

  @override
  String get storyQuestion => 'Question';

  @override
  String get storyAnswer => 'Answer';

  @override
  String get storyHintTapAnswerReveal => 'Tap for the answer';

  @override
  String get storyTagBeforeNow => 'Before and now';

  @override
  String get storyHintDragHandle => 'Drag the handle';

  @override
  String storyVersus(String before, String after) {
    return '$before versus $after';
  }

  @override
  String get storyTagSideBySide => 'Side by side';

  @override
  String get storyHintTapSide => 'Tap a side to focus it';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Surprise';

  @override
  String get storyHintTapOpen => 'Tap to open';

  @override
  String storyClosedGift(String teaser) {
    return 'Closed gift: $teaser. Tap to open.';
  }

  @override
  String get storyTagRecap => 'Recap';

  @override
  String get storyHintShowAll => 'Tap to show all';

  @override
  String get storyTagDidYouKnow => 'Did you know?';

  @override
  String get storyHintTapMore => 'Tap for more';

  @override
  String get storyTagNextStep => 'Next step';

  @override
  String get storyNextRead => 'Read it';

  @override
  String get storyNextTry => 'Try it';

  @override
  String get storyNextAsk => 'Ask';

  @override
  String get storyNextShare => 'Share';

  @override
  String get storyTagDialogue => 'Researcher vs skeptic';

  @override
  String get storyHintNextLine => 'Tap for the next line';

  @override
  String get storyResearcher => 'Researcher';

  @override
  String get storySkeptic => 'Skeptic';

  @override
  String get storyTagHeadline => 'Headline';

  @override
  String get storyTagTakeaway => 'Takeaway';

  @override
  String get storyTagHotTake => 'Hot take';

  @override
  String get storyHintVerdict => 'Tap for the verdict';

  @override
  String get storyVerdictSupported => 'The paper backs it up';

  @override
  String get storyVerdictUnsupported => 'The paper does not back it up';

  @override
  String get storyVerdictPartly => 'Only partly backed up';

  @override
  String get storyTagCountdown => 'Countdown';

  @override
  String get storyHintSkip => 'Tap to skip';

  @override
  String get storyTagBoom => 'Boom';

  @override
  String get storyHintBurst => 'Tap to burst again';

  @override
  String get explainKickerDefinition => 'Definition';

  @override
  String explainForExample(String example) {
    return 'For example: $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogy';

  @override
  String get explainIsLike => 'is like';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing is like $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'Explain like I\'m five';

  @override
  String explainQuoted(String text) {
    return '“$text”';
  }

  @override
  String get explainKickerTldr => 'TL;DR';

  @override
  String get explainKickerFaq => 'FAQ';

  @override
  String get explainFaqQ => 'Q';

  @override
  String get explainFaqA => 'A';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Question: $question Answer: $answer';
  }

  @override
  String get explainKickerGlossary => 'Glossary';

  @override
  String get explainKickerMythFact => 'Myth or fact';

  @override
  String get explainMyth => 'Myth';

  @override
  String get explainFact => 'Fact';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Myth: $myth. Fact: $fact';
  }

  @override
  String get explainKickerProsCons => 'Pros and cons';

  @override
  String get explainPros => 'Pros';

  @override
  String get explainCons => 'Cons';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Pros: $pros. Cons: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Cause and effect';

  @override
  String get explainCause => 'Cause';

  @override
  String get explainEffect => 'Effect';

  @override
  String explainCauseLine(String text) {
    return 'Cause: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Effect: $text';
  }

  @override
  String get explainKickerMatrix => 'Two by two';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Vertical axis: $y. Horizontal axis: $x. The four boxes, in reading order: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'Highlighted: $cell.';
  }

  @override
  String get explainKickerVenn => 'Overlap';

  @override
  String explainVennOnly(String name) {
    return '$name only';
  }

  @override
  String get explainVennBoth => 'Both';

  @override
  String get explainKickerChecklist => 'Checklist';

  @override
  String get explainDone => 'done';

  @override
  String get explainToDo => 'to do';

  @override
  String get explainNotDone => 'not done';

  @override
  String get explainKickerFlowchart => 'Flowchart';

  @override
  String get explainYes => 'Yes';

  @override
  String get explainNo => 'No';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title. Start: $start. Question: $question Yes: $yes. No: $no';
  }

  @override
  String get explainKickerPipeline => 'Pipeline';

  @override
  String explainStage(int number, String name) {
    return 'stage $number, $name';
  }

  @override
  String get explainKickerLayers => 'Layers';

  @override
  String get explainLayersTop => 'Top';

  @override
  String get explainLayersBase => 'Base';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, from top to base: $layers';
  }

  @override
  String get explainKickerTree => 'Tree';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root splits into $branches';
  }

  @override
  String get explainKickerCycle => 'Cycle';

  @override
  String explainCycleBackTo(int first) {
    return 'Then back to $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages, and back to $first';
  }

  @override
  String get explainKickerTimeline => 'Timeline';

  @override
  String get metaVenuePeerReviewed => 'Peer-reviewed journal';

  @override
  String get metaVenuePreprint => 'Preprint, not yet peer reviewed';

  @override
  String get metaVenueConference => 'Conference paper';

  @override
  String get metaVenueThesis => 'Thesis';

  @override
  String metaLinkLabel(String label) {
    return '$label, opens in the browser';
  }

  @override
  String get metaOpensInBrowser => 'Opens in your browser';

  @override
  String get metaDatasetPublic => 'Public: download it';

  @override
  String get metaDatasetOnRequest => 'Available on request';

  @override
  String get metaDatasetPrivate => 'Not public';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Limit: $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'Can you rerun it?';

  @override
  String get metaReproReleased => 'Code released';

  @override
  String get metaReproPartial => 'Partly released';

  @override
  String get metaReproNotReleased => 'Not released';

  @override
  String metaEthicsSummary(String note) {
    return 'Ethics: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Paper $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Counts in $unit';
  }

  @override
  String chartAcross(String label) {
    return 'Across: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Values in $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'start $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'now $value';
  }

  @override
  String get chartHollowDot => 'Hollow dot: a point without a name';

  @override
  String chartRange(String value, String low, String high) {
    return '$value ($low to $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value ($low to $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'up',
      'down': 'down',
      'other': 'unchanged',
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
      'up': '$last, up from $first. Trend: $trend',
      'down': '$last, down from $first. Trend: $trend',
      'other': '$last, unchanged from $first. Trend: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel against $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value on a scale from $min to $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent percent $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled out of 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'up from $from to $to',
      'down': 'down from $from to $to',
      'other': 'no change from $from to $to',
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
      'up': 'up by $change, from $from to $to',
      'down': 'down by $change, from $from to $to',
      'other': 'no change: $from to $to',
    });
    return '$_temp0';
  }

  @override
  String chartLabelled(String label, String text) {
    return '$label: $text';
  }

  @override
  String sciCellSummary(int count, String kind, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$kind with $count parts: $parts',
      one: '$kind with $count part: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Animal cell';

  @override
  String get sciCellBacterium => 'Bacterium';

  @override
  String get sciCellNeuron => 'Neuron';

  @override
  String get sciCellVirus => 'Virus';

  @override
  String get sciCellGeneric => 'Cell';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Series circuit of $count parts: $parts',
      one: 'Series circuit of $count part: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'resistor';

  @override
  String get sciPartCapacitor => 'capacitor';

  @override
  String get sciPartInductor => 'inductor';

  @override
  String get sciPartBattery => 'battery';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'switch';

  @override
  String get sciPartGround => 'ground';

  @override
  String get sciPartOpamp => 'op-amp';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel against $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel against $xLabel, regions $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker is in $region';
  }

  @override
  String sciMean(String value) {
    return 'mean $value';
  }

  @override
  String sciSpread(String value) {
    return 'spread $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Normal distribution of $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Right-skewed distribution of $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Left-skewed distribution of $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Bimodal distribution of $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Uniform distribution of $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Heavy-tailed distribution of $label';
  }

  @override
  String sciDistOther(String label) {
    return 'Distribution of $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol is $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'Triangle';

  @override
  String get sciShapeRectangle => 'Rectangle';

  @override
  String get sciShapeCircle => 'Circle';

  @override
  String get sciShapePentagon => 'Pentagon';

  @override
  String get sciShapeHexagon => 'Hexagon';

  @override
  String get sciShapeCube => 'Cube';

  @override
  String sciMagnitudeSummary(String items) {
    return 'On a log scale: $items';
  }

  @override
  String get sciLogScaleNote => 'log scale: each tick is ×10';

  @override
  String get sciRegionNorthAmerica => 'North America';

  @override
  String get sciRegionSouthAmerica => 'South America';

  @override
  String get sciRegionEurope => 'Europe';

  @override
  String get sciRegionAfrica => 'Africa';

  @override
  String get sciRegionAsia => 'Asia';

  @override
  String get sciRegionOceania => 'Oceania';

  @override
  String get sciRegionWorld => 'Worldwide';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places: $places',
      one: '$count place: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return '$rows by $cols matrix: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'row $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atoms in a chain: $atoms',
      one: '$count atom in a chain: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atoms in a ring: $atoms',
      one: '$count atom in a ring: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atoms in a star: $atoms',
      one: '$count atom in a star: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atoms: $atoms',
      one: '$count atom: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes: $names',
      one: '$count node: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links: $links',
      one: '$count link: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA to $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count layers: $layers',
      one: '$count layer: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center with $count bodies in orbit: $bodies',
      one: '$center with $count body in orbit: $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount equals $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field: $label';
  }

  @override
  String sciStrength(String value) {
    return 'strength $value';
  }

  @override
  String get sciFieldRotation => 'Rotation field';

  @override
  String get sciFieldSource => 'Source field';

  @override
  String get sciFieldSink => 'Sink field';

  @override
  String get sciFieldSaddle => 'Saddle field';

  @override
  String get sciFieldShear => 'Shear field';

  @override
  String get sciFieldUniform => 'Uniform field';

  @override
  String get sciFieldOther => 'Vector field';

  @override
  String sciFrequency(String value) {
    return 'frequency $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'amplitude $value';
  }

  @override
  String get sciWaveSine => 'Sine wave';

  @override
  String get sciWaveSquare => 'Square wave';

  @override
  String get sciWaveSawtooth => 'Sawtooth wave';

  @override
  String get sciWavePulse => 'Pulse wave';

  @override
  String get sciWaveDecay => 'Decaying wave';

  @override
  String get sciWaveChirp => 'Chirp';

  @override
  String get sciWaveOther => 'Wave';

  @override
  String get navHome => 'Home';

  @override
  String get filterTopics => 'Filter by topic';

  @override
  String filterTopicsOn(String name) {
    return 'Filter by topic, now: $name';
  }
}
