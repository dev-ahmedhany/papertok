# PaperReels — store listing (Google Play + App Store)

App name: **PaperReels** · id `com.zadcode.paperreels` · publisher **Zad Code**
Ten languages. English (US) is the source and the default listing; the nine translations are under
[Translations](#translations) at the bottom. `python3 tool/store_metadata.py build` writes every locale into `store/`
and `check` validates them (see [Count check](#count-check)).

## Name and short texts

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Research papers as 30-second animated reels. Swipe, listen, learn.` |
| App Store — subtitle | 30 | `Research papers, as reels` |
| App Store — promotional text | 170 | `Research papers from every arXiv topic, retold as 30-second animated reels with voice, in 10 languages. Open a topic from a link. Swipe up, listen, save. No ads.` |
| App Store — keywords | 100 | `research,papers,arxiv,science,ai,study,learn,students,reels,news,alphaxiv,machine learning,reading` |

## Play — full description (max 4000)

```
PaperReels turns research papers into short, animated reels you can understand in about 30 seconds.

Every day, thousands of papers are published. Most are written for specialists. PaperReels picks the ones people are talking about and retells each one in plain English: a hook, the key idea, one number that matters, and why it matters. Then you decide whether to read the real paper.

WHAT YOU GET
• A vertical swipe feed. Swipe up for the next paper, tap to move between scenes, press and hold to pause.
• Three feeds: "Hot on alphaXiv" (most discussed this month), "Trending today" (papers upvoted on Hugging Face) and "New" (submitted to arXiv this week).
• Every arXiv topic: Computer Science, Mathematics, Physics, Statistics, Biology, Economics and more, from the All topics picker, plus AI, Security, Cloud, Apps & Software, Robotics and Science filters.
• Topic links: send a friend a link such as paperreels.zadcode.com/dentistry and the app opens straight on that topic.
• Reels with voice: each reel is read aloud, so you can learn hands-free.
• Ten languages: the app, the reels and the voice in English, Spanish, French, Portuguese, Italian, German, Hindi, Japanese, Chinese and Arabic. A paper that is not translated yet plays in English.
• A daily notification with the top paper of the day (you can turn it off at any time).
• "For you": recommendations that learn from the papers you save and like.
• Saved papers: keep the ones you want to come back to.
• Read the original in one tap: every reel links to the paper on arXiv and to the discussion on alphaXiv.
• Accounts with Google, Apple or email, so your saved papers follow you to a new phone. An account is optional for browsing.
• No ads. No tracking.

WHERE THE PAPERS COME FROM
Paper titles, authors and abstracts come from arXiv. The "Hot" ranking comes from alphaXiv. The "Trending" ranking comes from Hugging Face Daily Papers. PaperReels is an independent app and is not affiliated with or endorsed by arXiv, alphaXiv or Hugging Face.

HONEST ABOUT THE SUMMARIES
The reels are short summaries written with the help of AI from each paper's abstract. The voice is made by AI too (text-to-speech). They simplify, and they can contain mistakes. They are a way to discover papers, not a substitute for reading them. Numbers shown in a reel come from the abstract; check the original paper before relying on them.

YOUR DATA
We collect only what the app needs: your email (and name, if you give it), the papers you save and like, a push-notification token, and crash reports. We never sell data and there is no advertising. You can delete your account and all its data inside the app. Full policy: see the Privacy Policy link on this page.

Built by Zad Code.
```

## Release notes — 1.0.0

Play "What's new" (max 500) and App Store "What's New" (max 4000). App Store Connect does not take release notes
for an app's first version; fastlane deliver skips them there and sends them from the next version on.

```
- Now in 10 languages: the app, the reels and the narration.
- Papers from every arXiv topic, with an All topics picker.
- Open a topic from a link, for example paperreels.zadcode.com/dentistry.
- New reel scenes: charts, step-by-step explainers, quizzes and "did you know" facts.
- Every reel has a voice; a reel without audio now plays silently with its text.
- Easier to read: bigger text and small screens are supported.
- Fixes and speed-ups.
```

## Categories (suggestions)

- Google Play: **Education** (primary). Alternative: News & Magazines.
- App Store: Primary **Education**; secondary **News** (alternative: Reference).
- Tags (Play): Education, Science, Reading.

## Content rating

**Google Play (IARC questionnaire)** — expected result: Everyone / PEGI 3 / ESRB Everyone
- Violence, blood, fear, sexual content, nudity, profanity, drugs, gambling, crude humour: **No**
- Users can interact or exchange content with each other: **No** (no comments, chat or user-generated content)
- Shares user location with others: **No** · Digital purchases: **No** · Unrestricted web access: **No** (links open the paper in the browser)
- Note: papers about security topics are summarised in educational terms only.

**App Store age rating:** all content descriptors **None** → **4+**. Unrestricted web access: No. Made for kids: No (general audience; not directed at children under 13).

## Google Play — Data safety

Data is encrypted in transit (HTTPS). Users can request deletion: **Yes** — in-app (You → Delete account) and via the privacy policy page. No data is sold. No data is shared with third parties for their own use; service providers process data on our behalf (Sentry for crash reports; authentication/notification providers). IP addresses appear only in rate-limit counters (deleted within a minute to a day) and server logs (up to 30 days).

| Data type | Collected | Shared | Purpose | Optional? |
|---|---|---|---|---|
| Personal info → Email address | Yes | No | Account management, authentication | Required only for an account |
| Personal info → Name | Yes | No | Account management, personalisation (greeting) | **Optional** |
| App activity → Other user-generated content (saved/liked papers) | Yes | No | App functionality, personalisation ("For you") | Required only for an account |
| Device or other IDs → push token | Yes | No | App functionality (daily notification) | **Optional** (notifications can be refused) |
| App info and performance → Crash logs, Diagnostics | Yes | No (processor: Sentry) | Analytics (crash fixing), App functionality | Required |
| Device or other IDs → IP address (rate-limit counters, server logs kept up to 30 days) | Yes | No | Fraud prevention, security, and compliance; App functionality | Required |
| Location, contacts, photos, files, health, financial, messages, audio, web browsing history, advertising ID | **No** | – | – | – |

Declarations: Does the app use an advertising ID? **No**. Data used for tracking? **No**. Account creation: **Yes**, methods Google, Apple, email; account deletion URL: https://paperreels.zadcode.com/delete-account/ (also https://paperreels.zadcode.com/privacy/#delete-your-data).

## App Store — App Privacy ("nutrition label")

**Data used to track you: None.** (No ads, no data brokers, no cross-app linking.)

| Category | Data | Linked to you | Used for |
|---|---|---|---|
| Contact Info | Email address, Name (optional) | Yes | App functionality (account) |
| User Content | Saved and liked papers (**Other User Content**) | Yes | App functionality, Personalisation |
| Identifiers | Device token for push (**Device ID**) | Yes | App functionality (notifications) |
| Diagnostics | Crash data, performance data | **No** (not linked) | App functionality / diagnostics |
| Identifiers | IP address in rate-limit counters and server logs (**Device ID**) | **No** (not linked to an account) | App functionality (security, abuse prevention) |

Not collected: location, contacts, browsing history, search history, purchases, health, financial, sensitive info, usage data for analytics.
Sign in with Apple is offered because Google sign-in is offered (App Store rule 4.8). Account deletion is available in-app (rule 5.1.1(v)). Add the Privacy Policy URL (needs the final public URL of `docs/privacy-policy.md`) and a support URL.

## Still needed from the presenter

- Support email: support@zadcode.com. Privacy URL: https://paperreels.zadcode.com/privacy/. Support URL: https://paperreels.zadcode.com/support/.
- Confirm the list of service providers (auth, push, hosting) once agent 4's store build is final, and update Data safety if it adds anything.

## Count check

Run `python3 tool/store_metadata.py check` (the CI job store-listing does). For every locale it checks:
- the limits: Play title 30, short description 80, full description 4000, release notes 500; App Store name 30,
  subtitle 30, promotional text 170, description 4000, release notes 4000, all in characters; App Store keywords
  100 **bytes** of UTF-8 (a Chinese, Japanese or Hindi character is 3 bytes, an Arabic one 2);
- the wording: never "TikTok", never "one minute" in any language (the reels are 30 seconds); the name is PaperReels;
  the full description names arXiv and a topic link (paperreels.zadcode.com/dentistry);
- the locale codes are ones fastlane accepts, and every generated file in `store/` is present and up to date, with
  no stale ones left over;
- the screenshot captions in `store/screenshot-captions.json`.

`python3 docs/check-listing.py` still prints the length of every table row against its limit.

## Translations

The same fields for each language. Write for the market, not word for word. Keep "PaperReels" and the arXiv,
alphaXiv and Hugging Face names; reels are 30 seconds; mention every arXiv topic, the topic links and the voice.

| Language | Google Play | App Store Connect |
|---|---|---|
| en English (source) | en-US | en-US |
| es Español | es-ES | es-ES |
| fr Français | fr-FR | fr-FR |
| pt Português (Brasil) | pt-BR | pt-BR |
| it Italiano | it-IT | it |
| de Deutsch | de-DE | de-DE |
| hi हिन्दी | hi-IN | hi |
| ja 日本語 | ja-JP | ja |
| zh 中文 (简体) | zh-CN | zh-Hans |
| ar العربية | ar | ar-SA |

### es · Español

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Artículos científicos en reels de 30 segundos. Desliza, escucha y aprende.` |
| App Store — subtitle | 30 | `La ciencia, en reels` |
| App Store — promotional text | 170 | `Artículos de todos los temas de arXiv en reels animados de 30 segundos, con voz y en tu idioma. Abre un tema desde un enlace. Desliza, escucha, guarda. Sin anuncios.` |
| App Store — keywords | 100 | `ciencia,investigación,artículos,arxiv,estudiar,aprender,universidad,ia,divulgación,física` |

#### Full description

```
PaperReels convierte artículos científicos en reels cortos y animados que entiendes en unos 30 segundos.

Cada día se publican miles de artículos científicos, casi siempre escritos para especialistas. PaperReels elige aquellos de los que todo el mundo habla y los cuenta con palabras sencillas: un gancho, la idea clave, la cifra que importa y por qué importa. Después, tú decides si leer el artículo original.

QUÉ ENCONTRARÁS
• Un feed vertical: desliza hacia arriba para pasar al siguiente artículo, toca para avanzar entre escenas y mantén pulsado para pausar.
• Tres feeds: lo más comentado del mes en alphaXiv, lo que es tendencia hoy en Hugging Face y lo nuevo enviado a arXiv esta semana.
• Todos los temas de arXiv: Informática, Matemáticas, Física, Estadística, Biología, Economía y mucho más, desde el selector de temas, además de filtros de IA, Seguridad, Nube, Apps y software, Robótica y Ciencia.
• Enlaces a temas: envía a un amigo un enlace como paperreels.zadcode.com/dentistry y la app se abrirá directamente en ese tema.
• Reels con voz: cada reel se narra en voz alta, para que aprendas sin usar las manos.
• En tu idioma: la app, los reels y la voz en español y en otros nueve idiomas. Los artículos que aún no están traducidos se reproducen en inglés.
• Una notificación diaria con el artículo más destacado del día (puedes desactivarla cuando quieras).
• Recomendaciones para ti, que aprenden de los artículos que guardas y te gustan.
• Artículos guardados: conserva los que quieras volver a ver.
• El original a un toque: cada reel enlaza con el artículo en arXiv y con el debate en alphaXiv.
• Cuentas con Google, Apple o correo electrónico, para que tus artículos guardados te acompañen a un móvil nuevo. No necesitas cuenta para explorar.
• Sin anuncios. Sin rastreo.

DE DÓNDE SALEN LOS ARTÍCULOS
Los títulos, autores y resúmenes proceden de arXiv. La clasificación de lo más comentado procede de alphaXiv y la de tendencias, de Hugging Face Daily Papers. PaperReels es una app independiente: no está afiliada a arXiv, alphaXiv ni Hugging Face, ni cuenta con su respaldo.

RESÚMENES HONESTOS
Los reels son resúmenes breves redactados con ayuda de la IA a partir del abstract de cada artículo. La voz también la genera una IA (texto a voz). Simplifican y pueden contener errores. Sirven para descubrir artículos, no para sustituir su lectura. Las cifras de cada reel proceden del abstract; consulta el artículo original antes de basarte en ellas.

TUS DATOS
Solo recopilamos lo que la app necesita: tu correo electrónico (y tu nombre, si nos lo das), los artículos que guardas y te gustan, un token de notificaciones push e informes de errores. Nunca vendemos datos y no hay publicidad. Puedes eliminar tu cuenta y todos sus datos desde la app. Política completa: consulta el enlace a la Política de privacidad en esta página.

Creado por Zad Code.
```

#### Release notes

```
- Ahora en 10 idiomas: la app, los reels y la voz.
- Artículos de todos los temas de arXiv, con un selector de temas.
- Abre un tema desde un enlace, por ejemplo paperreels.zadcode.com/dentistry.
- Nuevas escenas: gráficos, explicaciones paso a paso, tests y datos curiosos.
- Todos los reels tienen voz; un reel sin audio se reproduce ahora en silencio con su texto.
- Más fácil de leer: texto más grande y compatible con pantallas pequeñas.
- Correcciones y mejoras de velocidad.
```

### fr · Français

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `La recherche en reels animés de 30 secondes. Glissez, écoutez, apprenez.` |
| App Store — subtitle | 30 | `La recherche, version reels` |
| App Store — promotional text | 170 | `Les articles de tous les domaines d'arXiv en reels animés et narrés de 30 secondes, dans votre langue. Ouvrez un sujet via un lien. Glissez, écoutez, gardez. Sans pub.` |
| App Store — keywords | 100 | `science,recherche,articles,arxiv,étudier,apprendre,étudiants,université,ia,vulgarisation` |

#### Full description

```
PaperReels transforme les articles scientifiques en reels courts et animés, que vous comprenez en 30 secondes environ.

Chaque jour, des milliers d'articles sont publiés, presque tous écrits pour des spécialistes. PaperReels sélectionne ceux dont tout le monde parle et les raconte simplement : une accroche, l'idée clé, le chiffre qui compte et pourquoi il compte. À vous ensuite de décider si vous lisez l'article original.

CE QUE VOUS Y TROUVEZ
• Un fil vertical : glissez vers le haut pour passer à l'article suivant, touchez pour avancer d'une scène, maintenez appuyé pour mettre en pause.
• Trois fils : les articles les plus discutés du mois sur alphaXiv, les tendances du jour sur Hugging Face et les nouveautés soumises à arXiv cette semaine.
• Tous les domaines d'arXiv : informatique, mathématiques, physique, statistiques, biologie, économie et bien d'autres, depuis le sélecteur de sujets, ainsi que des filtres IA, sécurité, cloud, applis et logiciels, robotique et sciences.
• Des liens vers les sujets : envoyez à un ami un lien comme paperreels.zadcode.com/dentistry, et l'appli s'ouvre directement sur ce sujet.
• Des reels narrés : chaque reel est lu à voix haute, pour apprendre les mains libres.
• Dans votre langue : l'appli, les reels et la voix en français et dans neuf autres langues. Les articles pas encore traduits sont lus en anglais.
• Une notification par jour avec l'article phare du jour (désactivable à tout moment).
• Des recommandations pour vous, qui s'affinent selon les articles que vous enregistrez et aimez.
• Vos articles enregistrés : gardez ceux que vous voulez retrouver plus tard.
• L'original en un geste : chaque reel renvoie vers l'article sur arXiv et vers la discussion sur alphaXiv.
• Connexion avec Google, Apple ou par e-mail : vos articles enregistrés vous suivent sur un nouveau téléphone. Aucun compte n'est nécessaire pour parcourir l'appli.
• Sans publicité. Sans pistage.

D'OÙ VIENNENT LES ARTICLES
Les titres, auteurs et résumés proviennent d'arXiv. Le classement des plus discutés vient d'alphaXiv, celui des tendances de Hugging Face Daily Papers. PaperReels est une application indépendante : elle n'est ni affiliée à arXiv, alphaXiv ou Hugging Face, ni approuvée par eux.

DES RÉSUMÉS EN TOUTE HONNÊTETÉ
Les reels sont de courts résumés rédigés avec l'aide de l'IA à partir de l'abstract de chaque article. La voix est elle aussi générée par une IA (synthèse vocale). Ils simplifient et peuvent contenir des erreurs. Ils servent à découvrir des articles, pas à remplacer leur lecture. Les chiffres affichés dans un reel proviennent de l'abstract : vérifiez l'article original avant de vous y fier.

VOS DONNÉES
Nous ne collectons que ce dont l'appli a besoin : votre e-mail (et votre nom, si vous le donnez), les articles que vous enregistrez et aimez, un jeton de notification push et les rapports de plantage. Nous ne vendons jamais de données et il n'y a aucune publicité. Vous pouvez supprimer votre compte et toutes ses données depuis l'appli. Politique complète : voir le lien Politique de confidentialité sur cette page.

Conçu par Zad Code.
```

#### Release notes

```
- Désormais en 10 langues : l'appli, les reels et la voix.
- Des articles de tous les domaines d'arXiv, avec un sélecteur de sujets.
- Ouvrez un sujet depuis un lien, par exemple paperreels.zadcode.com/dentistry.
- Nouvelles scènes : graphiques, explications pas à pas, quiz et anecdotes.
- Chaque reel a une voix ; un reel sans audio se lit désormais en silence avec son texte.
- Plus lisible : texte plus grand et prise en charge des petits écrans.
- Corrections et gains de rapidité.
```

### pt · Português (Brasil)

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Artigos científicos em reels animados de 30 segundos. Deslize, ouça, aprenda.` |
| App Store — subtitle | 30 | `Artigos científicos em reels` |
| App Store — promotional text | 170 | `Artigos de todas as áreas do arXiv em reels animados de 30 segundos, com narração e no seu idioma. Abra um tema por um link. Deslize, ouça, salve. Sem anúncios.` |
| App Store — keywords | 100 | `ciência,pesquisa,artigos,arxiv,estudar,aprender,universidade,ia,estudantes,física,resumo` |

#### Full description

```
O PaperReels transforma artigos científicos em reels curtos e animados que você entende em cerca de 30 segundos.

Todos os dias, milhares de artigos são publicados, quase sempre escritos para especialistas. O PaperReels escolhe aqueles de que todo mundo está falando e conta cada um em linguagem simples: um gancho, a ideia principal, o número que importa e por que ele importa. Depois, você decide se quer ler o artigo original.

O QUE VOCÊ ENCONTRA
• Um feed vertical: deslize para cima para ir ao próximo artigo, toque para passar entre as cenas e mantenha pressionado para pausar.
• Três feeds: os mais comentados do mês no alphaXiv, os destaques do dia no Hugging Face e as novidades enviadas ao arXiv nesta semana.
• Todas as áreas do arXiv: Ciência da Computação, Matemática, Física, Estatística, Biologia, Economia e muito mais, no seletor de temas, além de filtros de IA, Segurança, Nuvem, Apps e Software, Robótica e Ciência.
• Links de temas: mande para um amigo um link como paperreels.zadcode.com/dentistry e o app abre direto naquele tema.
• Reels narrados: cada reel é lido em voz alta, para você aprender sem usar as mãos.
• No seu idioma: o app, os reels e a narração em português e em mais nove idiomas. Artigos ainda não traduzidos aparecem em inglês.
• Uma notificação por dia com o artigo de destaque (você pode desativá-la quando quiser).
• Recomendações para você, que aprendem com os artigos que você salva e curte.
• Artigos salvos: guarde os que você quer rever depois.
• O original com um toque: cada reel leva ao artigo no arXiv e à discussão no alphaXiv.
• Contas com Google, Apple ou e-mail, para seus artigos salvos irem com você para um celular novo. Não é preciso ter conta para navegar.
• Sem anúncios. Sem rastreamento.

DE ONDE VÊM OS ARTIGOS
Títulos, autores e resumos vêm do arXiv. O ranking dos mais comentados vem do alphaXiv, e o dos destaques, do Hugging Face Daily Papers. O PaperReels é um app independente, sem afiliação com arXiv, alphaXiv ou Hugging Face e sem endosso deles.

RESUMOS HONESTOS
Os reels são resumos curtos escritos com a ajuda de IA a partir do abstract de cada artigo. A voz também é gerada por IA (conversão de texto em fala). Eles simplificam e podem conter erros. Servem para descobrir artigos, não para substituir a leitura. Os números mostrados em um reel vêm do abstract; confira o artigo original antes de confiar neles.

SEUS DADOS
Coletamos só o que o app precisa: seu e-mail (e seu nome, se você informar), os artigos que você salva e curte, um token de notificação push e relatórios de falhas. Nunca vendemos dados e não há publicidade. Você pode excluir sua conta e todos os dados dela no próprio app. Política completa: veja o link da Política de Privacidade nesta página.

Feito pela Zad Code.
```

#### Release notes

```
- Agora em 10 idiomas: o app, os reels e a narração.
- Artigos de todas as áreas do arXiv, com um seletor de temas.
- Abra um tema por um link, por exemplo paperreels.zadcode.com/dentistry.
- Novas cenas: gráficos, explicações passo a passo, quizzes e curiosidades.
- Todo reel tem narração; um reel sem áudio agora toca em silêncio, com o texto.
- Mais fácil de ler: texto maior e suporte a telas pequenas.
- Correções e melhorias de desempenho.
```

### it · Italiano

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Articoli scientifici in reel animati da 30 secondi. Scorri, ascolta, impara.` |
| App Store — subtitle | 30 | `Articoli scientifici in reel` |
| App Store — promotional text | 170 | `Articoli di ogni area di arXiv in reel animati da 30 secondi, con voce e nella tua lingua. Apri un argomento da un link. Scorri, ascolta, salva. Zero pubblicità.` |
| App Store — keywords | 100 | `scienza,ricerca,articoli,arxiv,studiare,imparare,università,studenti,ia,divulgazione,fisica` |

#### Full description

```
PaperReels trasforma gli articoli scientifici in reel brevi e animati che capisci in circa 30 secondi.

Ogni giorno escono migliaia di articoli, quasi sempre scritti per specialisti. PaperReels sceglie quelli di cui si parla di più e li racconta in modo semplice: un gancio iniziale, l'idea chiave, il numero che conta e perché conta. Poi decidi tu se leggere l'articolo originale.

COSA TROVI
• Un feed verticale: scorri verso l'alto per passare all'articolo successivo, tocca per avanzare tra le scene e tieni premuto per mettere in pausa.
• Tre feed: i più discussi del mese su alphaXiv, le tendenze del giorno su Hugging Face e le novità inviate ad arXiv questa settimana.
• Tutte le aree di arXiv: Informatica, Matematica, Fisica, Statistica, Biologia, Economia e molto altro, dal selettore degli argomenti, più i filtri IA, Sicurezza, Cloud, App e software, Robotica e Scienza.
• Link agli argomenti: manda a un amico un link come paperreels.zadcode.com/dentistry e l'app si apre direttamente su quell'argomento.
• Reel con voce: ogni reel viene letto ad alta voce, così impari a mani libere.
• Nella tua lingua: l'app, i reel e la voce in italiano e in altre nove lingue. Gli articoli non ancora tradotti vengono riprodotti in inglese.
• Una notifica al giorno con l'articolo di punta della giornata (puoi disattivarla quando vuoi).
• Consigli per te, che imparano dagli articoli che salvi e che ti piacciono.
• Articoli salvati: tieni da parte quelli su cui vuoi tornare.
• L'originale con un tocco: ogni reel rimanda all'articolo su arXiv e alla discussione su alphaXiv.
• Account con Google, Apple o email, così gli articoli salvati ti seguono su un nuovo telefono. Per sfogliare l'app l'account non serve.
• Niente pubblicità. Nessun tracciamento.

DA DOVE ARRIVANO GLI ARTICOLI
Titoli, autori e abstract arrivano da arXiv. La classifica dei più discussi arriva da alphaXiv, quella delle tendenze da Hugging Face Daily Papers. PaperReels è un'app indipendente: non è affiliata ad arXiv, alphaXiv o Hugging Face, né approvata da loro.

RIASSUNTI ONESTI
I reel sono brevi riassunti scritti con l'aiuto dell'IA a partire dall'abstract di ogni articolo. Anche la voce è generata dall'IA (sintesi vocale). Semplificano e possono contenere errori. Servono a scoprire articoli, non a sostituirne la lettura. I numeri mostrati in un reel vengono dall'abstract: controlla l'articolo originale prima di farci affidamento.

I TUOI DATI
Raccogliamo solo ciò che serve all'app: la tua email (e il tuo nome, se ce lo dai), gli articoli che salvi e che ti piacciono, un token per le notifiche push e i rapporti sugli arresti anomali. Non vendiamo mai dati e non c'è pubblicità. Puoi eliminare l'account e tutti i suoi dati dall'app. Informativa completa: vedi il link all'Informativa sulla privacy in questa pagina.

Realizzato da Zad Code.
```

#### Release notes

```
- Ora in 10 lingue: l'app, i reel e la voce.
- Articoli da tutte le aree di arXiv, con un selettore degli argomenti.
- Apri un argomento da un link, per esempio paperreels.zadcode.com/dentistry.
- Nuove scene: grafici, spiegazioni passo passo, quiz e curiosità.
- Ogni reel ha la voce; un reel senza audio ora si riproduce in silenzio con il suo testo.
- Più leggibile: testo più grande e supporto per gli schermi piccoli.
- Correzioni e miglioramenti delle prestazioni.
```

### de · Deutsch

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Forschung als animierte 30-Sekunden-Reels. Wischen, zuhören, lernen.` |
| App Store — subtitle | 30 | `Forschung als kurze Reels` |
| App Store — promotional text | 170 | `Studien aus allen arXiv-Bereichen als animierte 30-Sekunden-Reels, vorgelesen und in deiner Sprache. Themen per Link öffnen. Wischen, hören, speichern. Ohne Werbung.` |
| App Store — keywords | 100 | `wissenschaft,forschung,studien,arxiv,lernen,studium,studenten,ki,paper,physik,wissen,uni` |

#### Full description

```
PaperReels macht aus wissenschaftlichen Studien kurze, animierte Reels, die du in rund 30 Sekunden verstehst.

Jeden Tag erscheinen Tausende neue Studien, die meisten davon für Fachleute geschrieben. PaperReels wählt die aus, über die gerade alle sprechen, und erzählt jede in einfachen Worten: ein Aufhänger, die Kernidee, die Zahl, auf die es ankommt, und warum sie wichtig ist. Danach entscheidest du, ob du das Original lesen willst.

DAS ERWARTET DICH
• Ein vertikaler Feed: nach oben wischen für die nächste Studie, tippen für die nächste Szene, gedrückt halten zum Pausieren.
• Drei Feeds: die meistdiskutierten Studien des Monats auf alphaXiv, die Trends des Tages auf Hugging Face und Neues, das diese Woche bei arXiv eingereicht wurde.
• Alle arXiv-Bereiche: Informatik, Mathematik, Physik, Statistik, Biologie, Wirtschaft und mehr, über die Themenauswahl, dazu Filter für KI, Sicherheit, Cloud, Apps & Software, Robotik und Wissenschaft.
• Themen-Links: Schick einem Freund einen Link wie paperreels.zadcode.com/dentistry, und die App öffnet sich direkt bei diesem Thema.
• Reels mit Stimme: Jedes Reel wird vorgelesen, so lernst du ganz nebenbei, ohne hinzusehen.
• In deiner Sprache: die App, die Reels und die Stimme auf Deutsch und in neun weiteren Sprachen. Noch nicht übersetzte Studien laufen auf Englisch.
• Eine tägliche Benachrichtigung mit der Top-Studie des Tages (jederzeit abschaltbar).
• Empfehlungen für dich, die aus den Studien lernen, die du speicherst und likest.
• Gespeicherte Studien: Behalte die, zu denen du zurückkehren willst.
• Das Original mit einem Tipp: Jedes Reel verlinkt die Studie auf arXiv und die Diskussion auf alphaXiv.
• Konten mit Google, Apple oder E-Mail, damit deine gespeicherten Studien mit aufs neue Handy umziehen. Zum Stöbern brauchst du kein Konto.
• Keine Werbung. Kein Tracking.

WOHER DIE STUDIEN KOMMEN
Titel, Autorinnen und Autoren sowie Abstracts stammen von arXiv. Das Ranking der meistdiskutierten Studien stammt von alphaXiv, das der Trends von Hugging Face Daily Papers. PaperReels ist eine unabhängige App und steht in keiner Verbindung zu arXiv, alphaXiv oder Hugging Face, die sie auch nicht empfehlen oder unterstützen.

EHRLICH ÜBER DIE ZUSAMMENFASSUNGEN
Die Reels sind kurze Zusammenfassungen, die mithilfe von KI aus dem Abstract jeder Studie entstehen. Auch die Stimme erzeugt eine KI (Sprachsynthese). Sie vereinfachen und können Fehler enthalten. Sie helfen dir, Studien zu entdecken, ersetzen aber nicht das Lesen. Zahlen in einem Reel stammen aus dem Abstract; prüfe die Originalstudie, bevor du dich darauf verlässt.

DEINE DATEN
Wir erfassen nur, was die App braucht: deine E-Mail-Adresse (und deinen Namen, wenn du ihn angibst), die Studien, die du speicherst und likest, ein Push-Token und Absturzberichte. Wir verkaufen niemals Daten, und es gibt keine Werbung. Du kannst dein Konto und alle zugehörigen Daten direkt in der App löschen. Vollständige Richtlinie: siehe den Link zur Datenschutzerklärung auf dieser Seite.

Entwickelt von Zad Code.
```

#### Release notes

```
- Jetzt in 10 Sprachen: App, Reels und Stimme.
- Studien aus allen arXiv-Bereichen, mit einer Themenauswahl.
- Themen per Link öffnen, zum Beispiel paperreels.zadcode.com/dentistry.
- Neue Szenen: Diagramme, Schritt-für-Schritt-Erklärungen, Quizfragen und „Schon gewusst?“-Fakten.
- Jedes Reel hat eine Stimme; ein Reel ohne Audio läuft jetzt stumm mit seinem Text.
- Besser lesbar: größere Schrift und Unterstützung für kleine Bildschirme.
- Fehlerbehebungen und mehr Tempo.
```

### hi · हिन्दी

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `रिसर्च पेपर, 30 सेकंड की एनिमेटेड रील्स में। स्वाइप करें, सुनें, सीखें।` |
| App Store — subtitle | 30 | `रिसर्च पेपर, अब रील्स में` |
| App Store — promotional text | 170 | `arXiv के हर विषय के रिसर्च पेपर, 30 सेकंड की एनिमेटेड रील्स में, आवाज़ के साथ और आपकी भाषा में। लिंक से विषय खोलें। स्वाइप करें, सुनें, सेव करें। कोई विज्ञापन नहीं।` |
| App Store — keywords | 100 | `arxiv,रिसर्च,विज्ञान,शोध,पढ़ाई,पेपर,ai,science` |

#### Full description

```
PaperReels रिसर्च पेपर्स को छोटी, एनिमेटेड रील्स में बदल देता है, जिन्हें आप लगभग 30 सेकंड में समझ सकते हैं।

हर दिन हज़ारों रिसर्च पेपर प्रकाशित होते हैं, और ज़्यादातर विशेषज्ञों के लिए लिखे जाते हैं। PaperReels उन पेपर्स को चुनता है जिनकी सबसे ज़्यादा चर्चा हो रही है, और हर एक को आसान भाषा में बताता है: एक दिलचस्प शुरुआत, मुख्य विचार, एक अहम आँकड़ा और वह क्यों मायने रखता है। फिर आप तय करें कि असली पेपर पढ़ना है या नहीं।

आपको क्या मिलेगा
• वर्टिकल स्वाइप फ़ीड: अगले पेपर के लिए ऊपर स्वाइप करें, सीन बदलने के लिए टैप करें, और रोकने के लिए दबाकर रखें।
• तीन फ़ीड: alphaXiv पर इस महीने सबसे ज़्यादा चर्चित पेपर, Hugging Face पर आज के ट्रेंडिंग पेपर, और इस हफ़्ते arXiv पर आए नए पेपर।
• arXiv के सभी विषय: कंप्यूटर साइंस, गणित, भौतिकी, सांख्यिकी, जीवविज्ञान, अर्थशास्त्र और भी बहुत कुछ, विषय चुनने वाली सूची से, साथ ही AI, सिक्योरिटी, क्लाउड, ऐप्स और सॉफ़्टवेयर, रोबोटिक्स और साइंस के फ़िल्टर।
• विषय के लिंक: किसी दोस्त को paperreels.zadcode.com/dentistry जैसा लिंक भेजें, और ऐप सीधे उसी विषय पर खुलेगा।
• आवाज़ वाली रील्स: हर रील पढ़कर सुनाई जाती है, ताकि आप बिना स्क्रीन देखे भी सीख सकें।
• आपकी भाषा में: ऐप, रील्स और आवाज़ हिन्दी समेत 10 भाषाओं में। जिन पेपर्स का अनुवाद अभी नहीं हुआ है, वे अंग्रेज़ी में चलते हैं।
• रोज़ एक नोटिफ़िकेशन, दिन के सबसे खास पेपर के साथ (इसे आप कभी भी बंद कर सकते हैं)।
• आपके लिए सुझाव, जो आपके सेव और पसंद किए गए पेपर्स से सीखते हैं।
• सेव किए गए पेपर: जिन पर बाद में लौटना है, उन्हें संभालकर रखें।
• एक टैप में मूल पेपर: हर रील arXiv पर पेपर और alphaXiv पर उसकी चर्चा से जुड़ी है।
• Google, Apple या ईमेल से अकाउंट, ताकि नया फ़ोन लेने पर भी आपके सेव किए गए पेपर साथ रहें। सिर्फ़ ब्राउज़ करने के लिए अकाउंट ज़रूरी नहीं।
• कोई विज्ञापन नहीं। कोई ट्रैकिंग नहीं।

पेपर कहाँ से आते हैं
पेपर के शीर्षक, लेखक और सार (abstract) arXiv से आते हैं। सबसे चर्चित पेपर्स की रैंकिंग alphaXiv से और ट्रेंडिंग रैंकिंग Hugging Face Daily Papers से आती है। PaperReels एक स्वतंत्र ऐप है; arXiv, alphaXiv या Hugging Face से इसका कोई संबंध नहीं है और न ही उनका इसे समर्थन प्राप्त है।

सारांश, पूरी ईमानदारी से
रील्स हर पेपर के सार से AI की मदद से लिखे गए छोटे सारांश हैं। आवाज़ भी AI से बनी है (टेक्स्ट-टू-स्पीच)। ये बातों को सरल बनाते हैं और इनमें गलतियाँ हो सकती हैं। ये पेपर खोजने का ज़रिया हैं, उन्हें पढ़ने का विकल्प नहीं। रील में दिखाए गए आँकड़े सार से लिए जाते हैं; उन पर भरोसा करने से पहले मूल पेपर ज़रूर देखें।

आपका डेटा
हम सिर्फ़ वही जानकारी लेते हैं जिसकी ऐप को ज़रूरत है: आपका ईमेल (और नाम, अगर आप दें), आपके सेव और पसंद किए गए पेपर, पुश नोटिफ़िकेशन टोकन और क्रैश रिपोर्ट। हम कभी डेटा नहीं बेचते और कोई विज्ञापन नहीं है। आप ऐप के अंदर ही अपना अकाउंट और उसका सारा डेटा डिलीट कर सकते हैं। पूरी नीति: इस पेज पर प्राइवेसी पॉलिसी का लिंक देखें।

Zad Code द्वारा बनाया गया।
```

#### Release notes

```
- अब 10 भाषाओं में: ऐप, रील्स और आवाज़।
- arXiv के हर विषय के पेपर, विषय चुनने की सूची के साथ।
- लिंक से कोई विषय खोलें, जैसे paperreels.zadcode.com/dentistry
- नए सीन: चार्ट, स्टेप-बाय-स्टेप समझ, क्विज़ और "क्या आप जानते हैं" तथ्य।
- हर रील में आवाज़ है; बिना ऑडियो वाली रील अब अपने टेक्स्ट के साथ बिना आवाज़ के चलती है।
- पढ़ना आसान: बड़ा टेक्स्ट और छोटी स्क्रीन का सपोर्ट।
- सुधार और बेहतर स्पीड।
```

### ja · 日本語

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `arXivの全分野の研究論文を、ナレーション付きの30秒アニメーションリールで。スワイプして、聴いて、学ぼう。` |
| App Store — subtitle | 30 | `研究論文を30秒のリールで` |
| App Store — promotional text | 170 | `arXivのあらゆる分野の論文を、ナレーション付きの30秒アニメーションリールに。日本語を含む10言語に対応。リンクから分野をすぐに開けます。スワイプして、聴いて、保存。広告なし。` |
| App Store — keywords | 100 | `論文,研究,科学,arxiv,勉強,学習,ai,大学,要約,ニュース` |

#### Full description

```
PaperReelsは、研究論文を短いアニメーションのリールに変えるアプリです。1本およそ30秒で内容がつかめます。

毎日、何千本もの論文が発表されていますが、そのほとんどは専門家向けに書かれています。PaperReelsは話題の論文を選び、わかりやすい言葉で紹介します。つかみ、核となるアイデア、注目すべき数字、そしてそれがなぜ重要なのか。元の論文を読むかどうかは、そのあとで決められます。

主な機能
• 縦スワイプのフィード：上にスワイプで次の論文へ、タップで次の場面へ、長押しで一時停止。
• 3つのフィード：alphaXivで今月もっとも話題の論文、Hugging Faceで今日のトレンド、今週arXivに投稿された新着論文。
• arXivの全分野：コンピュータサイエンス、数学、物理学、統計学、生物学、経済学など。分野選択から選べるほか、AI、セキュリティ、クラウド、アプリとソフトウェア、ロボティクス、サイエンスのフィルターもあります。
• 分野へのリンク：paperreels.zadcode.com/dentistry のようなリンクを友だちに送ると、アプリがその分野で直接開きます。
• ナレーション付きのリール：どのリールも音声で読み上げるので、画面を見なくても学べます。
• あなたの言語で：アプリ、リール、ナレーションが日本語を含む10言語に対応。まだ翻訳されていない論文は英語で再生されます。
• その日のトップ論文を毎日お知らせ（通知はいつでもオフにできます）。
• あなたへのおすすめ：保存した論文や「いいね」した論文から学習します。
• 論文の保存：あとで読み返したい論文をとっておけます。
• ワンタップで原文へ：各リールからarXivの論文とalphaXivのディスカッションにアクセスできます。
• Google、Apple、メールでアカウントを作成でき、機種変更しても保存した論文を引き継げます。閲覧だけならアカウントは不要です。
• 広告なし。トラッキングなし。

論文の出典
論文のタイトル、著者、アブストラクトはarXivから取得しています。話題ランキングはalphaXiv、トレンドランキングはHugging Face Daily Papersによるものです。PaperReelsは独立したアプリであり、arXiv、alphaXiv、Hugging Faceと提携しておらず、これらの承認を受けたものでもありません。

要約について、正直にお伝えします
リールは、各論文のアブストラクトをもとにAIの助けを借りて作成した短い要約です。音声もAIによる合成音声です。内容を簡略化しているため、誤りを含むことがあります。論文を見つけるためのものであり、論文を読む代わりになるものではありません。リールに表示される数字はアブストラクトからの引用です。参考にする前に、必ず元の論文をご確認ください。

データについて
収集するのは、アプリに必要な情報だけです：メールアドレス（お名前は任意）、保存した論文と「いいね」した論文、プッシュ通知用トークン、クラッシュレポート。データを販売することは一切なく、広告もありません。アカウントとそのすべてのデータは、アプリ内から削除できます。詳しくは、このページのプライバシーポリシーのリンクをご覧ください。

開発：Zad Code
```

#### Release notes

```
- 10言語に対応：アプリ、リール、ナレーションを日本語で楽しめます。
- arXivの全分野の論文に対応し、分野選択を追加しました。
- リンクから分野を開けるようになりました（例：paperreels.zadcode.com/dentistry）。
- 新しい場面：グラフ、ステップごとの解説、クイズ、「知ってた？」豆知識。
- すべてのリールにナレーションが付きました。音声のないリールは、テキストとともに無音で再生されます。
- 読みやすさを向上：文字を大きくし、小さな画面にも対応しました。
- 不具合の修正と高速化。
```

### zh · 中文（简体）

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `把 arXiv 各领域的科研论文变成带配音的 30 秒动画短片。上滑、收听，轻松涨知识。` |
| App Store — subtitle | 30 | `30 秒看懂一篇科研论文` |
| App Store — promotional text | 170 | `arXiv 各领域的科研论文，变成带配音的 30 秒动画短片，支持中文等 10 种语言。点开链接即可直达感兴趣的主题，比如牙科。上滑、收听、收藏。无广告，无需注册即可浏览。` |
| App Store — keywords | 100 | `论文,科研,科学,arxiv,学习,人工智能,ai,大学,学术,科普` |

#### Full description

```
PaperReels 把科研论文变成简短的动画短片，大约 30 秒就能看懂一篇。

每天都有成千上万篇论文发表，但大多是写给专业人士看的。PaperReels 挑选大家正在热议的论文，用通俗易懂的语言讲给你听：一个吸引人的开场、核心观点、一个关键数字，以及它为什么重要。看完之后，再决定要不要读原文。

主要功能
• 竖屏滑动信息流：上滑看下一篇论文，轻点切换场景，长按暂停。
• 三个信息流：alphaXiv 本月热议论文、Hugging Face 今日热门论文，以及本周提交到 arXiv 的最新论文。
• 涵盖 arXiv 全部领域：计算机科学、数学、物理、统计、生物、经济等，可在主题选择器中挑选；另有人工智能、安全、云计算、应用与软件、机器人和科学等筛选。
• 主题链接：把 paperreels.zadcode.com/dentistry 这样的链接发给朋友，对方打开后会直接进入该主题。
• 有声短片：每个短片都有配音朗读，不看屏幕也能学习。
• 你的语言：应用界面、短片和配音支持中文在内的 10 种语言。尚未翻译的论文会以英文播放。
• 每日推送当天的头条论文（可随时关闭）。
• 为你推荐：根据你收藏和点赞的论文，推荐越来越懂你。
• 收藏论文：把想再看的论文存起来。
• 一键查看原文：每个短片都链接到 arXiv 上的论文和 alphaXiv 上的讨论。
• 支持 Google、Apple 或邮箱账号登录，换新手机收藏也不会丢。浏览无需注册账号。
• 无广告，无跟踪。

论文来源
论文的标题、作者和摘要来自 arXiv。热议排行来自 alphaXiv，热门排行来自 Hugging Face Daily Papers。PaperReels 是一款独立应用，与 arXiv、alphaXiv 和 Hugging Face 均无关联，也未获得其认可。

关于摘要，坦诚说明
短片内容是借助 AI、根据每篇论文的摘要写成的简短总结。语音同样由 AI 合成。它们做了简化，可能存在错误。它们帮助你发现论文，但不能代替阅读原文。短片中的数字来自论文摘要；引用之前，请先核对原文。

你的数据
我们只收集应用运行所需的信息：你的邮箱（以及你愿意提供的名字）、你收藏和点赞的论文、推送通知令牌和崩溃报告。我们绝不出售数据，也没有任何广告。你可以在应用内删除账号及其全部数据。完整政策：请查看本页面上的隐私政策链接。

由 Zad Code 开发。
```

#### Release notes

```
- 现已支持 10 种语言：应用、短片和配音。
- 涵盖 arXiv 全部领域的论文，新增主题选择器。
- 可通过链接打开主题，例如 paperreels.zadcode.com/dentistry
- 新增场景：图表、分步讲解、小测验和“你知道吗”冷知识。
- 每个短片都有配音；没有音频的短片现在会静音播放并显示文字。
- 更易阅读：更大的字号，并支持小屏幕。
- 问题修复与速度提升。
```

### ar · العربية

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `الأبحاث العلمية في مقاطع متحركة مدتها 30 ثانية. مرّر واستمع وتعلّم.` |
| App Store — subtitle | 30 | `أبحاث علمية في 30 ثانية` |
| App Store — promotional text | 170 | `أبحاث من كل مجالات arXiv في مقاطع متحركة مدتها 30 ثانية، بصوت راوٍ وبلغتك. افتح أي موضوع من رابط. مرّر واستمع واحفظ. بلا إعلانات.` |
| App Store — keywords | 100 | `أبحاث,علوم,بحث علمي,arxiv,دراسة,تعلم,جامعة,ذكاء اصطناعي,ai` |

#### Full description

```
يحوّل PaperReels الأبحاث العلمية إلى مقاطع قصيرة متحركة، تفهم كلًّا منها في نحو 30 ثانية.

تُنشر آلاف الأبحاث كل يوم، ومعظمها مكتوب للمتخصصين. يختار PaperReels الأبحاث التي يتحدث عنها الجميع، ويرويها لك بلغة بسيطة: مدخل يشدّك، والفكرة الأساسية، والرقم الأهم، ولماذا يهم. ثم تقرر أنت إن كنت تريد قراءة البحث الأصلي.

ماذا ستجد
• موجز عمودي: مرّر لأعلى للانتقال إلى البحث التالي، واضغط للتنقل بين المشاهد، واضغط مطولًا للإيقاف المؤقت.
• ثلاثة موجزات: الأكثر نقاشًا هذا الشهر على alphaXiv، والأكثر رواجًا اليوم على Hugging Face، والجديد المرسَل إلى arXiv هذا الأسبوع.
• كل مجالات arXiv: علوم الحاسوب والرياضيات والفيزياء والإحصاء والأحياء والاقتصاد وغيرها، من قائمة اختيار المواضيع، إضافة إلى عوامل تصفية للذكاء الاصطناعي والأمن والحوسبة السحابية والتطبيقات والبرمجيات والروبوتات والعلوم.
• روابط المواضيع: أرسل لصديقك رابطًا مثل paperreels.zadcode.com/dentistry فيفتح التطبيق مباشرة على ذلك الموضوع.
• مقاطع بصوت راوٍ: يُقرأ كل مقطع بصوت مسموع، فتتعلم حتى دون النظر إلى الشاشة.
• بلغتك: التطبيق والمقاطع والصوت بالعربية وبتسع لغات أخرى. الأبحاث التي لم تُترجم بعد تُعرض بالإنجليزية.
• إشعار يومي بأبرز بحث في اليوم (يمكنك إيقافه في أي وقت).
• اقتراحات لك، تتعلم من الأبحاث التي تحفظها وتعجبك.
• الأبحاث المحفوظة: احتفظ بما تريد العودة إليه.
• الأصل بلمسة واحدة: كل مقطع يحيلك إلى البحث على arXiv وإلى النقاش حوله على alphaXiv.
• حسابات عبر Google أو Apple أو البريد الإلكتروني، لتنتقل أبحاثك المحفوظة معك إلى هاتفك الجديد. ولا تحتاج إلى حساب للتصفح.
• بلا إعلانات. بلا تتبّع.

من أين تأتي الأبحاث
تأتي عناوين الأبحاث وأسماء مؤلفيها وملخصاتها من arXiv، ويأتي ترتيب الأكثر نقاشًا من alphaXiv، وترتيب الأكثر رواجًا من Hugging Face Daily Papers. ويُعدّ PaperReels تطبيقًا مستقلًا، لا يتبع arXiv أو alphaXiv أو Hugging Face، ولا يحظى بتأييد أيٍّ منها.

بصراحة عن الملخصات
المقاطع ملخصات قصيرة كُتبت بمساعدة الذكاء الاصطناعي انطلاقًا من ملخص كل بحث. والصوت أيضًا مُولَّد بالذكاء الاصطناعي (تحويل النص إلى كلام). وهي تبسّط الأفكار وقد تحتوي على أخطاء. إنها وسيلة لاكتشاف الأبحاث، لا بديل عن قراءتها. الأرقام التي تظهر في المقطع مأخوذة من الملخص؛ راجع البحث الأصلي قبل الاعتماد عليها.

بياناتك
لا نجمع إلا ما يحتاجه التطبيق: بريدك الإلكتروني (واسمك إن قدّمته)، والأبحاث التي تحفظها وتعجبك، ورمز الإشعارات الفورية، وتقارير الأعطال. لا نبيع البيانات أبدًا، ولا توجد إعلانات. يمكنك حذف حسابك وكل بياناته من داخل التطبيق. السياسة الكاملة: راجع رابط سياسة الخصوصية في هذه الصفحة.

من تطوير Zad Code.
```

#### Release notes

```
- الآن بعشر لغات: التطبيق والمقاطع والصوت.
- أبحاث من كل مجالات arXiv، مع قائمة لاختيار المواضيع.
- افتح أي موضوع من رابط، مثل paperreels.zadcode.com/dentistry
- مشاهد جديدة: رسوم بيانية، وشروح خطوة بخطوة، واختبارات قصيرة، ومعلومات «هل تعلم».
- لكل مقطع صوت؛ والمقطع الذي لا صوت له يُعرض الآن صامتًا مع نصه.
- قراءة أسهل: نص أكبر ودعم للشاشات الصغيرة.
- إصلاحات وتحسينات في السرعة.
```
