// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get feedHot => 'Populares';

  @override
  String get feedHotSubtitle => 'Lo más popular en alphaXiv';

  @override
  String get feedTrending => 'Tendencias';

  @override
  String get feedTrendingSubtitle => 'Votos en Hugging Face';

  @override
  String get feedNew => 'Nuevos';

  @override
  String get feedNewSubtitle => 'Publicados esta semana';

  @override
  String get feedForYou => 'Para ti';

  @override
  String get feedForYouSubtitle => 'Elegidos según tus me gusta';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'Todos los reels de $archive, primero los más nuevos';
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
  String get trackAll => 'Todo';

  @override
  String get trackAi => 'IA';

  @override
  String get trackSecurity => 'Seguridad';

  @override
  String get trackCloud => 'Nube';

  @override
  String get trackApps => 'Apps y software';

  @override
  String get trackRobotics => 'Robótica';

  @override
  String get trackScience => 'Ciencia';

  @override
  String get archiveAll => 'Todos los temas';

  @override
  String get archiveCs => 'Informática';

  @override
  String get archiveMath => 'Matemáticas';

  @override
  String get archivePhysics => 'Física';

  @override
  String get archiveQBio => 'Biología cuantitativa';

  @override
  String get archiveQFin => 'Finanzas cuantitativas';

  @override
  String get archiveStat => 'Estadística';

  @override
  String get archiveEess => 'Ingeniería eléctrica y de sistemas';

  @override
  String get archiveEcon => 'Economía';

  @override
  String get youSignIn => 'Tú (iniciar sesión)';

  @override
  String youSignedInAs(String name) {
    return 'Tú, con sesión iniciada como $name';
  }

  @override
  String get savedReels => 'Reels guardados';

  @override
  String get offlineDemo => 'Demo sin conexión: reels de ejemplo';

  @override
  String get loadingReels => 'Cargando reels';

  @override
  String get loadFailed =>
      'No se pudieron cargar los reels. Revisa tu conexión.';

  @override
  String get noReels => 'Aún no hay reels aquí.';

  @override
  String get retry => 'Reintentar';

  @override
  String get retryLoadingReels => 'Volver a cargar los reels';

  @override
  String get cancel => 'Cancelar';

  @override
  String get remove => 'Quitar';

  @override
  String removeInterestTitle(String title) {
    return '¿Quitar $title?';
  }

  @override
  String get removeInterestBody => 'Puedes volver a elegirlo desde su enlace.';

  @override
  String removeInterestTooltip(String title) {
    return 'Quitar $title';
  }

  @override
  String get pushPromptTitle => '¿Recibir el artículo del día?';

  @override
  String get pushPromptBody =>
      'PaperReels puede enviarte una notificación al día con el artículo más destacado. Después, tu teléfono te pedirá permiso. Puedes desactivarla cuando quieras en los ajustes del sistema.';

  @override
  String get notNow => 'Ahora no';

  @override
  String get pushTurnOn => 'Activar';

  @override
  String get pushTurnOnTooltip => 'Activar la notificación diaria';

  @override
  String get backToFeed => 'Volver al feed';

  @override
  String get savedTitle => 'Guardados';

  @override
  String get savedEmpty =>
      'Aún no has guardado nada.\nToca el marcador de un reel para guardarlo aquí.';

  @override
  String openReel(String title) {
    return 'Abrir reel: $title';
  }

  @override
  String get backToSaved => 'Volver a los reels guardados';

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String reelSemantics(String title, String authors) {
    return 'Artículo: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count más',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Escena siguiente';

  @override
  String get previousScene => 'Escena anterior';

  @override
  String get play => 'Reproducir';

  @override
  String get pause => 'Pausar';

  @override
  String get paused => 'En pausa';

  @override
  String sceneOf(int current, int total) {
    return 'Escena $current de $total';
  }

  @override
  String hotRank(int rank) {
    return '#$rank en alphaXiv';
  }

  @override
  String upvotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votos',
      one: '$count voto',
    );
    return '$_temp0';
  }

  @override
  String get voiceOn => 'Voz activada';

  @override
  String get voiceOff => 'Voz desactivada';

  @override
  String noticeLabel(String notice) {
    return 'Aviso: $notice';
  }

  @override
  String get save => 'Guardar';

  @override
  String get unsave => 'Quitar de guardados';

  @override
  String get share => 'Compartir';

  @override
  String get like => 'Me gusta';

  @override
  String get unlike => 'Quitar me gusta';

  @override
  String readOn(String source) {
    return 'Leer en $source';
  }

  @override
  String get sourcePaper => 'Artículo';

  @override
  String get discussOnAlphaxiv => 'Comentar en alphaXiv';

  @override
  String get endOfReel =>
      'Fin del reel. Desliza hacia arriba para ver el siguiente artículo';

  @override
  String get swipeUp => 'Desliza hacia arriba para ver el siguiente artículo';

  @override
  String get reelInEnglish => 'Se muestra en inglés';

  @override
  String get signInTitle => 'Inicia sesión en PaperReels';

  @override
  String get signInIntro =>
      'Opcional. Todo funciona sin cuenta. Al iniciar sesión, tus artículos guardados se sincronizan, tus me gusta mejoran “Para ti” y recibes una notificación diaria con el artículo más destacado.';

  @override
  String get checkingSignIn => 'Comprobando las opciones de inicio de sesión';

  @override
  String get signInNotReady =>
      'Estamos preparando el inicio de sesión. Por ahora, tus me gusta y tus artículos guardados se quedan en este dispositivo.';

  @override
  String get continueWithApple => 'Continuar con Apple';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get continueWithEmail => 'Continuar con correo';

  @override
  String get emailAddress => 'Correo electrónico';

  @override
  String get sendCode => 'Enviarme un código';

  @override
  String get enterValidEmail => 'Escribe un correo electrónico válido.';

  @override
  String codeSent(String email) {
    return 'Enviamos un código de 6 dígitos a $email.';
  }

  @override
  String get codeLabel => 'Código de 6 dígitos';

  @override
  String get verifyAndSignIn => 'Verificar e iniciar sesión';

  @override
  String get enterCode => 'Escribe el código de 6 dígitos.';

  @override
  String get otherSignInOptions => 'Otras formas de iniciar sesión';

  @override
  String get otherOptions => 'Otras opciones';

  @override
  String errorLine(String message) {
    return 'Error: $message';
  }

  @override
  String get errorBadCode =>
      'Ese código no es correcto. Revísalo e inténtalo de nuevo.';

  @override
  String get errorTooManyTries => 'Demasiados intentos. Pide un código nuevo.';

  @override
  String get errorNetwork =>
      'Sin conexión. Revisa tu internet e inténtalo de nuevo.';

  @override
  String get errorMailNotConfigured =>
      'El inicio de sesión con correo no está disponible ahora.';

  @override
  String get errorGeneric => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get youTitle => 'Tú';

  @override
  String signedInAs(String name) {
    return 'Sesión iniciada como $name';
  }

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Se eliminarán de nuestros servidores tu cuenta, tus artículos guardados sincronizados, tus me gusta y tu configuración de notificaciones.';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get deleteForeverTitle => 'Esto no se puede deshacer';

  @override
  String get deleteForeverBody =>
      'Tu cuenta y sus datos se eliminarán para siempre. ¿Eliminarla ahora?';

  @override
  String get deleteForever => 'Eliminar para siempre';

  @override
  String get language => 'Idioma';

  @override
  String languageRowLabel(String name) {
    return 'Idioma: $name';
  }

  @override
  String get welcomePickedForYou => 'Elegido para ti';

  @override
  String welcomePickedFor(String audience) {
    return 'Elegido para $audience';
  }

  @override
  String get welcomeDefaultHeadline =>
      'Investigación nueva en reels de 30 segundos.';

  @override
  String get welcomeChangeAnytime => 'Puedes cambiarlo cuando quieras.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'Quitar $title de mis feeds';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'Mantener $title';
  }

  @override
  String get gotIt => 'Entendido';

  @override
  String get getAppText => 'PaperReels es mejor en la app';

  @override
  String get getApp => 'Descargar la app';

  @override
  String get dismiss => 'Cerrar';

  @override
  String get updateTitle => 'Actualiza PaperReels';

  @override
  String get updateDefaultMessage =>
      'Hay una nueva versión de PaperReels disponible.';

  @override
  String updateBanner(String message) {
    return 'Actualización disponible. $message';
  }

  @override
  String get dismissUpdate => 'Cerrar el aviso de actualización';

  @override
  String get updateReload => 'Recargar';

  @override
  String get updateOpenStore => 'Abrir la tienda';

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
  String get coreWhyKicker => 'Por qué importa';

  @override
  String coreWhySummary(String text) {
    return 'Por qué importa: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Cita: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Cita: $text — de $by';
  }

  @override
  String get coreBefore => 'Antes';

  @override
  String get coreAfter => 'Después';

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
  String get storyHintTapAnswer => 'Toca una respuesta';

  @override
  String get storyQuizTheAnswer => 'La respuesta';

  @override
  String get storyQuizCorrect => '¡Correcto!';

  @override
  String get storyQuizNotQuite => 'Casi';

  @override
  String get storyOptionCorrect => 'correcta';

  @override
  String get storyOptionWrong => 'incorrecta';

  @override
  String get storyOptionPicked => 'tu elección';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'Verdadero';

  @override
  String get storyFalse => 'Falso';

  @override
  String get storyTagTrueFalse => '¿Verdadero o falso?';

  @override
  String get storyHintTapTrueFalse => 'Toca Verdadero o Falso';

  @override
  String get storyItIsTrue => 'Es verdad';

  @override
  String get storyItIsFalse => 'Es falso';

  @override
  String get storyTagPoll => 'Tu opinión';

  @override
  String get storyHintTapVote => 'Toca para votar';

  @override
  String get storyPollLocal => 'Tu voto se queda en este dispositivo';

  @override
  String get storyTagGuess => 'Adivina el número';

  @override
  String get storyHintDragLock => 'Desliza y confirma';

  @override
  String get storyYourGuess => 'Tu estimación';

  @override
  String get storyLockInGuess => 'Confirmar mi estimación';

  @override
  String get storyLockIn => 'Confirmar';

  @override
  String get storyRealNumber => 'La cifra real';

  @override
  String get storySpotOn => '¡Exacto!';

  @override
  String storyGuessOff(String amount) {
    return '$amount de diferencia';
  }

  @override
  String get storyTagFlipCard => 'Dale la vuelta';

  @override
  String get storyHintTapCard => 'Toca la tarjeta';

  @override
  String storyCardFront(String text) {
    return 'Frente de la tarjeta: $text. Toca para girarla.';
  }

  @override
  String storyCardBack(String text) {
    return 'Reverso de la tarjeta: $text. Toca para girarla.';
  }

  @override
  String get storyQuestion => 'Pregunta';

  @override
  String get storyAnswer => 'Respuesta';

  @override
  String get storyHintTapAnswerReveal => 'Toca para ver la respuesta';

  @override
  String get storyTagBeforeNow => 'Antes y ahora';

  @override
  String get storyHintDragHandle => 'Arrastra el control';

  @override
  String storyVersus(String before, String after) {
    return '$before frente a $after';
  }

  @override
  String get storyTagSideBySide => 'Lado a lado';

  @override
  String get storyHintTapSide => 'Toca un lado para destacarlo';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Sorpresa';

  @override
  String get storyHintTapOpen => 'Toca para abrir';

  @override
  String storyClosedGift(String teaser) {
    return 'Regalo cerrado: $teaser. Toca para abrirlo.';
  }

  @override
  String get storyTagRecap => 'Resumen';

  @override
  String get storyHintShowAll => 'Toca para ver todo';

  @override
  String get storyTagDidYouKnow => '¿Sabías que…?';

  @override
  String get storyHintTapMore => 'Toca para ver más';

  @override
  String get storyTagNextStep => 'Siguiente paso';

  @override
  String get storyNextRead => 'Leer';

  @override
  String get storyNextTry => 'Probar';

  @override
  String get storyNextAsk => 'Preguntar';

  @override
  String get storyNextShare => 'Compartir';

  @override
  String get storyTagDialogue => 'Debate científico';

  @override
  String get storyHintNextLine => 'Toca para la siguiente frase';

  @override
  String get storyResearcher => 'Investigador';

  @override
  String get storySkeptic => 'Escéptico';

  @override
  String get storyTagHeadline => 'Titular';

  @override
  String get storyTagTakeaway => 'Lo esencial';

  @override
  String get storyTagHotTake => 'Opinión polémica';

  @override
  String get storyHintVerdict => 'Toca para ver el veredicto';

  @override
  String get storyVerdictSupported => 'El artículo lo respalda';

  @override
  String get storyVerdictUnsupported => 'El artículo no lo respalda';

  @override
  String get storyVerdictPartly => 'Solo lo respalda en parte';

  @override
  String get storyTagCountdown => 'Cuenta regresiva';

  @override
  String get storyHintSkip => 'Toca para saltar';

  @override
  String get storyTagBoom => '¡Bum!';

  @override
  String get storyHintBurst => 'Toca para repetir';

  @override
  String get explainKickerDefinition => 'Definición';

  @override
  String explainForExample(String example) {
    return 'Por ejemplo: $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogía';

  @override
  String get explainIsLike => 'es como';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing es como $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'En palabras simples';

  @override
  String explainQuoted(String text) {
    return '“$text”';
  }

  @override
  String get explainKickerTldr => 'En resumen';

  @override
  String get explainKickerFaq => 'Duda frecuente';

  @override
  String get explainFaqQ => 'P';

  @override
  String get explainFaqA => 'R';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Pregunta: $question Respuesta: $answer';
  }

  @override
  String get explainKickerGlossary => 'Glosario';

  @override
  String get explainKickerMythFact => 'Mito o realidad';

  @override
  String get explainMyth => 'Mito';

  @override
  String get explainFact => 'Realidad';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Mito: $myth. Realidad: $fact';
  }

  @override
  String get explainKickerProsCons => 'Pros y contras';

  @override
  String get explainPros => 'Pros';

  @override
  String get explainCons => 'Contras';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Pros: $pros. Contras: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Causa y efecto';

  @override
  String get explainCause => 'Causa';

  @override
  String get explainEffect => 'Efecto';

  @override
  String explainCauseLine(String text) {
    return 'Causa: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Efecto: $text';
  }

  @override
  String get explainKickerMatrix => 'Matriz 2×2';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Eje vertical: $y. Eje horizontal: $x. Las cuatro casillas, en orden de lectura: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'Destacada: $cell.';
  }

  @override
  String get explainKickerVenn => 'En común';

  @override
  String explainVennOnly(String name) {
    return 'Solo $name';
  }

  @override
  String get explainVennBoth => 'Ambos';

  @override
  String get explainKickerChecklist => 'Lista de control';

  @override
  String get explainDone => 'hecho';

  @override
  String get explainToDo => 'pendiente';

  @override
  String get explainNotDone => 'sin hacer';

  @override
  String get explainKickerFlowchart => 'Diagrama de flujo';

  @override
  String get explainYes => 'Sí';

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
    return '$title. Inicio: $start. Pregunta: $question Sí: $yes. No: $no';
  }

  @override
  String get explainKickerPipeline => 'Proceso';

  @override
  String explainStage(int number, String name) {
    return 'etapa $number, $name';
  }

  @override
  String get explainKickerLayers => 'Capas';

  @override
  String get explainLayersTop => 'Arriba';

  @override
  String get explainLayersBase => 'Base';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, de arriba a la base: $layers';
  }

  @override
  String get explainKickerTree => 'Árbol';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root se divide en $branches';
  }

  @override
  String get explainKickerCycle => 'Ciclo';

  @override
  String explainCycleBackTo(int first) {
    return 'Y de vuelta a $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages, y de vuelta a $first';
  }

  @override
  String get explainKickerTimeline => 'Cronología';

  @override
  String get metaVenuePeerReviewed => 'Revista con revisión por pares';

  @override
  String get metaVenuePreprint => 'Preprint, aún sin revisión por pares';

  @override
  String get metaVenueConference => 'Artículo de congreso';

  @override
  String get metaVenueThesis => 'Tesis';

  @override
  String metaLinkLabel(String label) {
    return '$label, se abre en el navegador';
  }

  @override
  String get metaOpensInBrowser => 'Se abre en tu navegador';

  @override
  String get metaDatasetPublic => 'Público: puedes descargarlo';

  @override
  String get metaDatasetOnRequest => 'Disponible previa solicitud';

  @override
  String get metaDatasetPrivate => 'No es público';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Limitación: $headline. $detail';
  }

  @override
  String get metaReproQuestion => '¿Se puede reproducir?';

  @override
  String get metaReproReleased => 'Código publicado';

  @override
  String get metaReproPartial => 'Publicado en parte';

  @override
  String get metaReproNotReleased => 'No publicado';

  @override
  String metaEthicsSummary(String note) {
    return 'Ética: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Artículo $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Recuentos en $unit';
  }

  @override
  String chartAcross(String label) {
    return 'Eje horizontal: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Valores en $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'inicio $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'ahora $value';
  }

  @override
  String get chartHollowDot => 'Punto hueco: un punto sin nombre';

  @override
  String chartRange(String value, String low, String high) {
    return '$value ($low a $high)';
  }

  @override
  String chartRangeUnit(String value, String low, String high, String unit) {
    return '$value ($low a $high) $unit';
  }

  @override
  String chartDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'sube',
      'down': 'baja',
      'other': 'sin cambios',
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
      'up': '$last, sube desde $first. Tendencia: $trend',
      'down': '$last, baja desde $first. Tendencia: $trend',
      'other': '$last, sin cambios desde $first. Tendencia: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel frente a $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value en una escala de $min a $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent por ciento $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled de cada 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'sube de $from a $to',
      'down': 'baja de $from a $to',
      'other': 'sin cambios de $from a $to',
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
      'up': 'sube $change, de $from a $to',
      'down': 'baja $change, de $from a $to',
      'other': 'sin cambios: de $from a $to',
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
      other: '$kind con $count partes: $parts',
      one: '$kind con $count parte: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Célula animal';

  @override
  String get sciCellBacterium => 'Bacteria';

  @override
  String get sciCellNeuron => 'Neurona';

  @override
  String get sciCellVirus => 'Virus';

  @override
  String get sciCellGeneric => 'Célula';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Circuito en serie de $count componentes: $parts',
      one: 'Circuito en serie de $count componente: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'resistencia';

  @override
  String get sciPartCapacitor => 'condensador';

  @override
  String get sciPartInductor => 'inductor';

  @override
  String get sciPartBattery => 'batería';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'interruptor';

  @override
  String get sciPartGround => 'tierra';

  @override
  String get sciPartOpamp => 'amplificador operacional';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel frente a $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel frente a $xLabel, regiones $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker está en $region';
  }

  @override
  String sciMean(String value) {
    return 'media $value';
  }

  @override
  String sciSpread(String value) {
    return 'dispersión $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Distribución normal de $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Distribución asimétrica a la derecha de $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Distribución asimétrica a la izquierda de $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Distribución bimodal de $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Distribución uniforme de $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Distribución de cola pesada de $label';
  }

  @override
  String sciDistOther(String label) {
    return 'Distribución de $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol es $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'Triángulo';

  @override
  String get sciShapeRectangle => 'Rectángulo';

  @override
  String get sciShapeCircle => 'Círculo';

  @override
  String get sciShapePentagon => 'Pentágono';

  @override
  String get sciShapeHexagon => 'Hexágono';

  @override
  String get sciShapeCube => 'Cubo';

  @override
  String sciMagnitudeSummary(String items) {
    return 'En escala logarítmica: $items';
  }

  @override
  String get sciLogScaleNote => 'escala log: cada marca es ×10';

  @override
  String get sciRegionNorthAmerica => 'América del Norte';

  @override
  String get sciRegionSouthAmerica => 'América del Sur';

  @override
  String get sciRegionEurope => 'Europa';

  @override
  String get sciRegionAfrica => 'África';

  @override
  String get sciRegionAsia => 'Asia';

  @override
  String get sciRegionOceania => 'Oceanía';

  @override
  String get sciRegionWorld => 'Mundial';

  @override
  String sciMapSummary(int count, String places) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares: $places',
      one: '$count lugar: $places',
    );
    return '$_temp0';
  }

  @override
  String sciMatrixSummary(int rows, int cols, String cells) {
    return 'Matriz de $rows por $cols: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'fila $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos en cadena: $atoms',
      one: '$count átomo en cadena: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos en anillo: $atoms',
      one: '$count átomo en anillo: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos en estrella: $atoms',
      one: '$count átomo en estrella: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeAtoms(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos: $atoms',
      one: '$count átomo: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkNodes(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodos: $names',
      one: '$count nodo: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count enlaces: $links',
      one: '$count enlace: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return 'de $nodeA a $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capas: $layers',
      one: '$count capa: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center con $count cuerpos en órbita: $bodies',
      one: '$center con $count cuerpo en órbita: $bodies',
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
    return 'intensidad $value';
  }

  @override
  String get sciFieldRotation => 'Campo rotacional';

  @override
  String get sciFieldSource => 'Campo fuente';

  @override
  String get sciFieldSink => 'Campo sumidero';

  @override
  String get sciFieldSaddle => 'Campo de silla';

  @override
  String get sciFieldShear => 'Campo de cizalla';

  @override
  String get sciFieldUniform => 'Campo uniforme';

  @override
  String get sciFieldOther => 'Campo vectorial';

  @override
  String sciFrequency(String value) {
    return 'frecuencia $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'amplitud $value';
  }

  @override
  String get sciWaveSine => 'Onda sinusoidal';

  @override
  String get sciWaveSquare => 'Onda cuadrada';

  @override
  String get sciWaveSawtooth => 'Onda de diente de sierra';

  @override
  String get sciWavePulse => 'Onda de pulsos';

  @override
  String get sciWaveDecay => 'Onda amortiguada';

  @override
  String get sciWaveChirp => 'Señal chirp';

  @override
  String get sciWaveOther => 'Onda';

  @override
  String get navHome => 'Inicio';

  @override
  String get filterTopics => 'Filtrar por tema';

  @override
  String filterTopicsOn(String name) {
    return 'Filtrar por tema, ahora: $name';
  }
}
