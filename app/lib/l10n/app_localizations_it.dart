// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get feedHot => 'Popolari';

  @override
  String get feedHotSubtitle => 'Popolari su alphaXiv';

  @override
  String get feedTrending => 'Tendenze';

  @override
  String get feedTrendingSubtitle => 'Voti su Hugging Face';

  @override
  String get feedNew => 'Nuovi';

  @override
  String get feedNewSubtitle => 'Pubblicati questa settimana';

  @override
  String get feedForYou => 'Per te';

  @override
  String get feedForYouSubtitle => 'Scelti in base ai tuoi Mi piace';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'Tutti i reel di $archive, dai più recenti';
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
  String get trackAll => 'Tutti';

  @override
  String get trackAi => 'IA';

  @override
  String get trackSecurity => 'Sicurezza';

  @override
  String get trackCloud => 'Cloud';

  @override
  String get trackApps => 'App e software';

  @override
  String get trackRobotics => 'Robotica';

  @override
  String get trackScience => 'Scienza';

  @override
  String get archiveAll => 'Tutti gli argomenti';

  @override
  String get archiveCs => 'Informatica';

  @override
  String get archiveMath => 'Matematica';

  @override
  String get archivePhysics => 'Fisica';

  @override
  String get archiveQBio => 'Biologia quantitativa';

  @override
  String get archiveQFin => 'Finanza quantitativa';

  @override
  String get archiveStat => 'Statistica';

  @override
  String get archiveEess => 'Ingegneria elettrica e scienze dei sistemi';

  @override
  String get archiveEcon => 'Economia';

  @override
  String get youSignIn => 'Tu (accedi)';

  @override
  String youSignedInAs(String name) {
    return 'Tu, accesso eseguito come $name';
  }

  @override
  String get savedReels => 'Reel salvati';

  @override
  String get offlineDemo => 'Demo offline — reel di esempio';

  @override
  String get loadingReels => 'Caricamento dei reel';

  @override
  String get loadFailed =>
      'Impossibile caricare i reel. Controlla la connessione.';

  @override
  String get noReels => 'Ancora nessun reel qui.';

  @override
  String get retry => 'Riprova';

  @override
  String get retryLoadingReels => 'Riprova a caricare i reel';

  @override
  String get cancel => 'Annulla';

  @override
  String get remove => 'Rimuovi';

  @override
  String removeInterestTitle(String title) {
    return 'Rimuovere $title?';
  }

  @override
  String get removeInterestBody => 'Puoi sceglierlo di nuovo dal suo link.';

  @override
  String removeInterestTooltip(String title) {
    return 'Rimuovi $title';
  }

  @override
  String get pushPromptTitle => 'Vuoi l\'articolo top del giorno?';

  @override
  String get pushPromptBody =>
      'PaperReels può inviarti una notifica al giorno con l\'articolo top. Ora il telefono ti chiederà il permesso. Puoi disattivarla quando vuoi nelle impostazioni di sistema.';

  @override
  String get notNow => 'Non ora';

  @override
  String get pushTurnOn => 'Attiva';

  @override
  String get pushTurnOnTooltip => 'Attiva la notifica giornaliera';

  @override
  String get backToFeed => 'Torna al feed';

  @override
  String get savedTitle => 'Salvati';

  @override
  String get savedEmpty =>
      'Nessun reel salvato.\nTocca il segnalibro su un reel per tenerlo qui.';

  @override
  String openReel(String title) {
    return 'Apri il reel: $title';
  }

  @override
  String get backToSaved => 'Torna ai reel salvati';

  @override
  String get linkCopied => 'Link copiato';

  @override
  String reelSemantics(String title, String authors) {
    return 'Articolo: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count altri',
      one: '$authors +$count altro',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Scena successiva';

  @override
  String get previousScene => 'Scena precedente';

  @override
  String get play => 'Riproduci';

  @override
  String get pause => 'Pausa';

  @override
  String get paused => 'In pausa';

  @override
  String sceneOf(int current, int total) {
    return 'Scena $current di $total';
  }

  @override
  String hotRank(int rank) {
    return '#$rank su alphaXiv';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voti',
      one: '$count voto',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'Voce attiva';

  @override
  String get voiceOff => 'Voce disattivata';

  @override
  String noticeLabel(String notice) {
    return 'Avviso: $notice';
  }

  @override
  String get save => 'Salva';

  @override
  String get unsave => 'Rimuovi dai salvati';

  @override
  String get share => 'Condividi';

  @override
  String get like => 'Mi piace';

  @override
  String get unlike => 'Non mi piace più';

  @override
  String readOn(String source) {
    return 'Leggi su $source';
  }

  @override
  String get sourcePaper => 'Articolo';

  @override
  String get discussOnAlphaxiv => 'Discuti su alphaXiv';

  @override
  String get endOfReel =>
      'Fine del reel. Scorri verso l\'alto per il prossimo articolo';

  @override
  String get swipeUp => 'Scorri verso l\'alto per il prossimo articolo';

  @override
  String get reelInEnglish => 'Mostrato in inglese';

  @override
  String get signInTitle => 'Accedi a PaperReels';

  @override
  String get signInIntro =>
      'Facoltativo. Tutto funziona anche senza account. Con l\'accesso hai gli articoli salvati sincronizzati, i Mi piace che personalizzano «Per te» e una notifica giornaliera con l\'articolo top.';

  @override
  String get checkingSignIn => 'Verifica delle opzioni di accesso';

  @override
  String get signInNotReady =>
      'L\'accesso è in preparazione. Per ora i tuoi Mi piace e gli articoli salvati restano su questo dispositivo.';

  @override
  String get continueWithApple => 'Continua con Apple';

  @override
  String get continueWithGoogle => 'Continua con Google';

  @override
  String get continueWithEmail => 'Continua con l\'email';

  @override
  String get emailAddress => 'Indirizzo email';

  @override
  String get sendCode => 'Inviami un codice';

  @override
  String get enterValidEmail => 'Inserisci un indirizzo email valido.';

  @override
  String codeSent(String email) {
    return 'Abbiamo inviato un codice di 6 cifre a $email.';
  }

  @override
  String get codeLabel => 'Codice di 6 cifre';

  @override
  String get verifyAndSignIn => 'Verifica e accedi';

  @override
  String get enterCode => 'Inserisci il codice di 6 cifre.';

  @override
  String get otherSignInOptions => 'Altre opzioni di accesso';

  @override
  String get otherOptions => 'Altre opzioni';

  @override
  String errorLine(String message) {
    return 'Errore: $message';
  }

  @override
  String get errorBadCode => 'Il codice non è corretto. Controllalo e riprova.';

  @override
  String get errorTooManyTries => 'Troppi tentativi. Chiedi un nuovo codice.';

  @override
  String get errorNetwork =>
      'Nessuna connessione. Controlla la rete e riprova.';

  @override
  String get errorMailNotConfigured =>
      'L\'accesso con email non è disponibile al momento.';

  @override
  String get errorGeneric => 'Qualcosa è andato storto. Riprova.';

  @override
  String get youTitle => 'Tu';

  @override
  String signedInAs(String name) {
    return 'Accesso eseguito come $name';
  }

  @override
  String get signOut => 'Esci';

  @override
  String get deleteAccount => 'Elimina account';

  @override
  String get deleteAccountTitle => 'Eliminare il tuo account?';

  @override
  String get deleteAccountBody =>
      'Verranno rimossi dai nostri server il tuo account, gli articoli salvati sincronizzati, i Mi piace e le impostazioni delle notifiche.';

  @override
  String get continueLabel => 'Continua';

  @override
  String get deleteForeverTitle => 'Non si può annullare';

  @override
  String get deleteForeverBody =>
      'Il tuo account e i suoi dati verranno eliminati definitivamente. Eliminarlo ora?';

  @override
  String get deleteForever => 'Elimina per sempre';

  @override
  String get language => 'Lingua';

  @override
  String languageRowLabel(String name) {
    return 'Lingua: $name';
  }

  @override
  String get welcomePickedForYou => 'Scelto per te';

  @override
  String welcomePickedFor(String audience) {
    return 'Scelto per $audience';
  }

  @override
  String get welcomeDefaultHeadline => 'Nuove ricerche in reel da 30 secondi.';

  @override
  String get welcomeChangeAnytime => 'Puoi cambiarlo quando vuoi.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'Rimuovi $title dai miei feed';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'Tieni $title';
  }

  @override
  String get gotIt => 'Ok, capito';

  @override
  String get getAppText => 'PaperReels è meglio nell\'app';

  @override
  String get getApp => 'Scarica l\'app';

  @override
  String get dismiss => 'Chiudi';

  @override
  String get updateTitle => 'Aggiorna PaperReels';

  @override
  String get updateDefaultMessage =>
      'È disponibile una nuova versione di PaperReels.';

  @override
  String updateBanner(String message) {
    return 'Aggiornamento disponibile. $message';
  }

  @override
  String get dismissUpdate => 'Chiudi l\'avviso di aggiornamento';

  @override
  String get updateReload => 'Ricarica';

  @override
  String get updateOpenStore => 'Apri lo store';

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
    return '«$text»';
  }

  @override
  String get coreOpenQuote => '«';

  @override
  String get coreWhyKicker => 'Perché è importante';

  @override
  String coreWhySummary(String text) {
    return 'Perché è importante: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Citazione: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Citazione: $text — di $by';
  }

  @override
  String get coreBefore => 'Prima';

  @override
  String get coreAfter => 'Dopo';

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
  String get storyHintTapAnswer => 'Tocca una risposta';

  @override
  String get storyQuizTheAnswer => 'La risposta';

  @override
  String get storyQuizCorrect => 'Esatto';

  @override
  String get storyQuizNotQuite => 'Non proprio';

  @override
  String get storyOptionCorrect => 'corretta';

  @override
  String get storyOptionWrong => 'sbagliata';

  @override
  String get storyOptionPicked => 'la tua scelta';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'Vero';

  @override
  String get storyFalse => 'Falso';

  @override
  String get storyTagTrueFalse => 'Vero o falso?';

  @override
  String get storyHintTapTrueFalse => 'Tocca Vero o Falso';

  @override
  String get storyItIsTrue => 'È vero';

  @override
  String get storyItIsFalse => 'È falso';

  @override
  String get storyTagPoll => 'La tua opinione';

  @override
  String get storyHintTapVote => 'Tocca per votare';

  @override
  String get storyPollLocal => 'Il tuo voto resta su questo dispositivo';

  @override
  String get storyTagGuess => 'Indovina il numero';

  @override
  String get storyHintDragLock => 'Trascina, poi conferma';

  @override
  String get storyYourGuess => 'La tua stima';

  @override
  String get storyLockInGuess => 'Conferma la mia stima';

  @override
  String get storyLockIn => 'Conferma';

  @override
  String get storyRealNumber => 'Il numero esatto';

  @override
  String get storySpotOn => 'Centrato!';

  @override
  String storyGuessOff(String amount) {
    return 'Scarto: $amount';
  }

  @override
  String get storyTagFlipCard => 'Carta da girare';

  @override
  String get storyHintTapCard => 'Tocca la carta';

  @override
  String storyCardFront(String text) {
    return 'Fronte della carta: $text. Tocca per girarla.';
  }

  @override
  String storyCardBack(String text) {
    return 'Retro della carta: $text. Tocca per girarla.';
  }

  @override
  String get storyQuestion => 'Domanda';

  @override
  String get storyAnswer => 'Risposta';

  @override
  String get storyHintTapAnswerReveal => 'Tocca per la risposta';

  @override
  String get storyTagBeforeNow => 'Prima e adesso';

  @override
  String get storyHintDragHandle => 'Trascina il cursore';

  @override
  String storyVersus(String before, String after) {
    return '$before contro $after';
  }

  @override
  String get storyTagSideBySide => 'A confronto';

  @override
  String get storyHintTapSide => 'Tocca un lato per evidenziarlo';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Sorpresa';

  @override
  String get storyHintTapOpen => 'Tocca per aprire';

  @override
  String storyClosedGift(String teaser) {
    return 'Regalo chiuso: $teaser. Tocca per aprirlo.';
  }

  @override
  String get storyTagRecap => 'Riepilogo';

  @override
  String get storyHintShowAll => 'Tocca per vedere tutto';

  @override
  String get storyTagDidYouKnow => 'Lo sapevi?';

  @override
  String get storyHintTapMore => 'Tocca per saperne di più';

  @override
  String get storyTagNextStep => 'Prossimo passo';

  @override
  String get storyNextRead => 'Leggi';

  @override
  String get storyNextTry => 'Provalo';

  @override
  String get storyNextAsk => 'Chiedi';

  @override
  String get storyNextShare => 'Condividi';

  @override
  String get storyTagDialogue => 'Botta e risposta';

  @override
  String get storyHintNextLine => 'Tocca per continuare';

  @override
  String get storyResearcher => 'Ricercatore';

  @override
  String get storySkeptic => 'Scettico';

  @override
  String get storyTagHeadline => 'Titolo';

  @override
  String get storyTagTakeaway => 'Da ricordare';

  @override
  String get storyTagHotTake => 'Opinione forte';

  @override
  String get storyHintVerdict => 'Tocca per il verdetto';

  @override
  String get storyVerdictSupported => 'L\'articolo lo conferma';

  @override
  String get storyVerdictUnsupported => 'L\'articolo non lo conferma';

  @override
  String get storyVerdictPartly => 'Confermato solo in parte';

  @override
  String get storyTagCountdown => 'Conto alla rovescia';

  @override
  String get storyHintSkip => 'Tocca per saltare';

  @override
  String get storyTagBoom => 'Bum';

  @override
  String get storyHintBurst => 'Tocca per ripetere';

  @override
  String get explainKickerDefinition => 'Definizione';

  @override
  String explainForExample(String example) {
    return 'Per esempio: $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogia';

  @override
  String get explainIsLike => 'è come';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing è come $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'Spiegato a un bambino';

  @override
  String explainQuoted(String text) {
    return '«$text»';
  }

  @override
  String get explainKickerTldr => 'In breve';

  @override
  String get explainKickerFaq => 'FAQ';

  @override
  String get explainFaqQ => 'D';

  @override
  String get explainFaqA => 'R';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Domanda: $question Risposta: $answer';
  }

  @override
  String get explainKickerGlossary => 'Glossario';

  @override
  String get explainKickerMythFact => 'Mito o realtà';

  @override
  String get explainMyth => 'Mito';

  @override
  String get explainFact => 'Realtà';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Mito: $myth. Realtà: $fact';
  }

  @override
  String get explainKickerProsCons => 'Pro e contro';

  @override
  String get explainPros => 'Pro';

  @override
  String get explainCons => 'Contro';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Pro: $pros. Contro: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Causa ed effetto';

  @override
  String get explainCause => 'Causa';

  @override
  String get explainEffect => 'Effetto';

  @override
  String explainCauseLine(String text) {
    return 'Causa: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Effetto: $text';
  }

  @override
  String get explainKickerMatrix => 'Matrice 2×2';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Asse verticale: $y. Asse orizzontale: $x. I quattro riquadri, in ordine di lettura: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'In evidenza: $cell.';
  }

  @override
  String get explainKickerVenn => 'Intersezione';

  @override
  String explainVennOnly(String name) {
    return 'Solo $name';
  }

  @override
  String get explainVennBoth => 'Entrambi';

  @override
  String get explainKickerChecklist => 'Checklist';

  @override
  String get explainDone => 'fatto';

  @override
  String get explainToDo => 'da fare';

  @override
  String get explainNotDone => 'non fatto';

  @override
  String get explainKickerFlowchart => 'Flowchart';

  @override
  String get explainYes => 'Sì';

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
    return '$title. Inizio: $start. Domanda: $question Sì: $yes. No: $no';
  }

  @override
  String get explainKickerPipeline => 'Processo';

  @override
  String explainStage(int number, String name) {
    return 'fase $number, $name';
  }

  @override
  String get explainKickerLayers => 'Livelli';

  @override
  String get explainLayersTop => 'Cima';

  @override
  String get explainLayersBase => 'Base';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, dalla cima alla base: $layers';
  }

  @override
  String get explainKickerTree => 'Albero';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root si divide in $branches';
  }

  @override
  String get explainKickerCycle => 'Ciclo';

  @override
  String explainCycleBackTo(int first) {
    return 'Poi si ricomincia da $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages e poi di nuovo $first';
  }

  @override
  String get explainKickerTimeline => 'Cronologia';

  @override
  String get metaVenuePeerReviewed => 'Rivista con revisione paritaria';

  @override
  String get metaVenuePreprint => 'Preprint, non ancora sottoposto a revisione';

  @override
  String get metaVenueConference => 'Articolo di conferenza';

  @override
  String get metaVenueThesis => 'Tesi';

  @override
  String metaLinkLabel(String label) {
    return '$label, si apre nel browser';
  }

  @override
  String get metaOpensInBrowser => 'Si apre nel browser';

  @override
  String get metaDatasetPublic => 'Pubblico: scaricalo';

  @override
  String get metaDatasetOnRequest => 'Disponibile su richiesta';

  @override
  String get metaDatasetPrivate => 'Non pubblico';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Limite: $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'Si può riprodurre?';

  @override
  String get metaReproReleased => 'Codice pubblicato';

  @override
  String get metaReproPartial => 'Pubblicato in parte';

  @override
  String get metaReproNotReleased => 'Non pubblicato';

  @override
  String metaEthicsSummary(String note) {
    return 'Etica: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Articolo $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Conteggi in $unit';
  }

  @override
  String chartAcross(String label) {
    return 'In orizzontale: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Valori in $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'inizio $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'ora $value';
  }

  @override
  String get chartHollowDot => 'Punto vuoto: un punto senza nome';

  @override
  String chartRange(String value, String low, String high) {
    return '$value (da $low a $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value (da $low a $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'aumentato',
      'down': 'diminuito',
      'other': 'invariato',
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
      'up': '$last, in aumento da $first. Andamento: $trend',
      'down': '$last, in calo da $first. Andamento: $trend',
      'other': '$last, invariato rispetto a $first. Andamento: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel rispetto a $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value su una scala da $min a $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent per cento $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled su 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'in aumento da $from a $to',
      'down': 'in calo da $from a $to',
      'other': 'nessuna variazione da $from a $to',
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
      'up': 'in aumento di $change, da $from a $to',
      'down': 'in calo di $change, da $from a $to',
      'other': 'nessuna variazione: da $from a $to',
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
      other: '$kind con $count parti: $parts',
      one: '$kind con $count parte: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Cellula animale';

  @override
  String get sciCellBacterium => 'Batterio';

  @override
  String get sciCellNeuron => 'Neurone';

  @override
  String get sciCellVirus => 'Virus';

  @override
  String get sciCellGeneric => 'Cellula';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Circuito in serie con $count componenti: $parts',
      one: 'Circuito in serie con $count componente: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'resistore';

  @override
  String get sciPartCapacitor => 'condensatore';

  @override
  String get sciPartInductor => 'induttore';

  @override
  String get sciPartBattery => 'batteria';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'interruttore';

  @override
  String get sciPartGround => 'massa';

  @override
  String get sciPartOpamp => 'amplificatore operazionale';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel rispetto a $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel rispetto a $xLabel, regioni: $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker si trova in $region';
  }

  @override
  String sciMean(String value) {
    return 'media $value';
  }

  @override
  String sciSpread(String value) {
    return 'dispersione $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Distribuzione normale di $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Distribuzione asimmetrica a destra di $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Distribuzione asimmetrica a sinistra di $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Distribuzione bimodale di $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Distribuzione uniforme di $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Distribuzione a coda pesante di $label';
  }

  @override
  String sciDistOther(String label) {
    return 'Distribuzione di $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol è $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'Triangolo';

  @override
  String get sciShapeRectangle => 'Rettangolo';

  @override
  String get sciShapeCircle => 'Cerchio';

  @override
  String get sciShapePentagon => 'Pentagono';

  @override
  String get sciShapeHexagon => 'Esagono';

  @override
  String get sciShapeCube => 'Cubo';

  @override
  String sciMagnitudeSummary(String items) {
    return 'Su scala logaritmica: $items';
  }

  @override
  String get sciLogScaleNote => 'scala log: ogni tacca è ×10';

  @override
  String get sciRegionNorthAmerica => 'Nord America';

  @override
  String get sciRegionSouthAmerica => 'Sud America';

  @override
  String get sciRegionEurope => 'Europa';

  @override
  String get sciRegionAfrica => 'Africa';

  @override
  String get sciRegionAsia => 'Asia';

  @override
  String get sciRegionOceania => 'Oceania';

  @override
  String get sciRegionWorld => 'Tutto il mondo';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi: $places',
      one: '$count luogo: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return 'Matrice $rows per $cols: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'riga $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomi in catena: $atoms',
      one: '$count atomo in catena: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomi ad anello: $atoms',
      one: '$count atomo ad anello: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomi a stella: $atoms',
      one: '$count atomo a stella: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomi: $atoms',
      one: '$count atomo: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodi: $names',
      one: '$count nodo: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count collegamenti: $links',
      one: '$count collegamento: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return 'da $nodeA a $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count strati: $layers',
      one: '$count strato: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center con $count corpi in orbita: $bodies',
      one: '$center con $count corpo in orbita: $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount equivale a $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field: $label';
  }

  @override
  String sciStrength(String value) {
    return 'intensità $value';
  }

  @override
  String get sciFieldRotation => 'Campo rotazionale';

  @override
  String get sciFieldSource => 'Campo sorgente';

  @override
  String get sciFieldSink => 'Campo pozzo';

  @override
  String get sciFieldSaddle => 'Campo a sella';

  @override
  String get sciFieldShear => 'Campo di taglio';

  @override
  String get sciFieldUniform => 'Campo uniforme';

  @override
  String get sciFieldOther => 'Campo vettoriale';

  @override
  String sciFrequency(String value) {
    return 'frequenza $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'ampiezza $value';
  }

  @override
  String get sciWaveSine => 'Onda sinusoidale';

  @override
  String get sciWaveSquare => 'Onda quadra';

  @override
  String get sciWaveSawtooth => 'Onda a dente di sega';

  @override
  String get sciWavePulse => 'Treno di impulsi';

  @override
  String get sciWaveDecay => 'Onda smorzata';

  @override
  String get sciWaveChirp => 'Chirp';

  @override
  String get sciWaveOther => 'Onda';

  @override
  String get navHome => 'Home';

  @override
  String get filterTopics => 'Filtra per argomento';

  @override
  String filterTopicsOn(String name) {
    return 'Filtra per argomento, ora: $name';
  }
}
