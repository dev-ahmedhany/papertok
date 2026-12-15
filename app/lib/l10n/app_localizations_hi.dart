// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get feedHot => 'चर्चित';

  @override
  String get feedHotSubtitle => 'alphaXiv पर चर्चित';

  @override
  String get feedTrending => 'ट्रेंडिंग';

  @override
  String get feedTrendingSubtitle => 'Hugging Face पर अपवोट';

  @override
  String get feedNew => 'नए';

  @override
  String get feedNewSubtitle => 'इस हफ़्ते सबमिट हुए';

  @override
  String get feedForYou => 'आपके लिए';

  @override
  String get feedForYouSubtitle => 'आपकी पसंद के आधार पर चुने गए';

  @override
  String feedArchiveSubtitle(String archive) {
    return '$archive की सभी रील्स, सबसे नई पहले';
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
  String get trackAll => 'सभी';

  @override
  String get trackAi => 'एआई';

  @override
  String get trackSecurity => 'सुरक्षा';

  @override
  String get trackCloud => 'क्लाउड';

  @override
  String get trackApps => 'ऐप्स और सॉफ़्टवेयर';

  @override
  String get trackRobotics => 'रोबोटिक्स';

  @override
  String get trackScience => 'विज्ञान';

  @override
  String get archiveAll => 'सभी विषय';

  @override
  String get archiveCs => 'कंप्यूटर विज्ञान';

  @override
  String get archiveMath => 'गणित';

  @override
  String get archivePhysics => 'भौतिकी';

  @override
  String get archiveQBio => 'मात्रात्मक जीवविज्ञान';

  @override
  String get archiveQFin => 'मात्रात्मक वित्त';

  @override
  String get archiveStat => 'सांख्यिकी';

  @override
  String get archiveEess => 'विद्युत इंजीनियरिंग और सिस्टम विज्ञान';

  @override
  String get archiveEcon => 'अर्थशास्त्र';

  @override
  String get youSignIn => 'आप (साइन इन करें)';

  @override
  String youSignedInAs(String name) {
    return 'आप, $name के रूप में साइन इन हैं';
  }

  @override
  String get savedReels => 'सेव की गई रील्स';

  @override
  String get offlineDemo => 'ऑफ़लाइन डेमो — सैंपल रील्स दिखाई जा रही हैं';

  @override
  String get loadingReels => 'रील्स लोड हो रही हैं';

  @override
  String get loadFailed => 'रील्स लोड नहीं हो सकीं। अपना कनेक्शन जाँचें।';

  @override
  String get noReels => 'यहाँ अभी कोई रील नहीं है।';

  @override
  String get retry => 'फिर कोशिश करें';

  @override
  String get retryLoadingReels => 'रील्स फिर से लोड करें';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get remove => 'हटाएँ';

  @override
  String removeInterestTitle(String title) {
    return '$title हटाएँ?';
  }

  @override
  String get removeInterestBody => 'आप इसके लिंक से इसे फिर से चुन सकते हैं।';

  @override
  String removeInterestTooltip(String title) {
    return '$title हटाएँ';
  }

  @override
  String get pushPromptTitle => 'रोज़ का टॉप पेपर पाएँ?';

  @override
  String get pushPromptBody =>
      'PaperReels आपको दिन में एक बार टॉप पेपर की सूचना भेज सकता है। इसके बाद आपका फ़ोन अनुमति माँगेगा। आप इसे कभी भी सिस्टम सेटिंग्स में बंद कर सकते हैं।';

  @override
  String get notNow => 'अभी नहीं';

  @override
  String get pushTurnOn => 'चालू करें';

  @override
  String get pushTurnOnTooltip => 'रोज़ की सूचना चालू करें';

  @override
  String get backToFeed => 'फ़ीड पर वापस जाएँ';

  @override
  String get savedTitle => 'सेव किए गए';

  @override
  String get savedEmpty =>
      'अभी कुछ भी सेव नहीं किया गया है।\nकिसी रील को यहाँ रखने के लिए उस पर बुकमार्क टैप करें।';

  @override
  String openReel(String title) {
    return 'रील खोलें: $title';
  }

  @override
  String get backToSaved => 'सेव की गई रील्स पर वापस जाएँ';

  @override
  String get linkCopied => 'लिंक कॉपी हो गया';

  @override
  String reelSemantics(String title, String authors) {
    return 'पेपर: $title। $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors और $count अन्य',
      one: '$authors और $count अन्य',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'अगला दृश्य';

  @override
  String get previousScene => 'पिछला दृश्य';

  @override
  String get play => 'चलाएँ';

  @override
  String get pause => 'रोकें';

  @override
  String get paused => 'रुका हुआ';

  @override
  String sceneOf(int current, int total) {
    return '$total में से दृश्य $current';
  }

  @override
  String hotRank(int rank) {
    return 'alphaXiv पर चर्चित #$rank';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अपवोट',
      one: '$count अपवोट',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'आवाज़ चालू';

  @override
  String get voiceOff => 'आवाज़ बंद';

  @override
  String noticeLabel(String notice) {
    return 'ध्यान दें: $notice';
  }

  @override
  String get save => 'सेव करें';

  @override
  String get unsave => 'सेव से हटाएँ';

  @override
  String get share => 'शेयर करें';

  @override
  String get like => 'पसंद करें';

  @override
  String get unlike => 'पसंद हटाएँ';

  @override
  String readOn(String source) {
    return '$source पर पढ़ें';
  }

  @override
  String get sourcePaper => 'पेपर';

  @override
  String get discussOnAlphaxiv => 'alphaXiv पर चर्चा करें';

  @override
  String get endOfReel => 'रील खत्म। अगले पेपर के लिए ऊपर स्वाइप करें';

  @override
  String get swipeUp => 'अगले पेपर के लिए ऊपर स्वाइप करें';

  @override
  String get reelInEnglish => 'अंग्रेज़ी में दिखाई जा रही है';

  @override
  String get signInTitle => 'PaperReels में साइन इन करें';

  @override
  String get signInIntro =>
      'साइन इन ज़रूरी नहीं है। अकाउंट के बिना भी सब कुछ काम करता है। साइन इन करने पर आपके सेव किए गए पेपर सिंक होते हैं, आपकी पसंद से “आपके लिए” बेहतर बनता है, और रोज़ टॉप पेपर की सूचना मिलती है।';

  @override
  String get checkingSignIn => 'साइन इन के विकल्प जाँचे जा रहे हैं';

  @override
  String get signInNotReady =>
      'साइन इन की सुविधा तैयार की जा रही है। फ़िलहाल आपके पसंद किए गए और सेव किए गए पेपर इसी डिवाइस पर रहेंगे।';

  @override
  String get continueWithApple => 'Apple के साथ जारी रखें';

  @override
  String get continueWithGoogle => 'Google के साथ जारी रखें';

  @override
  String get continueWithEmail => 'ईमेल के साथ जारी रखें';

  @override
  String get emailAddress => 'ईमेल पता';

  @override
  String get sendCode => 'मुझे कोड भेजें';

  @override
  String get enterValidEmail => 'सही ईमेल पता डालें।';

  @override
  String codeSent(String email) {
    return 'हमने $email पर 6 अंकों का कोड भेजा है।';
  }

  @override
  String get codeLabel => '6 अंकों का कोड';

  @override
  String get verifyAndSignIn => 'सत्यापित करें और साइन इन करें';

  @override
  String get enterCode => '6 अंकों का कोड डालें।';

  @override
  String get otherSignInOptions => 'साइन इन के दूसरे विकल्प';

  @override
  String get otherOptions => 'दूसरे विकल्प';

  @override
  String errorLine(String message) {
    return 'त्रुटि: $message';
  }

  @override
  String get errorBadCode => 'यह कोड सही नहीं है। जाँचकर फिर से कोशिश करें।';

  @override
  String get errorTooManyTries =>
      'बहुत ज़्यादा कोशिशें हो गईं। नया कोड माँगें।';

  @override
  String get errorNetwork =>
      'कनेक्शन नहीं है। अपना इंटरनेट जाँचकर फिर से कोशिश करें।';

  @override
  String get errorMailNotConfigured => 'ईमेल से साइन इन अभी उपलब्ध नहीं है।';

  @override
  String get errorGeneric => 'कुछ गड़बड़ हो गई। कृपया फिर से कोशिश करें।';

  @override
  String get youTitle => 'आप';

  @override
  String signedInAs(String name) {
    return '$name के रूप में साइन इन हैं';
  }

  @override
  String get signOut => 'साइन आउट करें';

  @override
  String get deleteAccount => 'अकाउंट हटाएँ';

  @override
  String get deleteAccountTitle => 'अपना अकाउंट हटाएँ?';

  @override
  String get deleteAccountBody =>
      'इससे हमारे सर्वर से आपका अकाउंट, सिंक किए गए सेव और पसंद किए गए पेपर, और सूचना सेटिंग्स हट जाएँगी।';

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get deleteForeverTitle => 'इसे वापस नहीं लिया जा सकता';

  @override
  String get deleteForeverBody =>
      'आपका अकाउंट और उसका डेटा हमेशा के लिए हटा दिया जाएगा। अभी हटाएँ?';

  @override
  String get deleteForever => 'हमेशा के लिए हटाएँ';

  @override
  String get language => 'भाषा';

  @override
  String languageRowLabel(String name) {
    return 'भाषा: $name';
  }

  @override
  String get welcomePickedForYou => 'आपके लिए चुना गया';

  @override
  String welcomePickedFor(String audience) {
    return '$audience के लिए चुना गया';
  }

  @override
  String get welcomeDefaultHeadline => 'नई रिसर्च, 30-सेकंड की रील्स में।';

  @override
  String get welcomeChangeAnytime => 'आप इसे कभी भी बदल सकते हैं।';

  @override
  String welcomeRemoveTooltip(String title) {
    return '$title को मेरी फ़ीड से हटाएँ';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return '$title रखें';
  }

  @override
  String get gotIt => 'ठीक है';

  @override
  String get getAppText => 'PaperReels ऐप में और भी बेहतर है';

  @override
  String get getApp => 'ऐप पाएँ';

  @override
  String get dismiss => 'बंद करें';

  @override
  String get updateTitle => 'PaperReels अपडेट करें';

  @override
  String get updateDefaultMessage => 'PaperReels का नया वर्शन उपलब्ध है।';

  @override
  String updateBanner(String message) {
    return 'अपडेट उपलब्ध है। $message';
  }

  @override
  String get dismissUpdate => 'अपडेट की सूचना बंद करें';

  @override
  String get updateReload => 'फिर से लोड करें';

  @override
  String get updateOpenStore => 'स्टोर खोलें';

  @override
  String coreLabelled(String label, String text) {
    return '$label: $text';
  }

  @override
  String coreTitleThenText(String title, String text) {
    return '$title। $text';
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
  String get coreWhyKicker => 'यह क्यों अहम है';

  @override
  String coreWhySummary(String text) {
    return 'यह क्यों अहम है: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'उद्धरण: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'उद्धरण: $text — $by';
  }

  @override
  String get coreBefore => 'पहले';

  @override
  String get coreAfter => 'बाद में';

  @override
  String coreCompareSummary(
    String beforeLabel,
    String before,
    String afterLabel,
    String after,
  ) {
    return '$beforeLabel: $before। $afterLabel: $after';
  }

  @override
  String get storyTagQuiz => 'क्विज़';

  @override
  String get storyHintTapAnswer => 'कोई जवाब टैप करें';

  @override
  String get storyQuizTheAnswer => 'सही जवाब';

  @override
  String get storyQuizCorrect => 'सही!';

  @override
  String get storyQuizNotQuite => 'थोड़ा-सा चूक गए';

  @override
  String get storyOptionCorrect => 'सही';

  @override
  String get storyOptionWrong => 'गलत';

  @override
  String get storyOptionPicked => 'आपका चुनाव';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'सही';

  @override
  String get storyFalse => 'गलत';

  @override
  String get storyTagTrueFalse => 'सही या गलत?';

  @override
  String get storyHintTapTrueFalse => 'सही या गलत टैप करें';

  @override
  String get storyItIsTrue => 'यह सही है';

  @override
  String get storyItIsFalse => 'यह गलत है';

  @override
  String get storyTagPoll => 'आपकी राय';

  @override
  String get storyHintTapVote => 'वोट करने के लिए टैप करें';

  @override
  String get storyPollLocal => 'आपका वोट सिर्फ़ इसी डिवाइस पर रहता है';

  @override
  String get storyTagGuess => 'अंदाज़ा लगाएँ';

  @override
  String get storyHintDragLock => 'खींचें, फिर पक्का करें';

  @override
  String get storyYourGuess => 'आपका अंदाज़ा';

  @override
  String get storyLockInGuess => 'मेरा अंदाज़ा पक्का करें';

  @override
  String get storyLockIn => 'पक्का करें';

  @override
  String get storyRealNumber => 'असली संख्या';

  @override
  String get storySpotOn => 'एकदम सही!';

  @override
  String storyGuessOff(String amount) {
    return '$amount का अंतर';
  }

  @override
  String get storyTagFlipCard => 'पलटने वाला कार्ड';

  @override
  String get storyHintTapCard => 'कार्ड टैप करें';

  @override
  String storyCardFront(String text) {
    return 'कार्ड का सामने वाला हिस्सा: $text। पलटने के लिए टैप करें।';
  }

  @override
  String storyCardBack(String text) {
    return 'कार्ड का पिछला हिस्सा: $text। पलटने के लिए टैप करें।';
  }

  @override
  String get storyQuestion => 'सवाल';

  @override
  String get storyAnswer => 'जवाब';

  @override
  String get storyHintTapAnswerReveal => 'जवाब के लिए टैप करें';

  @override
  String get storyTagBeforeNow => 'पहले और अब';

  @override
  String get storyHintDragHandle => 'हैंडल खींचें';

  @override
  String storyVersus(String before, String after) {
    return '$before बनाम $after';
  }

  @override
  String get storyTagSideBySide => 'आमने-सामने';

  @override
  String get storyHintTapSide => 'किसी एक तरफ़ टैप करें';

  @override
  String get storyVs => 'बनाम';

  @override
  String get storyTagSurprise => 'सरप्राइज़';

  @override
  String get storyHintTapOpen => 'खोलने के लिए टैप करें';

  @override
  String storyClosedGift(String teaser) {
    return 'बंद तोहफ़ा: $teaser। खोलने के लिए टैप करें।';
  }

  @override
  String get storyTagRecap => 'सारांश';

  @override
  String get storyHintShowAll => 'सब देखने के लिए टैप करें';

  @override
  String get storyTagDidYouKnow => 'क्या आप जानते हैं?';

  @override
  String get storyHintTapMore => 'और जानने के लिए टैप करें';

  @override
  String get storyTagNextStep => 'अगला कदम';

  @override
  String get storyNextRead => 'पढ़ें';

  @override
  String get storyNextTry => 'आज़माएँ';

  @override
  String get storyNextAsk => 'पूछें';

  @override
  String get storyNextShare => 'शेयर करें';

  @override
  String get storyTagDialogue => 'शोधकर्ता बनाम संशयवादी';

  @override
  String get storyHintNextLine => 'अगली लाइन के लिए टैप करें';

  @override
  String get storyResearcher => 'शोधकर्ता';

  @override
  String get storySkeptic => 'संशयवादी';

  @override
  String get storyTagHeadline => 'सुर्ख़ी';

  @override
  String get storyTagTakeaway => 'मुख्य बात';

  @override
  String get storyTagHotTake => 'बेबाक दावा';

  @override
  String get storyHintVerdict => 'फ़ैसले के लिए टैप करें';

  @override
  String get storyVerdictSupported => 'पेपर इसकी पुष्टि करता है';

  @override
  String get storyVerdictUnsupported => 'पेपर इसकी पुष्टि नहीं करता';

  @override
  String get storyVerdictPartly => 'सिर्फ़ आंशिक पुष्टि होती है';

  @override
  String get storyTagCountdown => 'उलटी गिनती';

  @override
  String get storyHintSkip => 'छोड़ने के लिए टैप करें';

  @override
  String get storyTagBoom => 'धमाका!';

  @override
  String get storyHintBurst => 'फिर से धमाके के लिए टैप करें';

  @override
  String get explainKickerDefinition => 'परिभाषा';

  @override
  String explainForExample(String example) {
    return 'उदाहरण: $example';
  }

  @override
  String get explainKickerAnalogy => 'मिसाल';

  @override
  String get explainIsLike => 'जैसे';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing, $analogy की तरह है। $why';
  }

  @override
  String get explainKickerEli5 => 'आसान भाषा में';

  @override
  String explainQuoted(String text) {
    return '“$text”';
  }

  @override
  String get explainKickerTldr => 'संक्षेप में';

  @override
  String get explainKickerFaq => 'सवाल-जवाब';

  @override
  String get explainFaqQ => 'प्र';

  @override
  String get explainFaqA => 'उ';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'सवाल: $question जवाब: $answer';
  }

  @override
  String get explainKickerGlossary => 'शब्दावली';

  @override
  String get explainKickerMythFact => 'मिथक या तथ्य';

  @override
  String get explainMyth => 'मिथक';

  @override
  String get explainFact => 'तथ्य';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'मिथक: $myth। तथ्य: $fact';
  }

  @override
  String get explainKickerProsCons => 'फ़ायदे और नुकसान';

  @override
  String get explainPros => 'फ़ायदे';

  @override
  String get explainCons => 'नुकसान';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title। फ़ायदे: $pros। नुकसान: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'कारण और असर';

  @override
  String get explainCause => 'कारण';

  @override
  String get explainEffect => 'असर';

  @override
  String explainCauseLine(String text) {
    return 'कारण: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'असर: $text';
  }

  @override
  String get explainKickerMatrix => '2×2 ग्रिड';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'ऊर्ध्वाधर अक्ष: $y। क्षैतिज अक्ष: $x। चारों बॉक्स, पढ़ने के क्रम में: $cells।';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'हाइलाइट किया गया बॉक्स: $cell।';
  }

  @override
  String get explainKickerVenn => 'साझा हिस्सा';

  @override
  String explainVennOnly(String name) {
    return 'सिर्फ़ $name';
  }

  @override
  String get explainVennBoth => 'दोनों';

  @override
  String get explainKickerChecklist => 'चेकलिस्ट';

  @override
  String get explainDone => 'पूरा';

  @override
  String get explainToDo => 'बाकी';

  @override
  String get explainNotDone => 'पूरा नहीं';

  @override
  String get explainKickerFlowchart => 'फ़्लोचार्ट';

  @override
  String get explainYes => 'हाँ';

  @override
  String get explainNo => 'नहीं';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title। शुरुआत: $start। सवाल: $question हाँ: $yes। नहीं: $no';
  }

  @override
  String get explainKickerPipeline => 'प्रक्रिया';

  @override
  String explainStage(int number, String name) {
    return 'चरण $number, $name';
  }

  @override
  String get explainKickerLayers => 'परतें';

  @override
  String get explainLayersTop => 'ऊपर';

  @override
  String get explainLayersBase => 'आधार';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, ऊपर से आधार तक: $layers';
  }

  @override
  String get explainKickerTree => 'शाखा आरेख';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root की शाखाएँ: $branches';
  }

  @override
  String get explainKickerCycle => 'चक्र';

  @override
  String explainCycleBackTo(int first) {
    return 'फिर वापस चरण $first पर';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages, और फिर वापस $first पर';
  }

  @override
  String get explainKickerTimeline => 'समयरेखा';

  @override
  String get metaVenuePeerReviewed => 'सहकर्मी-समीक्षित जर्नल';

  @override
  String get metaVenuePreprint => 'प्रीप्रिंट, अभी सहकर्मी समीक्षा नहीं हुई';

  @override
  String get metaVenueConference => 'कॉन्फ़्रेंस पेपर';

  @override
  String get metaVenueThesis => 'शोध प्रबंध';

  @override
  String metaLinkLabel(String label) {
    return '$label, ब्राउज़र में खुलता है';
  }

  @override
  String get metaOpensInBrowser => 'आपके ब्राउज़र में खुलता है';

  @override
  String get metaDatasetPublic => 'सार्वजनिक: डाउनलोड करें';

  @override
  String get metaDatasetOnRequest => 'माँगने पर उपलब्ध';

  @override
  String get metaDatasetPrivate => 'सार्वजनिक नहीं';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'सीमा: $headline। $detail';
  }

  @override
  String get metaReproQuestion => 'क्या इसे दोहरा सकते हैं?';

  @override
  String get metaReproReleased => 'कोड जारी';

  @override
  String get metaReproPartial => 'आंशिक रूप से जारी';

  @override
  String get metaReproNotReleased => 'जारी नहीं';

  @override
  String metaEthicsSummary(String note) {
    return 'नैतिकता: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'पेपर $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'गिनती $unit में';
  }

  @override
  String chartAcross(String label) {
    return 'क्षैतिज अक्ष: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'मान $unit में';
  }

  @override
  String chartSparkStart(String value) {
    return 'शुरुआत $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'अभी $value';
  }

  @override
  String get chartHollowDot => 'खोखला बिंदु: बिना नाम वाला बिंदु';

  @override
  String chartRange(String value, String low, String high) {
    return '$value ($low से $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value ($low से $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'बढ़ा',
      'down': 'घटा',
      'other': 'कोई बदलाव नहीं',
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
      'up': '$last, $first से बढ़कर। रुझान: $trend',
      'down': '$last, $first से घटकर। रुझान: $trend',
      'other': '$last, $first से कोई बदलाव नहीं। रुझान: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$xLabel के सापेक्ष $yLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$min से $max के पैमाने पर $value';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent प्रतिशत $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '100 में से $filled $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': '$from से बढ़कर $to',
      'down': '$from से घटकर $to',
      'other': 'कोई बदलाव नहीं, $from से $to',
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
      'up': '$change बढ़ा, $from से $to',
      'down': '$change घटा, $from से $to',
      'other': 'कोई बदलाव नहीं: $from से $to',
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
      other: '$kind, $count हिस्से: $parts',
      one: '$kind, $count हिस्सा: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'जंतु कोशिका';

  @override
  String get sciCellBacterium => 'बैक्टीरिया';

  @override
  String get sciCellNeuron => 'न्यूरॉन';

  @override
  String get sciCellVirus => 'वायरस';

  @override
  String get sciCellGeneric => 'कोशिका';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पुर्ज़ों वाला सीरीज़ सर्किट: $parts',
      one: '$count पुर्ज़े वाला सीरीज़ सर्किट: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'रेज़िस्टर';

  @override
  String get sciPartCapacitor => 'कैपेसिटर';

  @override
  String get sciPartInductor => 'इंडक्टर';

  @override
  String get sciPartBattery => 'बैटरी';

  @override
  String get sciPartLed => 'एलईडी';

  @override
  String get sciPartSwitch => 'स्विच';

  @override
  String get sciPartGround => 'अर्थिंग';

  @override
  String get sciPartOpamp => 'ऑप-एम्प';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$xLabel के सापेक्ष $yLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$xLabel के सापेक्ष $yLabel, क्षेत्र: $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker $region में है';
  }

  @override
  String sciMean(String value) {
    return 'औसत $value';
  }

  @override
  String sciSpread(String value) {
    return 'फैलाव $value';
  }

  @override
  String sciDistNormal(String label) {
    return '$label का सामान्य वितरण';
  }

  @override
  String sciDistSkewedRight(String label) {
    return '$label का दाईं ओर झुका वितरण';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return '$label का बाईं ओर झुका वितरण';
  }

  @override
  String sciDistBimodal(String label) {
    return '$label का द्विशिखरी वितरण';
  }

  @override
  String sciDistUniform(String label) {
    return '$label का एकसमान वितरण';
  }

  @override
  String sciDistHeavyTail(String label) {
    return '$label का भारी पूँछ वाला वितरण';
  }

  @override
  String sciDistOther(String label) {
    return '$label का वितरण';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol यानी $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'त्रिभुज';

  @override
  String get sciShapeRectangle => 'आयत';

  @override
  String get sciShapeCircle => 'वृत्त';

  @override
  String get sciShapePentagon => 'पंचभुज';

  @override
  String get sciShapeHexagon => 'षट्भुज';

  @override
  String get sciShapeCube => 'घन';

  @override
  String sciMagnitudeSummary(String items) {
    return 'लॉग स्केल पर: $items';
  }

  @override
  String get sciLogScaleNote => 'लॉग स्केल: हर निशान ×10';

  @override
  String get sciRegionNorthAmerica => 'उत्तरी अमेरिका';

  @override
  String get sciRegionSouthAmerica => 'दक्षिणी अमेरिका';

  @override
  String get sciRegionEurope => 'यूरोप';

  @override
  String get sciRegionAfrica => 'अफ़्रीका';

  @override
  String get sciRegionAsia => 'एशिया';

  @override
  String get sciRegionOceania => 'ओशिनिया';

  @override
  String get sciRegionWorld => 'दुनिया भर में';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जगहें: $places',
      one: '$count जगह: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return '$rows × $cols मैट्रिक्स: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'पंक्ति $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परमाणु, शृंखला में: $atoms',
      one: '$count परमाणु, शृंखला में: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परमाणु, वलय में: $atoms',
      one: '$count परमाणु, वलय में: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परमाणु, तारे के आकार में: $atoms',
      one: '$count परमाणु, तारे के आकार में: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परमाणु: $atoms',
      one: '$count परमाणु: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नोड: $names',
      one: '$count नोड: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कड़ियाँ: $links',
      one: '$count कड़ी: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA से $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count परतें: $layers',
      one: '$count परत: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center, जिसकी कक्षा में $count पिंड हैं: $bodies',
      one: '$center, जिसकी कक्षा में $count पिंड है: $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount यानी $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field: $label';
  }

  @override
  String sciStrength(String value) {
    return 'तीव्रता $value';
  }

  @override
  String get sciFieldRotation => 'घूर्णन क्षेत्र';

  @override
  String get sciFieldSource => 'स्रोत क्षेत्र';

  @override
  String get sciFieldSink => 'सिंक क्षेत्र';

  @override
  String get sciFieldSaddle => 'सैडल क्षेत्र';

  @override
  String get sciFieldShear => 'अपरूपण क्षेत्र';

  @override
  String get sciFieldUniform => 'एकसमान क्षेत्र';

  @override
  String get sciFieldOther => 'सदिश क्षेत्र';

  @override
  String sciFrequency(String value) {
    return 'आवृत्ति $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'आयाम $value';
  }

  @override
  String get sciWaveSine => 'साइन तरंग';

  @override
  String get sciWaveSquare => 'वर्ग तरंग';

  @override
  String get sciWaveSawtooth => 'सॉटूथ तरंग';

  @override
  String get sciWavePulse => 'पल्स तरंग';

  @override
  String get sciWaveDecay => 'क्षीण होती तरंग';

  @override
  String get sciWaveChirp => 'चर्प तरंग';

  @override
  String get sciWaveOther => 'तरंग';

  @override
  String get navHome => 'होम';

  @override
  String get filterTopics => 'विषय से छाँटें';

  @override
  String filterTopicsOn(String name) {
    return 'विषय से छाँटें, अभी: $name';
  }
}
