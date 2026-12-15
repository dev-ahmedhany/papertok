// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get feedHot => 'Populaires';

  @override
  String get feedHotSubtitle => 'Populaires sur alphaXiv';

  @override
  String get feedTrending => 'Tendances';

  @override
  String get feedTrendingSubtitle => 'Votes sur Hugging Face';

  @override
  String get feedNew => 'Nouveautés';

  @override
  String get feedNewSubtitle => 'Publiés cette semaine';

  @override
  String get feedForYou => 'Pour vous';

  @override
  String get feedForYouSubtitle => 'Choisis selon vos J’aime';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'Tous les reels en $archive, les plus récents d’abord';
  }

  @override
  String feedTabLabel(String title, String subtitle) {
    return '$title, $subtitle';
  }

  @override
  String feedTabTooltip(String title, String subtitle) {
    return '$title : $subtitle';
  }

  @override
  String get trackAll => 'Tout';

  @override
  String get trackAi => 'IA';

  @override
  String get trackSecurity => 'Sécurité';

  @override
  String get trackCloud => 'Cloud';

  @override
  String get trackApps => 'Apps et logiciels';

  @override
  String get trackRobotics => 'Robotique';

  @override
  String get trackScience => 'Sciences';

  @override
  String get archiveAll => 'Tous les sujets';

  @override
  String get archiveCs => 'Informatique';

  @override
  String get archiveMath => 'Mathématiques';

  @override
  String get archivePhysics => 'Physique';

  @override
  String get archiveQBio => 'Biologie quantitative';

  @override
  String get archiveQFin => 'Finance quantitative';

  @override
  String get archiveStat => 'Statistiques';

  @override
  String get archiveEess => 'Génie électrique et des systèmes';

  @override
  String get archiveEcon => 'Économie';

  @override
  String get youSignIn => 'Vous (se connecter)';

  @override
  String youSignedInAs(String name) {
    return 'Vous (compte : $name)';
  }

  @override
  String get savedReels => 'Reels enregistrés';

  @override
  String get offlineDemo => 'Démo hors ligne — reels d’exemple';

  @override
  String get loadingReels => 'Chargement des reels';

  @override
  String get loadFailed =>
      'Impossible de charger les reels. Vérifiez votre connexion.';

  @override
  String get noReels => 'Aucun reel ici pour l’instant.';

  @override
  String get retry => 'Réessayer';

  @override
  String get retryLoadingReels => 'Recharger les reels';

  @override
  String get cancel => 'Annuler';

  @override
  String get remove => 'Retirer';

  @override
  String removeInterestTitle(String title) {
    return 'Retirer $title ?';
  }

  @override
  String get removeInterestBody =>
      'Vous pourrez le choisir à nouveau depuis son lien.';

  @override
  String removeInterestTooltip(String title) {
    return 'Retirer $title';
  }

  @override
  String get pushPromptTitle => 'Recevoir l’article du jour ?';

  @override
  String get pushPromptBody =>
      'PaperReels peut vous envoyer une notification par jour avec l’article à ne pas manquer. Votre téléphone va ensuite vous demander l’autorisation. Vous pourrez la désactiver à tout moment dans les réglages du système.';

  @override
  String get notNow => 'Plus tard';

  @override
  String get pushTurnOn => 'Activer';

  @override
  String get pushTurnOnTooltip => 'Activer la notification quotidienne';

  @override
  String get backToFeed => 'Retour au fil';

  @override
  String get savedTitle => 'Enregistrés';

  @override
  String get savedEmpty =>
      'Rien d’enregistré pour l’instant.\nTouchez le signet d’un reel pour le retrouver ici.';

  @override
  String openReel(String title) {
    return 'Ouvrir le reel : $title';
  }

  @override
  String get backToSaved => 'Retour aux reels enregistrés';

  @override
  String get linkCopied => 'Lien copié';

  @override
  String reelSemantics(String title, String authors) {
    return 'Article : $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count autres',
      one: '$authors +$count autre',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Scène suivante';

  @override
  String get previousScene => 'Scène précédente';

  @override
  String get play => 'Lecture';

  @override
  String get pause => 'Pause';

  @override
  String get paused => 'En pause';

  @override
  String sceneOf(int current, int total) {
    return 'Scène $current sur $total';
  }

  @override
  String hotRank(int rank) {
    return '#$rank sur alphaXiv';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '$count vote',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'Voix activée';

  @override
  String get voiceOff => 'Voix désactivée';

  @override
  String noticeLabel(String notice) {
    return 'Avertissement : $notice';
  }

  @override
  String get save => 'Enregistrer';

  @override
  String get unsave => 'Retirer des enregistrés';

  @override
  String get share => 'Partager';

  @override
  String get like => 'J’aime';

  @override
  String get unlike => 'Je n’aime plus';

  @override
  String readOn(String source) {
    return 'Lire sur $source';
  }

  @override
  String get sourcePaper => 'Article';

  @override
  String get discussOnAlphaxiv => 'Discuter sur alphaXiv';

  @override
  String get endOfReel =>
      'Fin du reel. Balayez vers le haut pour l’article suivant';

  @override
  String get swipeUp => 'Balayez vers le haut pour l’article suivant';

  @override
  String get reelInEnglish => 'Affiché en anglais';

  @override
  String get signInTitle => 'Se connecter à PaperReels';

  @override
  String get signInIntro =>
      'Facultatif. Tout fonctionne sans compte. Avec un compte, vos articles enregistrés sont synchronisés, vos J’aime affinent « Pour vous » et vous recevez chaque jour une notification avec l’article à ne pas manquer.';

  @override
  String get checkingSignIn => 'Vérification des options de connexion';

  @override
  String get signInNotReady =>
      'La connexion est en cours de mise en place. Pour l’instant, vos J’aime et vos articles enregistrés restent sur cet appareil.';

  @override
  String get continueWithApple => 'Continuer avec Apple';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get continueWithEmail => 'Continuer par e-mail';

  @override
  String get emailAddress => 'Adresse e-mail';

  @override
  String get sendCode => 'M’envoyer un code';

  @override
  String get enterValidEmail => 'Saisissez une adresse e-mail valide.';

  @override
  String codeSent(String email) {
    return 'Nous avons envoyé un code à 6 chiffres à $email.';
  }

  @override
  String get codeLabel => 'Code à 6 chiffres';

  @override
  String get verifyAndSignIn => 'Vérifier et se connecter';

  @override
  String get enterCode => 'Saisissez le code à 6 chiffres.';

  @override
  String get otherSignInOptions => 'Autres options de connexion';

  @override
  String get otherOptions => 'Autres options';

  @override
  String errorLine(String message) {
    return 'Erreur : $message';
  }

  @override
  String get errorBadCode =>
      'Ce code n’est pas le bon. Vérifiez-le et réessayez.';

  @override
  String get errorTooManyTries =>
      'Trop de tentatives. Demandez un nouveau code.';

  @override
  String get errorNetwork =>
      'Pas de connexion. Vérifiez votre accès à Internet et réessayez.';

  @override
  String get errorMailNotConfigured =>
      'La connexion par e-mail n’est pas disponible pour le moment.';

  @override
  String get errorGeneric => 'Une erreur s’est produite. Veuillez réessayer.';

  @override
  String get youTitle => 'Vous';

  @override
  String signedInAs(String name) {
    return 'Compte connecté : $name';
  }

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get deleteAccountTitle => 'Supprimer votre compte ?';

  @override
  String get deleteAccountBody =>
      'Votre compte, vos articles enregistrés synchronisés, vos J’aime et vos réglages de notification seront supprimés de nos serveurs.';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get deleteForeverTitle => 'Action irréversible';

  @override
  String get deleteForeverBody =>
      'Votre compte et ses données seront supprimés définitivement. Le supprimer maintenant ?';

  @override
  String get deleteForever => 'Supprimer définitivement';

  @override
  String get language => 'Langue';

  @override
  String languageRowLabel(String name) {
    return 'Langue : $name';
  }

  @override
  String get welcomePickedForYou => 'Sélectionné pour vous';

  @override
  String welcomePickedFor(String audience) {
    return 'Sélection : $audience';
  }

  @override
  String get welcomeDefaultHeadline =>
      'La recherche récente en reels de 30 secondes.';

  @override
  String get welcomeChangeAnytime => 'Modifiable à tout moment.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'Retirer $title de mes fils';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'Garder $title';
  }

  @override
  String get gotIt => 'Compris';

  @override
  String get getAppText => 'PaperReels, c’est mieux dans l’app';

  @override
  String get getApp => 'Télécharger l’app';

  @override
  String get dismiss => 'Fermer';

  @override
  String get updateTitle => 'Mettre à jour PaperReels';

  @override
  String get updateDefaultMessage =>
      'Une nouvelle version de PaperReels est disponible.';

  @override
  String updateBanner(String message) {
    return 'Mise à jour disponible. $message';
  }

  @override
  String get dismissUpdate => 'Fermer l’avis de mise à jour';

  @override
  String get updateReload => 'Recharger';

  @override
  String get updateOpenStore => 'Ouvrir la boutique';

  @override
  String coreLabelled(String label, String text) {
    return '$label : $text';
  }

  @override
  String coreTitleThenText(String title, String text) {
    return '$title. $text';
  }

  @override
  String get coreListSeparator => ', ';

  @override
  String coreQuoted(String text) {
    return '« $text »';
  }

  @override
  String get coreOpenQuote => '«';

  @override
  String get coreWhyKicker => 'Pourquoi c’est important';

  @override
  String coreWhySummary(String text) {
    return 'Pourquoi c’est important : $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Citation : $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Citation : $text — de $by';
  }

  @override
  String get coreBefore => 'Avant';

  @override
  String get coreAfter => 'Après';

  @override
  String coreCompareSummary(
    String beforeLabel,
    String before,
    String afterLabel,
    String after,
  ) {
    return '$beforeLabel : $before. $afterLabel : $after';
  }

  @override
  String get storyTagQuiz => 'Quiz';

  @override
  String get storyHintTapAnswer => 'Touchez une réponse';

  @override
  String get storyQuizTheAnswer => 'La réponse';

  @override
  String get storyQuizCorrect => 'Bonne réponse';

  @override
  String get storyQuizNotQuite => 'Pas tout à fait';

  @override
  String get storyOptionCorrect => 'bonne réponse';

  @override
  String get storyOptionWrong => 'mauvaise réponse';

  @override
  String get storyOptionPicked => 'votre choix';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'Vrai';

  @override
  String get storyFalse => 'Faux';

  @override
  String get storyTagTrueFalse => 'Vrai ou faux ?';

  @override
  String get storyHintTapTrueFalse => 'Touchez Vrai ou Faux';

  @override
  String get storyItIsTrue => 'C’est vrai';

  @override
  String get storyItIsFalse => 'C’est faux';

  @override
  String get storyTagPoll => 'Votre avis';

  @override
  String get storyHintTapVote => 'Touchez pour voter';

  @override
  String get storyPollLocal => 'Votre vote reste sur cet appareil';

  @override
  String get storyTagGuess => 'Devinez le nombre';

  @override
  String get storyHintDragLock => 'Glissez, puis validez';

  @override
  String get storyYourGuess => 'Votre estimation';

  @override
  String get storyLockInGuess => 'Valider mon estimation';

  @override
  String get storyLockIn => 'Valider';

  @override
  String get storyRealNumber => 'Le vrai nombre';

  @override
  String get storySpotOn => 'Dans le mille !';

  @override
  String storyGuessOff(String amount) {
    return 'Écart : $amount';
  }

  @override
  String get storyTagFlipCard => 'Carte à retourner';

  @override
  String get storyHintTapCard => 'Touchez la carte';

  @override
  String storyCardFront(String text) {
    return 'Recto de la carte : $text. Touchez pour la retourner.';
  }

  @override
  String storyCardBack(String text) {
    return 'Verso de la carte : $text. Touchez pour la retourner.';
  }

  @override
  String get storyQuestion => 'Question';

  @override
  String get storyAnswer => 'Réponse';

  @override
  String get storyHintTapAnswerReveal => 'Touchez pour voir la réponse';

  @override
  String get storyTagBeforeNow => 'Avant et maintenant';

  @override
  String get storyHintDragHandle => 'Faites glisser le curseur';

  @override
  String storyVersus(String before, String after) {
    return '$before contre $after';
  }

  @override
  String get storyTagSideBySide => 'Côte à côte';

  @override
  String get storyHintTapSide => 'Touchez un côté pour le mettre en avant';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Surprise';

  @override
  String get storyHintTapOpen => 'Touchez pour ouvrir';

  @override
  String storyClosedGift(String teaser) {
    return 'Cadeau fermé : $teaser. Touchez pour l’ouvrir.';
  }

  @override
  String get storyTagRecap => 'Récap';

  @override
  String get storyHintShowAll => 'Touchez pour tout voir';

  @override
  String get storyTagDidYouKnow => 'Le saviez-vous ?';

  @override
  String get storyHintTapMore => 'Touchez pour en savoir plus';

  @override
  String get storyTagNextStep => 'Prochaine étape';

  @override
  String get storyNextRead => 'Lire';

  @override
  String get storyNextTry => 'Essayer';

  @override
  String get storyNextAsk => 'Demander';

  @override
  String get storyNextShare => 'Partager';

  @override
  String get storyTagDialogue => 'Débat scientifique';

  @override
  String get storyHintNextLine => 'Touchez pour la suite';

  @override
  String get storyResearcher => 'Chercheur';

  @override
  String get storySkeptic => 'Sceptique';

  @override
  String get storyTagHeadline => 'Gros titre';

  @override
  String get storyTagTakeaway => 'À retenir';

  @override
  String get storyTagHotTake => 'Avis tranché';

  @override
  String get storyHintVerdict => 'Touchez pour le verdict';

  @override
  String get storyVerdictSupported => 'L’article le confirme';

  @override
  String get storyVerdictUnsupported => 'L’article ne le confirme pas';

  @override
  String get storyVerdictPartly => 'Confirmé en partie seulement';

  @override
  String get storyTagCountdown => 'Compte à rebours';

  @override
  String get storyHintSkip => 'Touchez pour passer';

  @override
  String get storyTagBoom => 'Boum';

  @override
  String get storyHintBurst => 'Touchez pour relancer';

  @override
  String get explainKickerDefinition => 'Définition';

  @override
  String explainForExample(String example) {
    return 'Par exemple : $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogie';

  @override
  String get explainIsLike => 'c’est comme';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing, c’est comme $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'Expliqué simplement';

  @override
  String explainQuoted(String text) {
    return '« $text »';
  }

  @override
  String get explainKickerTldr => 'En bref';

  @override
  String get explainKickerFaq => 'FAQ';

  @override
  String get explainFaqQ => 'Q';

  @override
  String get explainFaqA => 'R';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Question : $question Réponse : $answer';
  }

  @override
  String get explainKickerGlossary => 'Glossaire';

  @override
  String get explainKickerMythFact => 'Mythe ou réalité';

  @override
  String get explainMyth => 'Mythe';

  @override
  String get explainFact => 'Réalité';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Mythe : $myth. Réalité : $fact';
  }

  @override
  String get explainKickerProsCons => 'Pour et contre';

  @override
  String get explainPros => 'Pour';

  @override
  String get explainCons => 'Contre';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Pour : $pros. Contre : $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Cause et effet';

  @override
  String get explainCause => 'Cause';

  @override
  String get explainEffect => 'Effet';

  @override
  String explainCauseLine(String text) {
    return 'Cause : $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Effet : $text';
  }

  @override
  String get explainKickerMatrix => 'Matrice 2×2';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Axe vertical : $y. Axe horizontal : $x. Les quatre cases, dans l’ordre de lecture : $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'Mise en avant : $cell.';
  }

  @override
  String get explainKickerVenn => 'Points communs';

  @override
  String explainVennOnly(String name) {
    return 'Seulement $name';
  }

  @override
  String get explainVennBoth => 'Les deux';

  @override
  String get explainKickerChecklist => 'Liste de contrôle';

  @override
  String get explainDone => 'fait';

  @override
  String get explainToDo => 'à faire';

  @override
  String get explainNotDone => 'pas fait';

  @override
  String get explainKickerFlowchart => 'Logigramme';

  @override
  String get explainYes => 'Oui';

  @override
  String get explainNo => 'Non';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title. Départ : $start. Question : $question Oui : $yes. Non : $no';
  }

  @override
  String get explainKickerPipeline => 'Processus';

  @override
  String explainStage(int number, String name) {
    return 'étape $number, $name';
  }

  @override
  String get explainKickerLayers => 'Couches';

  @override
  String get explainLayersTop => 'Haut';

  @override
  String get explainLayersBase => 'Base';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, du haut vers la base : $layers';
  }

  @override
  String get explainKickerTree => 'Arbre';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root se divise en $branches';
  }

  @override
  String get explainKickerCycle => 'Cycle';

  @override
  String explainCycleBackTo(int first) {
    return 'Puis retour à $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title : $stages, puis retour à $first';
  }

  @override
  String get explainKickerTimeline => 'Chronologie';

  @override
  String get metaVenuePeerReviewed => 'Revue à comité de lecture';

  @override
  String get metaVenuePreprint =>
      'Prépublication, pas encore évaluée par les pairs';

  @override
  String get metaVenueConference => 'Article de conférence';

  @override
  String get metaVenueThesis => 'Thèse';

  @override
  String metaLinkLabel(String label) {
    return '$label, s’ouvre dans le navigateur';
  }

  @override
  String get metaOpensInBrowser => 'S’ouvre dans votre navigateur';

  @override
  String get metaDatasetPublic => 'Public : téléchargeable';

  @override
  String get metaDatasetOnRequest => 'Disponible sur demande';

  @override
  String get metaDatasetPrivate => 'Non public';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Limite : $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'Peut-on le reproduire ?';

  @override
  String get metaReproReleased => 'Code publié';

  @override
  String get metaReproPartial => 'Publié en partie';

  @override
  String get metaReproNotReleased => 'Non publié';

  @override
  String metaEthicsSummary(String note) {
    return 'Éthique : $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Article $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Effectifs en $unit';
  }

  @override
  String chartAcross(String label) {
    return 'Axe horizontal : $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Valeurs en $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'début $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'maintenant $value';
  }

  @override
  String get chartHollowDot => 'Point creux : un point sans nom';

  @override
  String chartRange(String value, String low, String high) {
    return '$value ($low à $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value ($low à $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'en hausse',
      'down': 'en baisse',
      'other': 'inchangé',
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
      'up': '$last, en hausse depuis $first. Tendance : $trend',
      'down': '$last, en baisse depuis $first. Tendance : $trend',
      'other': '$last, inchangé depuis $first. Tendance : $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel en fonction de $xLabel : $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value sur une échelle de $min à $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent pour cent $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled sur 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'en hausse de $from à $to',
      'down': 'en baisse de $from à $to',
      'other': 'aucun changement de $from à $to',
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
      'up': 'en hausse de $change, de $from à $to',
      'down': 'en baisse de $change, de $from à $to',
      'other': 'aucun changement : de $from à $to',
    });
    return '$_temp0';
  }

  @override
  String chartLabelled(String label, String text) {
    return '$label : $text';
  }

  @override
  String sciCellSummary(int count, String kind, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$kind avec $count parties : $parts',
      one: '$kind avec $count partie : $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Cellule animale';

  @override
  String get sciCellBacterium => 'Bactérie';

  @override
  String get sciCellNeuron => 'Neurone';

  @override
  String get sciCellVirus => 'Virus';

  @override
  String get sciCellGeneric => 'Cellule';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Circuit en série de $count composants : $parts',
      one: 'Circuit en série de $count composant : $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'résistance';

  @override
  String get sciPartCapacitor => 'condensateur';

  @override
  String get sciPartInductor => 'bobine';

  @override
  String get sciPartBattery => 'batterie';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'interrupteur';

  @override
  String get sciPartGround => 'masse';

  @override
  String get sciPartOpamp => 'ampli op';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel en fonction de $xLabel : $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel en fonction de $xLabel, régions $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker est dans $region';
  }

  @override
  String sciMean(String value) {
    return 'moyenne $value';
  }

  @override
  String sciSpread(String value) {
    return 'dispersion $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Distribution normale de $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Distribution asymétrique à droite de $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Distribution asymétrique à gauche de $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Distribution bimodale de $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Distribution uniforme de $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Distribution à queue lourde de $label';
  }

  @override
  String sciDistOther(String label) {
    return 'Distribution de $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol est $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape : $measures';
  }

  @override
  String get sciShapeTriangle => 'Triangle';

  @override
  String get sciShapeRectangle => 'Rectangle';

  @override
  String get sciShapeCircle => 'Cercle';

  @override
  String get sciShapePentagon => 'Pentagone';

  @override
  String get sciShapeHexagon => 'Hexagone';

  @override
  String get sciShapeCube => 'Cube';

  @override
  String sciMagnitudeSummary(String items) {
    return 'Sur une échelle logarithmique : $items';
  }

  @override
  String get sciLogScaleNote => 'échelle log : ×10 par graduation';

  @override
  String get sciRegionNorthAmerica => 'Amérique du Nord';

  @override
  String get sciRegionSouthAmerica => 'Amérique du Sud';

  @override
  String get sciRegionEurope => 'Europe';

  @override
  String get sciRegionAfrica => 'Afrique';

  @override
  String get sciRegionAsia => 'Asie';

  @override
  String get sciRegionOceania => 'Océanie';

  @override
  String get sciRegionWorld => 'Monde entier';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lieux : $places',
      one: '$count lieu : $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return 'Matrice $rows par $cols : $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'ligne $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomes en chaîne : $atoms',
      one: '$count atome en chaîne : $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomes en anneau : $atoms',
      one: '$count atome en anneau : $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomes en étoile : $atoms',
      one: '$count atome en étoile : $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count atomes : $atoms',
      one: '$count atome : $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nœuds : $names',
      one: '$count nœud : $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count liens : $links',
      one: '$count lien : $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA vers $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count couches : $layers',
      one: '$count couche : $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center avec $count corps en orbite : $bodies',
      one: '$center avec $count corps en orbite : $bodies',
    );
    return '$_temp0';
  }

  @override
  String sciUnitEquals(String amount, String meaning) {
    return '$amount équivaut à $meaning';
  }

  @override
  String sciFieldSummary(String field, String label) {
    return '$field : $label';
  }

  @override
  String sciStrength(String value) {
    return 'intensité $value';
  }

  @override
  String get sciFieldRotation => 'Champ rotationnel';

  @override
  String get sciFieldSource => 'Champ source';

  @override
  String get sciFieldSink => 'Champ puits';

  @override
  String get sciFieldSaddle => 'Champ en selle';

  @override
  String get sciFieldShear => 'Champ de cisaillement';

  @override
  String get sciFieldUniform => 'Champ uniforme';

  @override
  String get sciFieldOther => 'Champ vectoriel';

  @override
  String sciFrequency(String value) {
    return 'fréquence $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'amplitude $value';
  }

  @override
  String get sciWaveSine => 'Onde sinusoïdale';

  @override
  String get sciWaveSquare => 'Onde carrée';

  @override
  String get sciWaveSawtooth => 'Onde en dents de scie';

  @override
  String get sciWavePulse => 'Train d’impulsions';

  @override
  String get sciWaveDecay => 'Onde amortie';

  @override
  String get sciWaveChirp => 'Chirp';

  @override
  String get sciWaveOther => 'Onde';

  @override
  String get navHome => 'Accueil';

  @override
  String get filterTopics => 'Filtrer par sujet';

  @override
  String filterTopicsOn(String name) {
    return 'Filtrer par sujet, actuellement : $name';
  }
}
