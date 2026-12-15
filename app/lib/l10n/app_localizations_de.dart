// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get feedHot => 'Beliebt';

  @override
  String get feedHotSubtitle => 'Beliebt auf alphaXiv';

  @override
  String get feedTrending => 'Trends';

  @override
  String get feedTrendingSubtitle => 'Upvotes auf Hugging Face';

  @override
  String get feedNew => 'Neu';

  @override
  String get feedNewSubtitle => 'Diese Woche eingereicht';

  @override
  String get feedForYou => 'Für dich';

  @override
  String get feedForYouSubtitle => 'Ausgewählt nach deinen Likes';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'Alle Reels zu $archive, neueste zuerst';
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
  String get trackAll => 'Alle';

  @override
  String get trackAi => 'KI';

  @override
  String get trackSecurity => 'Sicherheit';

  @override
  String get trackCloud => 'Cloud';

  @override
  String get trackApps => 'Apps & Software';

  @override
  String get trackRobotics => 'Robotik';

  @override
  String get trackScience => 'Wissenschaft';

  @override
  String get archiveAll => 'Alle Themen';

  @override
  String get archiveCs => 'Informatik';

  @override
  String get archiveMath => 'Mathematik';

  @override
  String get archivePhysics => 'Physik';

  @override
  String get archiveQBio => 'Quantitative Biologie';

  @override
  String get archiveQFin => 'Finanzmathematik';

  @override
  String get archiveStat => 'Statistik';

  @override
  String get archiveEess => 'Elektrotechnik und Systemwissenschaft';

  @override
  String get archiveEcon => 'Wirtschaft';

  @override
  String get youSignIn => 'Du (anmelden)';

  @override
  String youSignedInAs(String name) {
    return 'Du, angemeldet als $name';
  }

  @override
  String get savedReels => 'Gespeicherte Reels';

  @override
  String get offlineDemo => 'Offline-Demo – Beispiel-Reels';

  @override
  String get loadingReels => 'Reels werden geladen';

  @override
  String get loadFailed =>
      'Reels konnten nicht geladen werden. Prüfe deine Verbindung.';

  @override
  String get noReels => 'Hier gibt es noch keine Reels.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get retryLoadingReels => 'Reels erneut laden';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get remove => 'Entfernen';

  @override
  String removeInterestTitle(String title) {
    return '$title entfernen?';
  }

  @override
  String get removeInterestBody =>
      'Du kannst es über seinen Link wieder auswählen.';

  @override
  String removeInterestTooltip(String title) {
    return '$title entfernen';
  }

  @override
  String get pushPromptTitle => 'Täglich das Top-Paper bekommen?';

  @override
  String get pushPromptBody =>
      'PaperReels kann dir einmal am Tag eine Benachrichtigung mit dem Top-Paper senden. Dein Handy fragt gleich nach der Erlaubnis. Du kannst sie jederzeit in den Systemeinstellungen ausschalten.';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String get pushTurnOn => 'Aktivieren';

  @override
  String get pushTurnOnTooltip => 'Tägliche Benachrichtigung aktivieren';

  @override
  String get backToFeed => 'Zurück zum Feed';

  @override
  String get savedTitle => 'Gespeichert';

  @override
  String get savedEmpty =>
      'Noch nichts gespeichert.\nTippe bei einem Reel auf das Lesezeichen, um es hier zu behalten.';

  @override
  String openReel(String title) {
    return 'Reel öffnen: $title';
  }

  @override
  String get backToSaved => 'Zurück zu den gespeicherten Reels';

  @override
  String get linkCopied => 'Link kopiert';

  @override
  String reelSemantics(String title, String authors) {
    return 'Paper: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count weitere',
      one: '$authors +$count weitere',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Nächste Szene';

  @override
  String get previousScene => 'Vorherige Szene';

  @override
  String get play => 'Abspielen';

  @override
  String get pause => 'Pause';

  @override
  String get paused => 'Pausiert';

  @override
  String sceneOf(int current, int total) {
    return 'Szene $current von $total';
  }

  @override
  String hotRank(int rank) {
    return '#$rank auf alphaXiv';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Upvotes',
      one: '$count Upvote',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'Stimme an';

  @override
  String get voiceOff => 'Stimme aus';

  @override
  String noticeLabel(String notice) {
    return 'Hinweis: $notice';
  }

  @override
  String get save => 'Speichern';

  @override
  String get unsave => 'Aus Gespeichertem entfernen';

  @override
  String get share => 'Teilen';

  @override
  String get like => 'Gefällt mir';

  @override
  String get unlike => 'Gefällt mir nicht mehr';

  @override
  String readOn(String source) {
    return 'Auf $source lesen';
  }

  @override
  String get sourcePaper => 'Paper';

  @override
  String get discussOnAlphaxiv => 'Auf alphaXiv diskutieren';

  @override
  String get endOfReel =>
      'Ende des Reels. Wische nach oben für das nächste Paper';

  @override
  String get swipeUp => 'Nach oben wischen für das nächste Paper';

  @override
  String get reelInEnglish => 'Auf Englisch angezeigt';

  @override
  String get signInTitle => 'Bei PaperReels anmelden';

  @override
  String get signInIntro =>
      'Optional. Alles funktioniert auch ohne Konto. Mit Anmeldung bekommst du synchronisierte gespeicherte Paper, Likes, die „Für dich“ prägen, und täglich eine Benachrichtigung mit dem Top-Paper.';

  @override
  String get checkingSignIn => 'Anmeldeoptionen werden geprüft';

  @override
  String get signInNotReady =>
      'Die Anmeldung wird gerade eingerichtet. Deine Likes und gespeicherten Paper bleiben vorerst auf diesem Gerät.';

  @override
  String get continueWithApple => 'Weiter mit Apple';

  @override
  String get continueWithGoogle => 'Weiter mit Google';

  @override
  String get continueWithEmail => 'Weiter mit E-Mail';

  @override
  String get emailAddress => 'E-Mail-Adresse';

  @override
  String get sendCode => 'Code senden';

  @override
  String get enterValidEmail => 'Gib eine gültige E-Mail-Adresse ein.';

  @override
  String codeSent(String email) {
    return 'Wir haben einen 6-stelligen Code an $email gesendet.';
  }

  @override
  String get codeLabel => '6-stelliger Code';

  @override
  String get verifyAndSignIn => 'Bestätigen und anmelden';

  @override
  String get enterCode => 'Gib den 6-stelligen Code ein.';

  @override
  String get otherSignInOptions => 'Andere Anmeldeoptionen';

  @override
  String get otherOptions => 'Andere Optionen';

  @override
  String errorLine(String message) {
    return 'Fehler: $message';
  }

  @override
  String get errorBadCode =>
      'Der Code stimmt nicht. Prüfe ihn und versuche es erneut.';

  @override
  String get errorTooManyTries =>
      'Zu viele Versuche. Fordere einen neuen Code an.';

  @override
  String get errorNetwork =>
      'Keine Verbindung. Prüfe deine Internetverbindung und versuche es erneut.';

  @override
  String get errorMailNotConfigured =>
      'Die Anmeldung per E-Mail ist gerade nicht verfügbar.';

  @override
  String get errorGeneric =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';

  @override
  String get youTitle => 'Du';

  @override
  String signedInAs(String name) {
    return 'Angemeldet als $name';
  }

  @override
  String get signOut => 'Abmelden';

  @override
  String get deleteAccount => 'Konto löschen';

  @override
  String get deleteAccountTitle => 'Dein Konto löschen?';

  @override
  String get deleteAccountBody =>
      'Dadurch werden dein Konto, deine synchronisierten gespeicherten Paper, Likes und Benachrichtigungseinstellungen von unseren Servern entfernt.';

  @override
  String get continueLabel => 'Weiter';

  @override
  String get deleteForeverTitle => 'Das lässt sich nicht rückgängig machen';

  @override
  String get deleteForeverBody =>
      'Dein Konto und seine Daten werden endgültig gelöscht. Jetzt löschen?';

  @override
  String get deleteForever => 'Endgültig löschen';

  @override
  String get language => 'Sprache';

  @override
  String languageRowLabel(String name) {
    return 'Sprache: $name';
  }

  @override
  String get welcomePickedForYou => 'Für dich ausgewählt';

  @override
  String welcomePickedFor(String audience) {
    return 'Für $audience';
  }

  @override
  String get welcomeDefaultHeadline => 'Neue Forschung in 30-Sekunden-Reels.';

  @override
  String get welcomeChangeAnytime => 'Jederzeit änderbar.';

  @override
  String welcomeRemoveTooltip(String title) {
    return '$title aus meinen Feeds entfernen';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return '$title behalten';
  }

  @override
  String get gotIt => 'Verstanden';

  @override
  String get getAppText => 'PaperReels ist in der App besser';

  @override
  String get getApp => 'App holen';

  @override
  String get dismiss => 'Schließen';

  @override
  String get updateTitle => 'PaperReels aktualisieren';

  @override
  String get updateDefaultMessage =>
      'Eine neue Version von PaperReels ist verfügbar.';

  @override
  String updateBanner(String message) {
    return 'Update verfügbar. $message';
  }

  @override
  String get dismissUpdate => 'Update-Hinweis schließen';

  @override
  String get updateReload => 'Neu laden';

  @override
  String get updateOpenStore => 'Store öffnen';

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
    return '„$text“';
  }

  @override
  String get coreOpenQuote => '„';

  @override
  String get coreWhyKicker => 'Warum es wichtig ist';

  @override
  String coreWhySummary(String text) {
    return 'Warum es wichtig ist: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Zitat: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Zitat: $text – von $by';
  }

  @override
  String get coreBefore => 'Vorher';

  @override
  String get coreAfter => 'Nachher';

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
  String get storyHintTapAnswer => 'Tippe auf eine Antwort';

  @override
  String get storyQuizTheAnswer => 'Die Antwort';

  @override
  String get storyQuizCorrect => 'Richtig';

  @override
  String get storyQuizNotQuite => 'Nicht ganz';

  @override
  String get storyOptionCorrect => 'richtig';

  @override
  String get storyOptionWrong => 'falsch';

  @override
  String get storyOptionPicked => 'deine Wahl';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'Wahr';

  @override
  String get storyFalse => 'Falsch';

  @override
  String get storyTagTrueFalse => 'Wahr oder falsch?';

  @override
  String get storyHintTapTrueFalse => 'Tippe auf Wahr oder Falsch';

  @override
  String get storyItIsTrue => 'Das stimmt';

  @override
  String get storyItIsFalse => 'Das stimmt nicht';

  @override
  String get storyTagPoll => 'Deine Meinung';

  @override
  String get storyHintTapVote => 'Tippe zum Abstimmen';

  @override
  String get storyPollLocal => 'Deine Stimme bleibt auf diesem Gerät';

  @override
  String get storyTagGuess => 'Rate die Zahl';

  @override
  String get storyHintDragLock => 'Ziehen, dann festlegen';

  @override
  String get storyYourGuess => 'Dein Tipp';

  @override
  String get storyLockInGuess => 'Meinen Tipp festlegen';

  @override
  String get storyLockIn => 'Festlegen';

  @override
  String get storyRealNumber => 'Die richtige Zahl';

  @override
  String get storySpotOn => 'Volltreffer!';

  @override
  String storyGuessOff(String amount) {
    return '$amount daneben';
  }

  @override
  String get storyTagFlipCard => 'Wendekarte';

  @override
  String get storyHintTapCard => 'Tippe auf die Karte';

  @override
  String storyCardFront(String text) {
    return 'Vorderseite: $text. Zum Umdrehen tippen.';
  }

  @override
  String storyCardBack(String text) {
    return 'Rückseite: $text. Zum Umdrehen tippen.';
  }

  @override
  String get storyQuestion => 'Frage';

  @override
  String get storyAnswer => 'Antwort';

  @override
  String get storyHintTapAnswerReveal => 'Tippe für die Antwort';

  @override
  String get storyTagBeforeNow => 'Vorher und jetzt';

  @override
  String get storyHintDragHandle => 'Ziehe den Regler';

  @override
  String storyVersus(String before, String after) {
    return '$before gegen $after';
  }

  @override
  String get storyTagSideBySide => 'Im Vergleich';

  @override
  String get storyHintTapSide => 'Tippe auf eine Seite, um sie hervorzuheben';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Überraschung';

  @override
  String get storyHintTapOpen => 'Tippe zum Öffnen';

  @override
  String storyClosedGift(String teaser) {
    return 'Geschlossenes Geschenk: $teaser. Zum Öffnen tippen.';
  }

  @override
  String get storyTagRecap => 'Zusammenfassung';

  @override
  String get storyHintShowAll => 'Tippe, um alles zu sehen';

  @override
  String get storyTagDidYouKnow => 'Schon gewusst?';

  @override
  String get storyHintTapMore => 'Tippe für mehr';

  @override
  String get storyTagNextStep => 'Nächster Schritt';

  @override
  String get storyNextRead => 'Lesen';

  @override
  String get storyNextTry => 'Ausprobieren';

  @override
  String get storyNextAsk => 'Fragen';

  @override
  String get storyNextShare => 'Teilen';

  @override
  String get storyTagDialogue => 'Streitgespräch';

  @override
  String get storyHintNextLine => 'Tippe für den nächsten Satz';

  @override
  String get storyResearcher => 'Forscher';

  @override
  String get storySkeptic => 'Skeptiker';

  @override
  String get storyTagHeadline => 'Schlagzeile';

  @override
  String get storyTagTakeaway => 'Kernaussage';

  @override
  String get storyTagHotTake => 'Steile These';

  @override
  String get storyHintVerdict => 'Tippe für das Urteil';

  @override
  String get storyVerdictSupported => 'Das Paper bestätigt es';

  @override
  String get storyVerdictUnsupported => 'Das Paper bestätigt es nicht';

  @override
  String get storyVerdictPartly => 'Nur teilweise bestätigt';

  @override
  String get storyTagCountdown => 'Countdown';

  @override
  String get storyHintSkip => 'Tippe zum Überspringen';

  @override
  String get storyTagBoom => 'Bumm';

  @override
  String get storyHintBurst => 'Tippe zum Wiederholen';

  @override
  String get explainKickerDefinition => 'Definition';

  @override
  String explainForExample(String example) {
    return 'Zum Beispiel: $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogie';

  @override
  String get explainIsLike => 'ist wie';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing ist wie $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'Einfach erklärt';

  @override
  String explainQuoted(String text) {
    return '„$text“';
  }

  @override
  String get explainKickerTldr => 'Kurz gesagt';

  @override
  String get explainKickerFaq => 'FAQ';

  @override
  String get explainFaqQ => 'F';

  @override
  String get explainFaqA => 'A';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Frage: $question Antwort: $answer';
  }

  @override
  String get explainKickerGlossary => 'Glossar';

  @override
  String get explainKickerMythFact => 'Mythos oder Fakt';

  @override
  String get explainMyth => 'Mythos';

  @override
  String get explainFact => 'Fakt';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Mythos: $myth. Fakt: $fact';
  }

  @override
  String get explainKickerProsCons => 'Vor- und Nachteile';

  @override
  String get explainPros => 'Vorteile';

  @override
  String get explainCons => 'Nachteile';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Vorteile: $pros. Nachteile: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Ursache und Wirkung';

  @override
  String get explainCause => 'Ursache';

  @override
  String get explainEffect => 'Wirkung';

  @override
  String explainCauseLine(String text) {
    return 'Ursache: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Wirkung: $text';
  }

  @override
  String get explainKickerMatrix => '2×2-Matrix';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Senkrechte Achse: $y. Waagerechte Achse: $x. Die vier Felder in Lesereihenfolge: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'Hervorgehoben: $cell.';
  }

  @override
  String get explainKickerVenn => 'Schnittmenge';

  @override
  String explainVennOnly(String name) {
    return 'Nur $name';
  }

  @override
  String get explainVennBoth => 'Beide';

  @override
  String get explainKickerChecklist => 'Checkliste';

  @override
  String get explainDone => 'erledigt';

  @override
  String get explainToDo => 'offen';

  @override
  String get explainNotDone => 'nicht erledigt';

  @override
  String get explainKickerFlowchart => 'Flussdiagramm';

  @override
  String get explainYes => 'Ja';

  @override
  String get explainNo => 'Nein';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title. Start: $start. Frage: $question Ja: $yes. Nein: $no';
  }

  @override
  String get explainKickerPipeline => 'Ablauf';

  @override
  String explainStage(int number, String name) {
    return 'Schritt $number, $name';
  }

  @override
  String get explainKickerLayers => 'Ebenen';

  @override
  String get explainLayersTop => 'Oben';

  @override
  String get explainLayersBase => 'Basis';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, von oben bis zur Basis: $layers';
  }

  @override
  String get explainKickerTree => 'Baum';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root teilt sich in $branches';
  }

  @override
  String get explainKickerCycle => 'Kreislauf';

  @override
  String explainCycleBackTo(int first) {
    return 'Dann wieder zu $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages und wieder zu $first';
  }

  @override
  String get explainKickerTimeline => 'Zeitleiste';

  @override
  String get metaVenuePeerReviewed => 'Begutachtete Fachzeitschrift';

  @override
  String get metaVenuePreprint => 'Preprint, noch nicht begutachtet';

  @override
  String get metaVenueConference => 'Konferenzbeitrag';

  @override
  String get metaVenueThesis => 'Abschlussarbeit';

  @override
  String metaLinkLabel(String label) {
    return '$label, öffnet sich im Browser';
  }

  @override
  String get metaOpensInBrowser => 'Öffnet sich im Browser';

  @override
  String get metaDatasetPublic => 'Öffentlich: herunterladen';

  @override
  String get metaDatasetOnRequest => 'Auf Anfrage erhältlich';

  @override
  String get metaDatasetPrivate => 'Nicht öffentlich';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Einschränkung: $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'Reproduzierbar?';

  @override
  String get metaReproReleased => 'Code veröffentlicht';

  @override
  String get metaReproPartial => 'Teilweise veröffentlicht';

  @override
  String get metaReproNotReleased => 'Nicht veröffentlicht';

  @override
  String metaEthicsSummary(String note) {
    return 'Ethik: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Paper $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Anzahl in $unit';
  }

  @override
  String chartAcross(String label) {
    return 'Waagerecht: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Werte in $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'Start $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'jetzt $value';
  }

  @override
  String get chartHollowDot => 'Leerer Punkt: ein Punkt ohne Namen';

  @override
  String chartRange(String value, String low, String high) {
    return '$value ($low bis $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value ($low bis $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'gestiegen',
      'down': 'gesunken',
      'other': 'unverändert',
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
      'up': '$last, gestiegen von $first. Verlauf: $trend',
      'down': '$last, gesunken von $first. Verlauf: $trend',
      'other': '$last, unverändert gegenüber $first. Verlauf: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel gegen $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value auf einer Skala von $min bis $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent Prozent $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled von 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'gestiegen von $from auf $to',
      'down': 'gesunken von $from auf $to',
      'other': 'keine Änderung von $from auf $to',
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
      'up': 'um $change gestiegen, von $from auf $to',
      'down': 'um $change gesunken, von $from auf $to',
      'other': 'keine Änderung: von $from auf $to',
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
      other: '$kind mit $count Teilen: $parts',
      one: '$kind mit $count Teil: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Tierzelle';

  @override
  String get sciCellBacterium => 'Bakterium';

  @override
  String get sciCellNeuron => 'Neuron';

  @override
  String get sciCellVirus => 'Virus';

  @override
  String get sciCellGeneric => 'Zelle';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reihenschaltung mit $count Bauteilen: $parts',
      one: 'Reihenschaltung mit $count Bauteil: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'Widerstand';

  @override
  String get sciPartCapacitor => 'Kondensator';

  @override
  String get sciPartInductor => 'Spule';

  @override
  String get sciPartBattery => 'Batterie';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'Schalter';

  @override
  String get sciPartGround => 'Masse';

  @override
  String get sciPartOpamp => 'Operationsverstärker';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel gegen $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel gegen $xLabel, Bereiche: $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker liegt in $region';
  }

  @override
  String sciMean(String value) {
    return 'Mittelwert $value';
  }

  @override
  String sciSpread(String value) {
    return 'Streuung $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Normalverteilung von $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Rechtsschiefe Verteilung von $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Linksschiefe Verteilung von $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Bimodale Verteilung von $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Gleichverteilung von $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Verteilung von $label mit schweren Rändern';
  }

  @override
  String sciDistOther(String label) {
    return 'Verteilung von $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol ist $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'Dreieck';

  @override
  String get sciShapeRectangle => 'Rechteck';

  @override
  String get sciShapeCircle => 'Kreis';

  @override
  String get sciShapePentagon => 'Fünfeck';

  @override
  String get sciShapeHexagon => 'Sechseck';

  @override
  String get sciShapeCube => 'Würfel';

  @override
  String sciMagnitudeSummary(String items) {
    return 'Auf einer logarithmischen Skala: $items';
  }

  @override
  String get sciLogScaleNote => 'Log-Skala: jeder Strich ×10';

  @override
  String get sciRegionNorthAmerica => 'Nordamerika';

  @override
  String get sciRegionSouthAmerica => 'Südamerika';

  @override
  String get sciRegionEurope => 'Europa';

  @override
  String get sciRegionAfrica => 'Afrika';

  @override
  String get sciRegionAsia => 'Asien';

  @override
  String get sciRegionOceania => 'Ozeanien';

  @override
  String get sciRegionWorld => 'Weltweit';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Orte: $places',
      one: '$count Ort: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return 'Matrix mit $rows Zeilen und $cols Spalten: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'Zeile $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Atome in einer Kette: $atoms',
      one: '$count Atom in einer Kette: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Atome in einem Ring: $atoms',
      one: '$count Atom in einem Ring: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Atome in Sternform: $atoms',
      one: '$count Atom in Sternform: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Atome: $atoms',
      one: '$count Atom: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Knoten: $names',
      one: '$count Knoten: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Verbindungen: $links',
      one: '$count Verbindung: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA zu $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schichten: $layers',
      one: '$count Schicht: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center mit $count Körpern im Orbit: $bodies',
      one: '$center mit $count Körper im Orbit: $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount entspricht $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field: $label';
  }

  @override
  String sciStrength(String value) {
    return 'Stärke $value';
  }

  @override
  String get sciFieldRotation => 'Wirbelfeld';

  @override
  String get sciFieldSource => 'Quellenfeld';

  @override
  String get sciFieldSink => 'Senkenfeld';

  @override
  String get sciFieldSaddle => 'Sattelfeld';

  @override
  String get sciFieldShear => 'Scherfeld';

  @override
  String get sciFieldUniform => 'Homogenes Feld';

  @override
  String get sciFieldOther => 'Vektorfeld';

  @override
  String sciFrequency(String value) {
    return 'Frequenz $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'Amplitude $value';
  }

  @override
  String get sciWaveSine => 'Sinuswelle';

  @override
  String get sciWaveSquare => 'Rechteckwelle';

  @override
  String get sciWaveSawtooth => 'Sägezahnwelle';

  @override
  String get sciWavePulse => 'Pulswelle';

  @override
  String get sciWaveDecay => 'Gedämpfte Welle';

  @override
  String get sciWaveChirp => 'Chirp';

  @override
  String get sciWaveOther => 'Welle';

  @override
  String get navHome => 'Start';

  @override
  String get filterTopics => 'Nach Thema filtern';

  @override
  String filterTopicsOn(String name) {
    return 'Nach Thema filtern, gerade: $name';
  }
}
