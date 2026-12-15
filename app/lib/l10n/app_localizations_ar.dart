// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get feedHot => 'الرائج';

  @override
  String get feedHotSubtitle => 'الرائج على alphaXiv';

  @override
  String get feedTrending => 'المتداول';

  @override
  String get feedTrendingSubtitle => 'الأعلى تصويتًا على Hugging Face';

  @override
  String get feedNew => 'الجديد';

  @override
  String get feedNewSubtitle => 'نُشرت هذا الأسبوع';

  @override
  String get feedForYou => 'لك';

  @override
  String get feedForYouSubtitle => 'مختارة بناءً على إعجاباتك';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'كل مقاطع $archive، الأحدث أولًا';
  }

  @override
  String feedTabLabel(String title, String subtitle) {
    return '$title، $subtitle';
  }

  @override
  String feedTabTooltip(String title, String subtitle) {
    return '$title: $subtitle';
  }

  @override
  String get trackAll => 'الكل';

  @override
  String get trackAi => 'الذكاء الاصطناعي';

  @override
  String get trackSecurity => 'الأمن';

  @override
  String get trackCloud => 'السحابة';

  @override
  String get trackApps => 'التطبيقات والبرمجيات';

  @override
  String get trackRobotics => 'الروبوتات';

  @override
  String get trackScience => 'العلوم';

  @override
  String get archiveAll => 'كل المجالات';

  @override
  String get archiveCs => 'علوم الحاسوب';

  @override
  String get archiveMath => 'الرياضيات';

  @override
  String get archivePhysics => 'الفيزياء';

  @override
  String get archiveQBio => 'الأحياء الكمّية';

  @override
  String get archiveQFin => 'التمويل الكمّي';

  @override
  String get archiveStat => 'الإحصاء';

  @override
  String get archiveEess => 'الهندسة الكهربائية وعلوم الأنظمة';

  @override
  String get archiveEcon => 'الاقتصاد';

  @override
  String get youSignIn => 'أنت (تسجيل الدخول)';

  @override
  String youSignedInAs(String name) {
    return 'أنت، تم تسجيل الدخول باسم $name';
  }

  @override
  String get savedReels => 'المقاطع المحفوظة';

  @override
  String get offlineDemo => 'وضع تجريبي دون اتصال — تُعرض مقاطع نموذجية';

  @override
  String get loadingReels => 'جارٍ تحميل المقاطع';

  @override
  String get loadFailed => 'تعذّر تحميل المقاطع. تحقّق من اتصالك.';

  @override
  String get noReels => 'لا توجد مقاطع هنا بعد.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get retryLoadingReels => 'إعادة محاولة تحميل المقاطع';

  @override
  String get cancel => 'إلغاء';

  @override
  String get remove => 'إزالة';

  @override
  String removeInterestTitle(String title) {
    return 'إزالة $title؟';
  }

  @override
  String get removeInterestBody => 'يمكنك اختياره مجددًا من رابطه.';

  @override
  String removeInterestTooltip(String title) {
    return 'إزالة $title';
  }

  @override
  String get pushPromptTitle => 'هل تريد أبرز ورقة بحثية كل يوم؟';

  @override
  String get pushPromptBody =>
      'يمكن لـ PaperReels أن يرسل إشعارًا واحدًا يوميًا بأبرز ورقة بحثية. سيطلب منك هاتفك الإذن بعد ذلك، ويمكنك إيقافه في أي وقت من إعدادات النظام.';

  @override
  String get notNow => 'ليس الآن';

  @override
  String get pushTurnOn => 'تفعيل';

  @override
  String get pushTurnOnTooltip => 'تفعيل الإشعار اليومي';

  @override
  String get backToFeed => 'العودة إلى المقاطع';

  @override
  String get savedTitle => 'المحفوظات';

  @override
  String get savedEmpty =>
      'لا شيء محفوظ بعد.\nاضغط على رمز الحفظ في أي مقطع ليبقى هنا.';

  @override
  String openReel(String title) {
    return 'فتح المقطع: $title';
  }

  @override
  String get backToSaved => 'العودة إلى المقاطع المحفوظة';

  @override
  String get linkCopied => 'تم نسخ الرابط';

  @override
  String reelSemantics(String title, String authors) {
    return 'ورقة بحثية: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors و$count آخرون',
      two: '$authors وآخران',
      one: '$authors وآخر',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'المشهد التالي';

  @override
  String get previousScene => 'المشهد السابق';

  @override
  String get play => 'تشغيل';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get paused => 'متوقف مؤقتًا';

  @override
  String sceneOf(int current, int total) {
    return 'المشهد $current من $total';
  }

  @override
  String hotRank(int rank) {
    return 'رقم $rank على alphaXiv';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صوت',
      many: '$count صوتًا',
      few: '$count أصوات',
      two: 'صوتان',
      one: 'صوت واحد',
      zero: 'لا أصوات',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'الصوت مفعّل';

  @override
  String get voiceOff => 'الصوت مغلق';

  @override
  String noticeLabel(String notice) {
    return 'ملاحظة: $notice';
  }

  @override
  String get save => 'حفظ';

  @override
  String get unsave => 'إلغاء الحفظ';

  @override
  String get share => 'مشاركة';

  @override
  String get like => 'إعجاب';

  @override
  String get unlike => 'إلغاء الإعجاب';

  @override
  String readOn(String source) {
    return 'اقرأ على $source';
  }

  @override
  String get sourcePaper => 'الورقة';

  @override
  String get discussOnAlphaxiv => 'ناقش على alphaXiv';

  @override
  String get endOfReel => 'انتهى المقطع. اسحب للأعلى للورقة التالية';

  @override
  String get swipeUp => 'اسحب للأعلى للورقة التالية';

  @override
  String get reelInEnglish => 'معروض بالإنجليزية';

  @override
  String get signInTitle => 'تسجيل الدخول إلى PaperReels';

  @override
  String get signInIntro =>
      'اختياري، فكل شيء يعمل دون حساب. يضيف تسجيل الدخول مزامنة الأوراق المحفوظة، وإعجابات تُشكّل تبويب «لك»، وإشعارًا يوميًا بأبرز ورقة بحثية.';

  @override
  String get checkingSignIn => 'جارٍ التحقق من خيارات تسجيل الدخول';

  @override
  String get signInNotReady =>
      'تسجيل الدخول قيد الإعداد. تبقى إعجاباتك وأوراقك المحفوظة على هذا الجهاز حاليًا.';

  @override
  String get continueWithApple => 'المتابعة باستخدام Apple';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get continueWithEmail => 'المتابعة بالبريد الإلكتروني';

  @override
  String get emailAddress => 'البريد الإلكتروني';

  @override
  String get sendCode => 'أرسل لي رمزًا';

  @override
  String get enterValidEmail => 'أدخل بريدًا إلكترونيًا صحيحًا.';

  @override
  String codeSent(String email) {
    return 'أرسلنا رمزًا من 6 أرقام إلى $email.';
  }

  @override
  String get codeLabel => 'رمز من 6 أرقام';

  @override
  String get verifyAndSignIn => 'التحقق وتسجيل الدخول';

  @override
  String get enterCode => 'أدخل الرمز المكوّن من 6 أرقام.';

  @override
  String get otherSignInOptions => 'خيارات أخرى لتسجيل الدخول';

  @override
  String get otherOptions => 'خيارات أخرى';

  @override
  String errorLine(String message) {
    return 'خطأ: $message';
  }

  @override
  String get errorBadCode => 'الرمز غير صحيح. تحقّق منه وحاول مجددًا.';

  @override
  String get errorTooManyTries => 'محاولات كثيرة جدًا. اطلب رمزًا جديدًا.';

  @override
  String get errorNetwork => 'لا يوجد اتصال. تحقّق من الإنترنت وحاول مجددًا.';

  @override
  String get errorMailNotConfigured =>
      'تسجيل الدخول بالبريد الإلكتروني غير متاح حاليًا.';

  @override
  String get errorGeneric => 'حدث خطأ ما. يُرجى المحاولة مجددًا.';

  @override
  String get youTitle => 'أنت';

  @override
  String signedInAs(String name) {
    return 'تم تسجيل الدخول باسم $name';
  }

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountTitle => 'هل تريد حذف حسابك؟';

  @override
  String get deleteAccountBody =>
      'سيؤدي هذا إلى إزالة حسابك وأوراقك المحفوظة المتزامنة وإعجاباتك وإعدادات الإشعارات من خوادمنا.';

  @override
  String get continueLabel => 'متابعة';

  @override
  String get deleteForeverTitle => 'لا يمكن التراجع عن هذا';

  @override
  String get deleteForeverBody =>
      'سيُحذف حسابك وبياناته نهائيًا. هل تريد حذفه الآن؟';

  @override
  String get deleteForever => 'حذف نهائي';

  @override
  String get language => 'اللغة';

  @override
  String languageRowLabel(String name) {
    return 'اللغة: $name';
  }

  @override
  String get welcomePickedForYou => 'مختارات لك';

  @override
  String welcomePickedFor(String audience) {
    return 'مختارات تهمّ $audience';
  }

  @override
  String get welcomeDefaultHeadline => 'أحدث الأبحاث في مقاطع مدتها 30 ثانية.';

  @override
  String get welcomeChangeAnytime => 'يمكنك تغيير ذلك في أي وقت.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'إزالة $title من تبويباتي';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'الإبقاء على $title';
  }

  @override
  String get gotIt => 'حسنًا';

  @override
  String get getAppText => 'تجربة PaperReels أفضل في التطبيق';

  @override
  String get getApp => 'نزّل التطبيق';

  @override
  String get dismiss => 'إغلاق';

  @override
  String get updateTitle => 'تحديث PaperReels';

  @override
  String get updateDefaultMessage => 'يتوفر إصدار أحدث من PaperReels.';

  @override
  String updateBanner(String message) {
    return 'يتوفر تحديث. $message';
  }

  @override
  String get dismissUpdate => 'إغلاق إشعار التحديث';

  @override
  String get updateReload => 'إعادة التحميل';

  @override
  String get updateOpenStore => 'فتح المتجر';

  @override
  String coreLabelled(String label, String text) {
    return '$label: $text';
  }

  @override
  String coreTitleThenText(String title, String text) {
    return '$title. $text';
  }

  @override
  String get coreListSeparator => '، ';

  @override
  String coreQuoted(String text) {
    return '«$text»';
  }

  @override
  String get coreOpenQuote => '«';

  @override
  String get coreWhyKicker => 'لماذا يهمّ هذا';

  @override
  String coreWhySummary(String text) {
    return 'لماذا يهمّ هذا: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'اقتباس: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'اقتباس: $text — $by';
  }

  @override
  String get coreBefore => 'قبل';

  @override
  String get coreAfter => 'بعد';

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
  String get storyTagQuiz => 'اختبار';

  @override
  String get storyHintTapAnswer => 'اختر إجابة';

  @override
  String get storyQuizTheAnswer => 'الإجابة';

  @override
  String get storyQuizCorrect => 'صحيح';

  @override
  String get storyQuizNotQuite => 'ليس تمامًا';

  @override
  String get storyOptionCorrect => 'صحيحة';

  @override
  String get storyOptionWrong => 'خاطئة';

  @override
  String get storyOptionPicked => 'اختيارك';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text، $state';
  }

  @override
  String get storyTrue => 'صح';

  @override
  String get storyFalse => 'خطأ';

  @override
  String get storyTagTrueFalse => 'صح أم خطأ؟';

  @override
  String get storyHintTapTrueFalse => 'اختر صح أو خطأ';

  @override
  String get storyItIsTrue => 'العبارة صحيحة';

  @override
  String get storyItIsFalse => 'العبارة خاطئة';

  @override
  String get storyTagPoll => 'رأيك';

  @override
  String get storyHintTapVote => 'اضغط للتصويت';

  @override
  String get storyPollLocal => 'يبقى صوتك على هذا الجهاز';

  @override
  String get storyTagGuess => 'خمّن الرقم';

  @override
  String get storyHintDragLock => 'اسحب ثم ثبّت';

  @override
  String get storyYourGuess => 'تخمينك';

  @override
  String get storyLockInGuess => 'تثبيت تخميني';

  @override
  String get storyLockIn => 'تثبيت';

  @override
  String get storyRealNumber => 'الرقم الفعلي';

  @override
  String get storySpotOn => 'في الصميم!';

  @override
  String storyGuessOff(String amount) {
    return 'بفارق $amount';
  }

  @override
  String get storyTagFlipCard => 'اقلب البطاقة';

  @override
  String get storyHintTapCard => 'اضغط على البطاقة';

  @override
  String storyCardFront(String text) {
    return 'وجه البطاقة: $text. اضغط لقلبها.';
  }

  @override
  String storyCardBack(String text) {
    return 'ظهر البطاقة: $text. اضغط لقلبها.';
  }

  @override
  String get storyQuestion => 'السؤال';

  @override
  String get storyAnswer => 'الإجابة';

  @override
  String get storyHintTapAnswerReveal => 'اضغط لرؤية الإجابة';

  @override
  String get storyTagBeforeNow => 'سابقًا والآن';

  @override
  String get storyHintDragHandle => 'اسحب المقبض';

  @override
  String storyVersus(String before, String after) {
    return '$before مقابل $after';
  }

  @override
  String get storyTagSideBySide => 'جنبًا إلى جنب';

  @override
  String get storyHintTapSide => 'اضغط على جانب للتركيز عليه';

  @override
  String get storyVs => 'ضد';

  @override
  String get storyTagSurprise => 'مفاجأة';

  @override
  String get storyHintTapOpen => 'اضغط للفتح';

  @override
  String storyClosedGift(String teaser) {
    return 'هدية مغلقة: $teaser. اضغط لفتحها.';
  }

  @override
  String get storyTagRecap => 'ملخّص';

  @override
  String get storyHintShowAll => 'اضغط لعرض الكل';

  @override
  String get storyTagDidYouKnow => 'هل تعلم؟';

  @override
  String get storyHintTapMore => 'اضغط للمزيد';

  @override
  String get storyTagNextStep => 'الخطوة التالية';

  @override
  String get storyNextRead => 'اقرأ';

  @override
  String get storyNextTry => 'جرّب';

  @override
  String get storyNextAsk => 'اسأل';

  @override
  String get storyNextShare => 'شارك';

  @override
  String get storyTagDialogue => 'الباحث والمشكّك';

  @override
  String get storyHintNextLine => 'اضغط للعبارة التالية';

  @override
  String get storyResearcher => 'الباحث';

  @override
  String get storySkeptic => 'المشكّك';

  @override
  String get storyTagHeadline => 'عنوان رئيسي';

  @override
  String get storyTagTakeaway => 'الفكرة الأهم';

  @override
  String get storyTagHotTake => 'رأي جريء';

  @override
  String get storyHintVerdict => 'اضغط لمعرفة الحكم';

  @override
  String get storyVerdictSupported => 'الورقة تؤيد ذلك';

  @override
  String get storyVerdictUnsupported => 'الورقة لا تؤيد ذلك';

  @override
  String get storyVerdictPartly => 'الورقة تؤيده جزئيًا فقط';

  @override
  String get storyTagCountdown => 'العدّ التنازلي';

  @override
  String get storyHintSkip => 'اضغط للتخطي';

  @override
  String get storyTagBoom => 'واو!';

  @override
  String get storyHintBurst => 'اضغط لإطلاقها مجددًا';

  @override
  String get explainKickerDefinition => 'تعريف';

  @override
  String explainForExample(String example) {
    return 'مثال: $example';
  }

  @override
  String get explainKickerAnalogy => 'تشبيه';

  @override
  String get explainIsLike => 'يشبه';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing يشبه $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'بأبسط العبارات';

  @override
  String explainQuoted(String text) {
    return '«$text»';
  }

  @override
  String get explainKickerTldr => 'باختصار';

  @override
  String get explainKickerFaq => 'سؤال وجواب';

  @override
  String get explainFaqQ => 'س';

  @override
  String get explainFaqA => 'ج';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'السؤال: $question الإجابة: $answer';
  }

  @override
  String get explainKickerGlossary => 'مسرد المصطلحات';

  @override
  String get explainKickerMythFact => 'خرافة أم حقيقة';

  @override
  String get explainMyth => 'خرافة';

  @override
  String get explainFact => 'حقيقة';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'الخرافة: $myth. الحقيقة: $fact';
  }

  @override
  String get explainKickerProsCons => 'المزايا والعيوب';

  @override
  String get explainPros => 'المزايا';

  @override
  String get explainCons => 'العيوب';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. المزايا: $pros. العيوب: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'السبب والنتيجة';

  @override
  String get explainCause => 'السبب';

  @override
  String get explainEffect => 'النتيجة';

  @override
  String explainCauseLine(String text) {
    return 'السبب: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'النتيجة: $text';
  }

  @override
  String get explainKickerMatrix => 'مصفوفة رباعية';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'المحور الرأسي: $y. المحور الأفقي: $x. المربعات الأربعة بترتيب القراءة: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'المربع المميّز: $cell.';
  }

  @override
  String get explainKickerVenn => 'القاسم المشترك';

  @override
  String explainVennOnly(String name) {
    return '$name فقط';
  }

  @override
  String get explainVennBoth => 'كلاهما';

  @override
  String get explainKickerChecklist => 'قائمة التحقق';

  @override
  String get explainDone => 'تم';

  @override
  String get explainToDo => 'للتنفيذ';

  @override
  String get explainNotDone => 'لم يتم';

  @override
  String get explainKickerFlowchart => 'مخطط انسيابي';

  @override
  String get explainYes => 'نعم';

  @override
  String get explainNo => 'لا';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title. البداية: $start. السؤال: $question نعم: $yes. لا: $no';
  }

  @override
  String get explainKickerPipeline => 'مسار العمل';

  @override
  String explainStage(int number, String name) {
    return 'المرحلة $number، $name';
  }

  @override
  String get explainKickerLayers => 'الطبقات';

  @override
  String get explainLayersTop => 'الأعلى';

  @override
  String get explainLayersBase => 'القاعدة';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title، من الأعلى إلى القاعدة: $layers';
  }

  @override
  String get explainKickerTree => 'شجرة';

  @override
  String explainTreeSummary(String root, String branches) {
    return 'فروع $root: $branches';
  }

  @override
  String get explainKickerCycle => 'دورة';

  @override
  String explainCycleBackTo(int first) {
    return 'ثم العودة إلى $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages، ثم العودة إلى $first';
  }

  @override
  String get explainKickerTimeline => 'خط زمني';

  @override
  String get metaVenuePeerReviewed => 'مجلة محكّمة';

  @override
  String get metaVenuePreprint => 'نسخة أولية لم تخضع لمراجعة الأقران بعد';

  @override
  String get metaVenueConference => 'ورقة مؤتمر';

  @override
  String get metaVenueThesis => 'أطروحة جامعية';

  @override
  String metaLinkLabel(String label) {
    return '$label، رابط يُفتح في المتصفح';
  }

  @override
  String get metaOpensInBrowser => 'يُفتح في متصفحك';

  @override
  String get metaDatasetPublic => 'متاحة للجميع للتنزيل';

  @override
  String get metaDatasetOnRequest => 'متاحة عند الطلب';

  @override
  String get metaDatasetPrivate => 'غير متاحة للعموم';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'من القيود: $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'هل يمكن إعادة التجربة؟';

  @override
  String get metaReproReleased => 'الشيفرة منشورة';

  @override
  String get metaReproPartial => 'منشورة جزئيًا';

  @override
  String get metaReproNotReleased => 'غير منشورة';

  @override
  String metaEthicsSummary(String note) {
    return 'الأخلاقيات: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'الورقة $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'الأعداد بوحدة $unit';
  }

  @override
  String chartAcross(String label) {
    return 'المحور الأفقي: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'القيم بوحدة $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'البداية $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'الآن $value';
  }

  @override
  String get chartHollowDot => 'النقطة المفرّغة: نقطة بلا اسم';

  @override
  String chartRange(String value, String low, String high) {
    return '$value (من $low إلى $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value (من $low إلى $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'ارتفاع',
      'down': 'انخفاض',
      'other': 'دون تغيير',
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
      'up': '$last، بارتفاع عن $first. الاتجاه: $trend',
      'down': '$last، بانخفاض عن $first. الاتجاه: $trend',
      'other': '$last، دون تغيير عن $first. الاتجاه: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel مقابل $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value على مقياس من $min إلى $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent بالمئة $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled من كل 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'ارتفاع من $from إلى $to',
      'down': 'انخفاض من $from إلى $to',
      'other': 'دون تغيير من $from إلى $to',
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
      'up': 'ارتفاع بمقدار $change، من $from إلى $to',
      'down': 'انخفاض بمقدار $change، من $from إلى $to',
      'other': 'دون تغيير: من $from إلى $to',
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
      other: '$kind، $count جزء: $parts',
      many: '$kind، $count جزءًا: $parts',
      few: '$kind، $count أجزاء: $parts',
      two: '$kind، جزآن: $parts',
      one: '$kind، جزء واحد: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'خلية حيوانية';

  @override
  String get sciCellBacterium => 'بكتيريا';

  @override
  String get sciCellNeuron => 'خلية عصبية';

  @override
  String get sciCellVirus => 'فيروس';

  @override
  String get sciCellGeneric => 'خلية';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'دائرة توالٍ من $count جزء: $parts',
      many: 'دائرة توالٍ من $count جزءًا: $parts',
      few: 'دائرة توالٍ من $count أجزاء: $parts',
      two: 'دائرة توالٍ من جزأين: $parts',
      one: 'دائرة توالٍ من جزء واحد: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'مقاومة';

  @override
  String get sciPartCapacitor => 'مكثّف';

  @override
  String get sciPartInductor => 'ملف حثّي';

  @override
  String get sciPartBattery => 'بطارية';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'مفتاح';

  @override
  String get sciPartGround => 'تأريض';

  @override
  String get sciPartOpamp => 'مضخّم عمليات';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel مقابل $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel مقابل $xLabel، المناطق: $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker ضمن $region';
  }

  @override
  String sciMean(String value) {
    return 'المتوسط $value';
  }

  @override
  String sciSpread(String value) {
    return 'التشتت $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'توزيع $label: طبيعي';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'توزيع $label: ملتوٍ نحو اليمين';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'توزيع $label: ملتوٍ نحو اليسار';
  }

  @override
  String sciDistBimodal(String label) {
    return 'توزيع $label: ثنائي المنوال';
  }

  @override
  String sciDistUniform(String label) {
    return 'توزيع $label: منتظم';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'توزيع $label: ثقيل الذيل';
  }

  @override
  String sciDistOther(String label) {
    return 'توزيع $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol يعني $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'مثلث';

  @override
  String get sciShapeRectangle => 'مستطيل';

  @override
  String get sciShapeCircle => 'دائرة';

  @override
  String get sciShapePentagon => 'مخمّس';

  @override
  String get sciShapeHexagon => 'مسدّس';

  @override
  String get sciShapeCube => 'مكعّب';

  @override
  String sciMagnitudeSummary(String items) {
    return 'على مقياس لوغاريتمي: $items';
  }

  @override
  String get sciLogScaleNote => 'مقياس لوغاريتمي: كل علامة ×10';

  @override
  String get sciRegionNorthAmerica => 'أمريكا الشمالية';

  @override
  String get sciRegionSouthAmerica => 'أمريكا الجنوبية';

  @override
  String get sciRegionEurope => 'أوروبا';

  @override
  String get sciRegionAfrica => 'أفريقيا';

  @override
  String get sciRegionAsia => 'آسيا';

  @override
  String get sciRegionOceania => 'أوقيانوسيا';

  @override
  String get sciRegionWorld => 'حول العالم';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مكان: $places',
      many: '$count مكانًا: $places',
      few: '$count أماكن: $places',
      two: 'مكانان: $places',
      one: 'مكان واحد: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return 'مصفوفة $rows×$cols: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'الصف $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذرّة في سلسلة: $atoms',
      many: '$count ذرّةً في سلسلة: $atoms',
      few: '$count ذرّات في سلسلة: $atoms',
      two: 'ذرّتان في سلسلة: $atoms',
      one: 'ذرة واحدة في سلسلة: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذرّة في حلقة: $atoms',
      many: '$count ذرّةً في حلقة: $atoms',
      few: '$count ذرّات في حلقة: $atoms',
      two: 'ذرّتان في حلقة: $atoms',
      one: 'ذرة واحدة في حلقة: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذرّة على شكل نجمة: $atoms',
      many: '$count ذرّةً على شكل نجمة: $atoms',
      few: '$count ذرّات على شكل نجمة: $atoms',
      two: 'ذرّتان على شكل نجمة: $atoms',
      one: 'ذرة واحدة على شكل نجمة: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ذرّة: $atoms',
      many: '$count ذرّةً: $atoms',
      few: '$count ذرّات: $atoms',
      two: 'ذرّتان: $atoms',
      one: 'ذرة واحدة: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عقدة: $names',
      many: '$count عقدةً: $names',
      few: '$count عُقد: $names',
      two: 'عقدتان: $names',
      one: 'عقدة واحدة: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رابط: $links',
      many: '$count رابطًا: $links',
      few: '$count روابط: $links',
      two: 'رابطان: $links',
      one: 'رابط واحد: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return 'من $nodeA إلى $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طبقة: $layers',
      many: '$count طبقةً: $layers',
      few: '$count طبقات: $layers',
      two: 'طبقتان: $layers',
      one: 'طبقة واحدة: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center، مع $count جرم في المدار: $bodies',
      many: '$center، مع $count جرمًا في المدار: $bodies',
      few: '$center، مع $count أجرام في المدار: $bodies',
      two: '$center، مع جرمين في المدار: $bodies',
      one: '$center، مع جرم واحد في المدار: $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount يعادل $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field: $label';
  }

  @override
  String sciStrength(String value) {
    return 'الشدة $value';
  }

  @override
  String get sciFieldRotation => 'مجال دوراني';

  @override
  String get sciFieldSource => 'مجال منبع';

  @override
  String get sciFieldSink => 'مجال مصبّ';

  @override
  String get sciFieldSaddle => 'مجال سرجي';

  @override
  String get sciFieldShear => 'مجال قصّ';

  @override
  String get sciFieldUniform => 'مجال منتظم';

  @override
  String get sciFieldOther => 'مجال متجهي';

  @override
  String sciFrequency(String value) {
    return 'التردد $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'السعة $value';
  }

  @override
  String get sciWaveSine => 'موجة جيبية';

  @override
  String get sciWaveSquare => 'موجة مربعة';

  @override
  String get sciWaveSawtooth => 'موجة سن المنشار';

  @override
  String get sciWavePulse => 'موجة نبضية';

  @override
  String get sciWaveDecay => 'موجة متخامدة';

  @override
  String get sciWaveChirp => 'موجة متزايدة التردد';

  @override
  String get sciWaveOther => 'موجة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get filterTopics => 'تصفية حسب الموضوع';

  @override
  String filterTopicsOn(String name) {
    return 'تصفية حسب الموضوع، الآن: $name';
  }
}
