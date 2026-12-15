// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get feedHot => 'Em alta';

  @override
  String get feedHotSubtitle => 'Em alta no alphaXiv';

  @override
  String get feedTrending => 'Tendências';

  @override
  String get feedTrendingSubtitle => 'Votos no Hugging Face';

  @override
  String get feedNew => 'Novos';

  @override
  String get feedNewSubtitle => 'Publicados nesta semana';

  @override
  String get feedForYou => 'Para você';

  @override
  String get feedForYouSubtitle => 'Escolhidos com base nas suas curtidas';

  @override
  String feedArchiveSubtitle(String archive) {
    return 'Todos os reels de $archive, os mais novos primeiro';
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
  String get trackAll => 'Tudo';

  @override
  String get trackAi => 'IA';

  @override
  String get trackSecurity => 'Segurança';

  @override
  String get trackCloud => 'Nuvem';

  @override
  String get trackApps => 'Apps e software';

  @override
  String get trackRobotics => 'Robótica';

  @override
  String get trackScience => 'Ciência';

  @override
  String get archiveAll => 'Todos os temas';

  @override
  String get archiveCs => 'Computação';

  @override
  String get archiveMath => 'Matemática';

  @override
  String get archivePhysics => 'Física';

  @override
  String get archiveQBio => 'Biologia quantitativa';

  @override
  String get archiveQFin => 'Finanças quantitativas';

  @override
  String get archiveStat => 'Estatística';

  @override
  String get archiveEess => 'Engenharia elétrica e de sistemas';

  @override
  String get archiveEcon => 'Economia';

  @override
  String get youSignIn => 'Você (entrar)';

  @override
  String youSignedInAs(String name) {
    return 'Você (conta: $name)';
  }

  @override
  String get savedReels => 'Reels salvos';

  @override
  String get offlineDemo => 'Demo offline — reels de exemplo';

  @override
  String get loadingReels => 'Carregando reels';

  @override
  String get loadFailed =>
      'Não foi possível carregar os reels. Verifique sua conexão.';

  @override
  String get noReels => 'Ainda não há reels aqui.';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get retryLoadingReels => 'Carregar os reels de novo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get remove => 'Remover';

  @override
  String removeInterestTitle(String title) {
    return 'Remover $title?';
  }

  @override
  String get removeInterestBody => 'Você pode escolher de novo pelo link.';

  @override
  String removeInterestTooltip(String title) {
    return 'Remover $title';
  }

  @override
  String get pushPromptTitle => 'Receber o artigo do dia?';

  @override
  String get pushPromptBody =>
      'O PaperReels pode enviar uma notificação por dia com o artigo em destaque. Em seguida, seu celular vai pedir permissão. Você pode desativar quando quiser nas configurações do sistema.';

  @override
  String get notNow => 'Agora não';

  @override
  String get pushTurnOn => 'Ativar';

  @override
  String get pushTurnOnTooltip => 'Ativar a notificação diária';

  @override
  String get backToFeed => 'Voltar ao feed';

  @override
  String get savedTitle => 'Salvos';

  @override
  String get savedEmpty =>
      'Nada salvo ainda.\nToque no marcador de um reel para salvá-lo aqui.';

  @override
  String openReel(String title) {
    return 'Abrir reel: $title';
  }

  @override
  String get backToSaved => 'Voltar aos reels salvos';

  @override
  String get linkCopied => 'Link copiado';

  @override
  String reelSemantics(String title, String authors) {
    return 'Artigo: $title. $authors';
  }

  @override
  String authorsMore(String authors, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$authors +$count outros',
      one: '$authors +$count outro',
    );
    return '$_temp0';
  }

  @override
  String get nextScene => 'Próxima cena';

  @override
  String get previousScene => 'Cena anterior';

  @override
  String get play => 'Reproduzir';

  @override
  String get pause => 'Pausar';

  @override
  String get paused => 'Pausado';

  @override
  String sceneOf(int current, int total) {
    return 'Cena $current de $total';
  }

  @override
  String hotRank(int rank) {
    return '#$rank no alphaXiv';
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
  String get voiceOn => 'Voz ativada';

  @override
  String get voiceOff => 'Voz desativada';

  @override
  String noticeLabel(String notice) {
    return 'Aviso: $notice';
  }

  @override
  String get save => 'Salvar';

  @override
  String get unsave => 'Remover dos salvos';

  @override
  String get share => 'Compartilhar';

  @override
  String get like => 'Curtir';

  @override
  String get unlike => 'Descurtir';

  @override
  String readOn(String source) {
    return 'Ler em $source';
  }

  @override
  String get sourcePaper => 'Artigo';

  @override
  String get discussOnAlphaxiv => 'Discutir no alphaXiv';

  @override
  String get endOfReel =>
      'Fim do reel. Deslize para cima para ver o próximo artigo';

  @override
  String get swipeUp => 'Deslize para cima para ver o próximo artigo';

  @override
  String get reelInEnglish => 'Exibido em inglês';

  @override
  String get signInTitle => 'Entrar no PaperReels';

  @override
  String get signInIntro =>
      'Opcional. Tudo funciona sem conta. Ao entrar, seus artigos salvos são sincronizados, suas curtidas melhoram o “Para você” e você recebe uma notificação diária com o artigo em destaque.';

  @override
  String get checkingSignIn => 'Verificando as opções de login';

  @override
  String get signInNotReady =>
      'O login está sendo configurado. Por enquanto, suas curtidas e seus artigos salvos ficam neste dispositivo.';

  @override
  String get continueWithApple => 'Continuar com a Apple';

  @override
  String get continueWithGoogle => 'Continuar com o Google';

  @override
  String get continueWithEmail => 'Continuar com e-mail';

  @override
  String get emailAddress => 'Endereço de e-mail';

  @override
  String get sendCode => 'Enviar um código';

  @override
  String get enterValidEmail => 'Digite um e-mail válido.';

  @override
  String codeSent(String email) {
    return 'Enviamos um código de 6 dígitos para $email.';
  }

  @override
  String get codeLabel => 'Código de 6 dígitos';

  @override
  String get verifyAndSignIn => 'Verificar e entrar';

  @override
  String get enterCode => 'Digite o código de 6 dígitos.';

  @override
  String get otherSignInOptions => 'Outras opções de login';

  @override
  String get otherOptions => 'Outras opções';

  @override
  String errorLine(String message) {
    return 'Erro: $message';
  }

  @override
  String get errorBadCode =>
      'Esse código não está certo. Confira e tente de novo.';

  @override
  String get errorTooManyTries => 'Muitas tentativas. Peça um novo código.';

  @override
  String get errorNetwork =>
      'Sem conexão. Verifique sua internet e tente de novo.';

  @override
  String get errorMailNotConfigured =>
      'O login por e-mail não está disponível agora.';

  @override
  String get errorGeneric => 'Algo deu errado. Tente de novo.';

  @override
  String get youTitle => 'Você';

  @override
  String signedInAs(String name) {
    return 'Conta conectada: $name';
  }

  @override
  String get signOut => 'Sair';

  @override
  String get deleteAccount => 'Excluir conta';

  @override
  String get deleteAccountTitle => 'Excluir sua conta?';

  @override
  String get deleteAccountBody =>
      'Isso remove dos nossos servidores sua conta, os artigos salvos sincronizados, as curtidas e as configurações de notificação.';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get deleteForeverTitle => 'Não dá para desfazer';

  @override
  String get deleteForeverBody =>
      'Sua conta e os dados dela serão excluídos para sempre. Excluir agora?';

  @override
  String get deleteForever => 'Excluir para sempre';

  @override
  String get language => 'Idioma';

  @override
  String languageRowLabel(String name) {
    return 'Idioma: $name';
  }

  @override
  String get welcomePickedForYou => 'Escolhido para você';

  @override
  String welcomePickedFor(String audience) {
    return 'Escolhido para $audience';
  }

  @override
  String get welcomeDefaultHeadline =>
      'Pesquisas recentes em reels de 30 segundos.';

  @override
  String get welcomeChangeAnytime => 'Você pode mudar quando quiser.';

  @override
  String welcomeRemoveTooltip(String title) {
    return 'Remover $title dos meus feeds';
  }

  @override
  String welcomeKeepTooltip(String title) {
    return 'Manter $title';
  }

  @override
  String get gotIt => 'Entendi';

  @override
  String get getAppText => 'O PaperReels é melhor no app';

  @override
  String get getApp => 'Baixar o app';

  @override
  String get dismiss => 'Fechar';

  @override
  String get updateTitle => 'Atualize o PaperReels';

  @override
  String get updateDefaultMessage =>
      'Uma nova versão do PaperReels está disponível.';

  @override
  String updateBanner(String message) {
    return 'Atualização disponível. $message';
  }

  @override
  String get dismissUpdate => 'Fechar o aviso de atualização';

  @override
  String get updateReload => 'Recarregar';

  @override
  String get updateOpenStore => 'Abrir a loja';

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
  String get coreWhyKicker => 'Por que importa';

  @override
  String coreWhySummary(String text) {
    return 'Por que importa: $text';
  }

  @override
  String coreQuoteSummary(String text) {
    return 'Citação: $text';
  }

  @override
  String coreQuoteSummaryBy(String text, String by) {
    return 'Citação: $text — de $by';
  }

  @override
  String get coreBefore => 'Antes';

  @override
  String get coreAfter => 'Depois';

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
  String get storyHintTapAnswer => 'Toque em uma resposta';

  @override
  String get storyQuizTheAnswer => 'A resposta';

  @override
  String get storyQuizCorrect => 'Acertou!';

  @override
  String get storyQuizNotQuite => 'Quase';

  @override
  String get storyOptionCorrect => 'correta';

  @override
  String get storyOptionWrong => 'errada';

  @override
  String get storyOptionPicked => 'sua escolha';

  @override
  String storyOptionLabel(String letter, String text) {
    return '$letter. $text';
  }

  @override
  String storyOptionLabelState(String letter, String text, String state) {
    return '$letter. $text, $state';
  }

  @override
  String get storyTrue => 'Verdadeiro';

  @override
  String get storyFalse => 'Falso';

  @override
  String get storyTagTrueFalse => 'Verdadeiro ou falso?';

  @override
  String get storyHintTapTrueFalse => 'Toque em Verdadeiro ou Falso';

  @override
  String get storyItIsTrue => 'É verdade';

  @override
  String get storyItIsFalse => 'É falso';

  @override
  String get storyTagPoll => 'Sua opinião';

  @override
  String get storyHintTapVote => 'Toque para votar';

  @override
  String get storyPollLocal => 'Seu voto fica neste dispositivo';

  @override
  String get storyTagGuess => 'Adivinhe o número';

  @override
  String get storyHintDragLock => 'Arraste e confirme';

  @override
  String get storyYourGuess => 'Seu palpite';

  @override
  String get storyLockInGuess => 'Confirmar meu palpite';

  @override
  String get storyLockIn => 'Confirmar';

  @override
  String get storyRealNumber => 'O número certo';

  @override
  String get storySpotOn => 'Na mosca!';

  @override
  String storyGuessOff(String amount) {
    return 'Diferença: $amount';
  }

  @override
  String get storyTagFlipCard => 'Cartão para virar';

  @override
  String get storyHintTapCard => 'Toque no cartão';

  @override
  String storyCardFront(String text) {
    return 'Frente do cartão: $text. Toque para virar.';
  }

  @override
  String storyCardBack(String text) {
    return 'Verso do cartão: $text. Toque para virar.';
  }

  @override
  String get storyQuestion => 'Pergunta';

  @override
  String get storyAnswer => 'Resposta';

  @override
  String get storyHintTapAnswerReveal => 'Toque para ver a resposta';

  @override
  String get storyTagBeforeNow => 'Antes e agora';

  @override
  String get storyHintDragHandle => 'Arraste o controle';

  @override
  String storyVersus(String before, String after) {
    return '$before versus $after';
  }

  @override
  String get storyTagSideBySide => 'Lado a lado';

  @override
  String get storyHintTapSide => 'Toque em um lado para destacá-lo';

  @override
  String get storyVs => 'VS';

  @override
  String get storyTagSurprise => 'Surpresa';

  @override
  String get storyHintTapOpen => 'Toque para abrir';

  @override
  String storyClosedGift(String teaser) {
    return 'Presente fechado: $teaser. Toque para abrir.';
  }

  @override
  String get storyTagRecap => 'Resumo';

  @override
  String get storyHintShowAll => 'Toque para ver tudo';

  @override
  String get storyTagDidYouKnow => 'Você sabia?';

  @override
  String get storyHintTapMore => 'Toque para ver mais';

  @override
  String get storyTagNextStep => 'Próximo passo';

  @override
  String get storyNextRead => 'Ler';

  @override
  String get storyNextTry => 'Testar';

  @override
  String get storyNextAsk => 'Perguntar';

  @override
  String get storyNextShare => 'Compartilhar';

  @override
  String get storyTagDialogue => 'Cientista vs. cético';

  @override
  String get storyHintNextLine => 'Toque para a próxima fala';

  @override
  String get storyResearcher => 'Pesquisador';

  @override
  String get storySkeptic => 'Cético';

  @override
  String get storyTagHeadline => 'Manchete';

  @override
  String get storyTagTakeaway => 'Para lembrar';

  @override
  String get storyTagHotTake => 'Opinião polêmica';

  @override
  String get storyHintVerdict => 'Toque para ver o veredito';

  @override
  String get storyVerdictSupported => 'O artigo confirma';

  @override
  String get storyVerdictUnsupported => 'O artigo não confirma';

  @override
  String get storyVerdictPartly => 'Só confirma em parte';

  @override
  String get storyTagCountdown => 'Contagem regressiva';

  @override
  String get storyHintSkip => 'Toque para pular';

  @override
  String get storyTagBoom => 'Bum!';

  @override
  String get storyHintBurst => 'Toque para repetir';

  @override
  String get explainKickerDefinition => 'Definição';

  @override
  String explainForExample(String example) {
    return 'Por exemplo: $example';
  }

  @override
  String get explainKickerAnalogy => 'Analogia';

  @override
  String get explainIsLike => 'é como';

  @override
  String explainAnalogySummary(String thing, String analogy, String why) {
    return '$thing é como $analogy. $why';
  }

  @override
  String get explainKickerEli5 => 'Em palavras simples';

  @override
  String explainQuoted(String text) {
    return '“$text”';
  }

  @override
  String get explainKickerTldr => 'Resumindo';

  @override
  String get explainKickerFaq => 'Dúvida frequente';

  @override
  String get explainFaqQ => 'P';

  @override
  String get explainFaqA => 'R';

  @override
  String explainFaqSummary(String question, String answer) {
    return 'Pergunta: $question Resposta: $answer';
  }

  @override
  String get explainKickerGlossary => 'Glossário';

  @override
  String get explainKickerMythFact => 'Mito ou fato';

  @override
  String get explainMyth => 'Mito';

  @override
  String get explainFact => 'Fato';

  @override
  String explainMythFactSummary(String myth, String fact) {
    return 'Mito: $myth. Fato: $fact';
  }

  @override
  String get explainKickerProsCons => 'Prós e contras';

  @override
  String get explainPros => 'Prós';

  @override
  String get explainCons => 'Contras';

  @override
  String explainProsConsSummary(String title, String pros, String cons) {
    return '$title. Prós: $pros. Contras: $cons';
  }

  @override
  String get explainKickerCauseEffect => 'Causa e efeito';

  @override
  String get explainCause => 'Causa';

  @override
  String get explainEffect => 'Efeito';

  @override
  String explainCauseLine(String text) {
    return 'Causa: $text';
  }

  @override
  String explainEffectLine(String text) {
    return 'Efeito: $text';
  }

  @override
  String get explainKickerMatrix => 'Matriz 2×2';

  @override
  String explainMatrixSummary(String y, String x, String cells) {
    return 'Eixo vertical: $y. Eixo horizontal: $x. Os quatro quadros, em ordem de leitura: $cells.';
  }

  @override
  String explainMatrixHighlighted(String cell) {
    return 'Em destaque: $cell.';
  }

  @override
  String get explainKickerVenn => 'Em comum';

  @override
  String explainVennOnly(String name) {
    return 'Só $name';
  }

  @override
  String get explainVennBoth => 'Ambos';

  @override
  String get explainKickerChecklist => 'Checklist';

  @override
  String get explainDone => 'feito';

  @override
  String get explainToDo => 'a fazer';

  @override
  String get explainNotDone => 'não feito';

  @override
  String get explainKickerFlowchart => 'Fluxograma';

  @override
  String get explainYes => 'Sim';

  @override
  String get explainNo => 'Não';

  @override
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  ) {
    return '$title. Início: $start. Pergunta: $question Sim: $yes. Não: $no';
  }

  @override
  String get explainKickerPipeline => 'Processo';

  @override
  String explainStage(int number, String name) {
    return 'etapa $number, $name';
  }

  @override
  String get explainKickerLayers => 'Camadas';

  @override
  String get explainLayersTop => 'Topo';

  @override
  String get explainLayersBase => 'Base';

  @override
  String explainLayersSummary(String title, String layers) {
    return '$title, do topo à base: $layers';
  }

  @override
  String get explainKickerTree => 'Árvore';

  @override
  String explainTreeSummary(String root, String branches) {
    return '$root se divide em $branches';
  }

  @override
  String get explainKickerCycle => 'Ciclo';

  @override
  String explainCycleBackTo(int first) {
    return 'E volta a $first';
  }

  @override
  String explainCycleSummary(String title, String stages, String first) {
    return '$title: $stages, e volta a $first';
  }

  @override
  String get explainKickerTimeline => 'Linha do tempo';

  @override
  String get metaVenuePeerReviewed => 'Revista com revisão por pares';

  @override
  String get metaVenuePreprint => 'Preprint, ainda sem revisão por pares';

  @override
  String get metaVenueConference => 'Artigo de conferência';

  @override
  String get metaVenueThesis => 'Tese';

  @override
  String metaLinkLabel(String label) {
    return '$label, abre no navegador';
  }

  @override
  String get metaOpensInBrowser => 'Abre no seu navegador';

  @override
  String get metaDatasetPublic => 'Público: dá para baixar';

  @override
  String get metaDatasetOnRequest => 'Disponível mediante pedido';

  @override
  String get metaDatasetPrivate => 'Não é público';

  @override
  String metaLimitSummary(String headline, String detail) {
    return 'Limitação: $headline. $detail';
  }

  @override
  String get metaReproQuestion => 'Dá para reproduzir?';

  @override
  String get metaReproReleased => 'Código publicado';

  @override
  String get metaReproPartial => 'Publicado em parte';

  @override
  String get metaReproNotReleased => 'Não publicado';

  @override
  String metaEthicsSummary(String note) {
    return 'Ética: $note';
  }

  @override
  String metaPaperId(String id) {
    return 'Artigo $id';
  }

  @override
  String chartCountsIn(String unit) {
    return 'Contagens em $unit';
  }

  @override
  String chartAcross(String label) {
    return 'Eixo horizontal: $label';
  }

  @override
  String chartValuesIn(String unit) {
    return 'Valores em $unit';
  }

  @override
  String chartSparkStart(String value) {
    return 'início $value';
  }

  @override
  String chartSparkNow(String value) {
    return 'agora $value';
  }

  @override
  String get chartHollowDot => 'Ponto vazado: um ponto sem nome';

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
      'up': 'subiu',
      'down': 'caiu',
      'other': 'sem mudança',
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
      'up': '$last, subiu em relação a $first. Tendência: $trend',
      'down': '$last, caiu em relação a $first. Tendência: $trend',
      'other': '$last, sem mudança em relação a $first. Tendência: $trend',
    });
    return '$_temp0';
  }

  @override
  String chartScatterSummary(String yLabel, String xLabel, String points) {
    return '$yLabel em função de $xLabel: $points';
  }

  @override
  String chartGaugeSummary(String value, String min, String max) {
    return '$value numa escala de $min a $max';
  }

  @override
  String chartPercentSummary(String percent, String label) {
    return '$percent por cento $label';
  }

  @override
  String chartWaffleSummary(String filled, String label) {
    return '$filled em cada 100 $label';
  }

  @override
  String chartDeltaSummary(String direction, String from, String to) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'subiu de $from para $to',
      'down': 'caiu de $from para $to',
      'other': 'sem mudança de $from para $to',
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
      'up': 'subiu $change, de $from para $to',
      'down': 'caiu $change, de $from para $to',
      'other': 'sem mudança: de $from para $to',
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
      other: '$kind com $count partes: $parts',
      one: '$kind com $count parte: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciCellAnimal => 'Célula animal';

  @override
  String get sciCellBacterium => 'Bactéria';

  @override
  String get sciCellNeuron => 'Neurônio';

  @override
  String get sciCellVirus => 'Vírus';

  @override
  String get sciCellGeneric => 'Célula';

  @override
  String sciCircuitSummary(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Circuito em série com $count componentes: $parts',
      one: 'Circuito em série com $count componente: $parts',
    );
    return '$_temp0';
  }

  @override
  String get sciPartResistor => 'resistor';

  @override
  String get sciPartCapacitor => 'capacitor';

  @override
  String get sciPartInductor => 'indutor';

  @override
  String get sciPartBattery => 'bateria';

  @override
  String get sciPartLed => 'LED';

  @override
  String get sciPartSwitch => 'interruptor';

  @override
  String get sciPartGround => 'terra';

  @override
  String get sciPartOpamp => 'amplificador operacional';

  @override
  String sciPlotSummary(String yLabel, String xLabel, String points) {
    return '$yLabel em função de $xLabel: $points';
  }

  @override
  String sciPhaseSummary(String yLabel, String xLabel, String regions) {
    return '$yLabel em função de $xLabel, regiões $regions';
  }

  @override
  String sciPhaseMarker(String marker, String region) {
    return '$marker está em $region';
  }

  @override
  String sciMean(String value) {
    return 'média $value';
  }

  @override
  String sciSpread(String value) {
    return 'dispersão $value';
  }

  @override
  String sciDistNormal(String label) {
    return 'Distribuição normal de $label';
  }

  @override
  String sciDistSkewedRight(String label) {
    return 'Distribuição assimétrica à direita de $label';
  }

  @override
  String sciDistSkewedLeft(String label) {
    return 'Distribuição assimétrica à esquerda de $label';
  }

  @override
  String sciDistBimodal(String label) {
    return 'Distribuição bimodal de $label';
  }

  @override
  String sciDistUniform(String label) {
    return 'Distribuição uniforme de $label';
  }

  @override
  String sciDistHeavyTail(String label) {
    return 'Distribuição de cauda pesada de $label';
  }

  @override
  String sciDistOther(String label) {
    return 'Distribuição de $label';
  }

  @override
  String sciEquationTerm(String symbol, String meaning) {
    return '$symbol é $meaning';
  }

  @override
  String sciGeometrySummary(String shape, String measures) {
    return '$shape: $measures';
  }

  @override
  String get sciShapeTriangle => 'Triângulo';

  @override
  String get sciShapeRectangle => 'Retângulo';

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
    return 'Em escala logarítmica: $items';
  }

  @override
  String get sciLogScaleNote => 'escala log: cada marca vale ×10';

  @override
  String get sciRegionNorthAmerica => 'América do Norte';

  @override
  String get sciRegionSouthAmerica => 'América do Sul';

  @override
  String get sciRegionEurope => 'Europa';

  @override
  String get sciRegionAfrica => 'África';

  @override
  String get sciRegionAsia => 'Ásia';

  @override
  String get sciRegionOceania => 'Oceania';

  @override
  String get sciRegionWorld => 'Mundo todo';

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
    return 'Matriz $rows por $cols: $cells';
  }

  @override
  String sciMatrixRow(int number) {
    return 'linha $number';
  }

  @override
  String sciMoleculeChain(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos em cadeia: $atoms',
      one: '$count átomo em cadeia: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeRing(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos em anel: $atoms',
      one: '$count átomo em anel: $atoms',
    );
    return '$_temp0';
  }

  @override
  String sciMoleculeStar(int count, String atoms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count átomos em estrela: $atoms',
      one: '$count átomo em estrela: $atoms',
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
      other: '$count nós: $names',
      one: '$count nó: $names',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLinks(int count, String links) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ligações: $links',
      one: '$count ligação: $links',
    );
    return '$_temp0';
  }

  @override
  String sciNetworkLink(String nodeA, String nodeB) {
    return '$nodeA para $nodeB';
  }

  @override
  String sciNeuralLayers(int count, String layers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count camadas: $layers',
      one: '$count camada: $layers',
    );
    return '$_temp0';
  }

  @override
  String sciOrbitSummary(int count, String center, String bodies) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$center com $count corpos em órbita: $bodies',
      one: '$center com $count corpo em órbita: $bodies',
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
    return 'intensidade $value';
  }

  @override
  String get sciFieldRotation => 'Campo rotacional';

  @override
  String get sciFieldSource => 'Campo fonte';

  @override
  String get sciFieldSink => 'Campo sumidouro';

  @override
  String get sciFieldSaddle => 'Campo de sela';

  @override
  String get sciFieldShear => 'Campo de cisalhamento';

  @override
  String get sciFieldUniform => 'Campo uniforme';

  @override
  String get sciFieldOther => 'Campo vetorial';

  @override
  String sciFrequency(String value) {
    return 'frequência $value';
  }

  @override
  String sciAmplitude(String value) {
    return 'amplitude $value';
  }

  @override
  String get sciWaveSine => 'Onda senoidal';

  @override
  String get sciWaveSquare => 'Onda quadrada';

  @override
  String get sciWaveSawtooth => 'Onda dente de serra';

  @override
  String get sciWavePulse => 'Onda de pulsos';

  @override
  String get sciWaveDecay => 'Onda amortecida';

  @override
  String get sciWaveChirp => 'Chirp';

  @override
  String get sciWaveOther => 'Onda';

  @override
  String get navHome => 'Início';

  @override
  String get filterTopics => 'Filtrar por tema';

  @override
  String filterTopicsOn(String name) {
    return 'Filtrar por tema, agora: $name';
  }
}
