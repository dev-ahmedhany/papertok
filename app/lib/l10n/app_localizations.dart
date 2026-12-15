import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ar'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('it'),
    Locale('ja'),
    Locale('pt'),
    Locale('zh'),
  ];

  /// Feed tab: papers most discussed on alphaXiv. One short word.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get feedHot;

  /// Tooltip/screen-reader detail of the Hot tab. alphaXiv is a site name.
  ///
  /// In en, this message translates to:
  /// **'Hot on alphaXiv'**
  String get feedHotSubtitle;

  /// Feed tab: papers trending on Hugging Face today. One short word.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get feedTrending;

  /// Detail of the Trending tab. Hugging Face is a site name.
  ///
  /// In en, this message translates to:
  /// **'Hugging Face upvotes'**
  String get feedTrendingSubtitle;

  /// Feed tab: newest papers. One short word.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get feedNew;

  /// Detail of the New tab.
  ///
  /// In en, this message translates to:
  /// **'Submitted this week'**
  String get feedNewSubtitle;

  /// Feed tab: papers picked from the reader's likes. Short.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get feedForYou;

  /// Detail of the For you tab.
  ///
  /// In en, this message translates to:
  /// **'Picked from your likes'**
  String get feedForYouSubtitle;

  /// Detail of a tab that shows one arXiv archive (e.g. Statistics).
  ///
  /// In en, this message translates to:
  /// **'All {archive} reels, newest first'**
  String feedArchiveSubtitle(String archive);

  /// Screen-reader label of a feed tab: its name, then its detail.
  ///
  /// In en, this message translates to:
  /// **'{title}, {subtitle}'**
  String feedTabLabel(String title, String subtitle);

  /// Hover tooltip of a feed tab.
  ///
  /// In en, this message translates to:
  /// **'{title}: {subtitle}'**
  String feedTabTooltip(String title, String subtitle);

  /// First topic chip: no topic filter (all topics).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get trackAll;

  /// Topic chip: artificial intelligence. Keep it as short as possible.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get trackAi;

  /// Topic chip: computer security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get trackSecurity;

  /// Topic chip: cloud computing.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get trackCloud;

  /// Topic chip: apps and software engineering.
  ///
  /// In en, this message translates to:
  /// **'Apps & Software'**
  String get trackApps;

  /// Topic chip: robotics.
  ///
  /// In en, this message translates to:
  /// **'Robotics'**
  String get trackRobotics;

  /// Topic chip: all other sciences.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get trackScience;

  /// First chip of the arXiv archive picker: every archive.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get archiveAll;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Computer Science'**
  String get archiveCs;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Mathematics'**
  String get archiveMath;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Physics'**
  String get archivePhysics;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Quantitative Biology'**
  String get archiveQBio;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Quantitative Finance'**
  String get archiveQFin;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get archiveStat;

  /// arXiv archive name (eess).
  ///
  /// In en, this message translates to:
  /// **'Electrical Engineering and Systems Science'**
  String get archiveEess;

  /// arXiv archive name.
  ///
  /// In en, this message translates to:
  /// **'Economics'**
  String get archiveEcon;

  /// Label of the account button when signed out.
  ///
  /// In en, this message translates to:
  /// **'You (sign in)'**
  String get youSignIn;

  /// Label of the account button when signed in.
  ///
  /// In en, this message translates to:
  /// **'You, signed in as {name}'**
  String youSignedInAs(String name);

  /// Label of the button that opens the saved (bookmarked) reels.
  ///
  /// In en, this message translates to:
  /// **'Saved reels'**
  String get savedReels;

  /// Line under the tabs when the server cannot be reached and bundled samples are shown.
  ///
  /// In en, this message translates to:
  /// **'Offline demo — showing sample reels'**
  String get offlineDemo;

  /// Screen-reader label of the loading spinner.
  ///
  /// In en, this message translates to:
  /// **'Loading reels'**
  String get loadingReels;

  /// The feed could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load reels. Check your connection.'**
  String get loadFailed;

  /// The feed is empty.
  ///
  /// In en, this message translates to:
  /// **'No reels here yet.'**
  String get noReels;

  /// Button: try loading again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Screen-reader label and tooltip of the Retry button.
  ///
  /// In en, this message translates to:
  /// **'Retry loading reels'**
  String get retryLoadingReels;

  /// Dialog button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Dialog button: remove an interest from my feeds.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// Dialog title after a long press on an interest tab.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}?'**
  String removeInterestTitle(String title);

  /// Dialog text: the interest can be added again by opening its link.
  ///
  /// In en, this message translates to:
  /// **'You can pick it again from its link.'**
  String get removeInterestBody;

  /// Tooltip of the Remove button.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}'**
  String removeInterestTooltip(String title);

  /// Dialog title before the system asks for notification permission.
  ///
  /// In en, this message translates to:
  /// **'Get the daily top paper?'**
  String get pushPromptTitle;

  /// Dialog text before the system notification permission prompt. Keep PaperReels as is.
  ///
  /// In en, this message translates to:
  /// **'PaperReels can send one notification a day with the top paper. Your phone will ask for permission next. You can turn it off any time in system settings.'**
  String get pushPromptBody;

  /// Dialog button: decline for now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// Dialog button: turn on the daily notification.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get pushTurnOn;

  /// Tooltip of the Turn on button.
  ///
  /// In en, this message translates to:
  /// **'Turn on daily notification'**
  String get pushTurnOnTooltip;

  /// Back button label on a reel opened from a notification.
  ///
  /// In en, this message translates to:
  /// **'Back to feed'**
  String get backToFeed;

  /// Title of the saved reels screen.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedTitle;

  /// Saved screen when empty. Keep the line break.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet.\nTap the bookmark on a reel to keep it here.'**
  String get savedEmpty;

  /// Screen-reader label of a saved reel in the list.
  ///
  /// In en, this message translates to:
  /// **'Open reel: {title}'**
  String openReel(String title);

  /// Back button label on a reel opened from the saved list.
  ///
  /// In en, this message translates to:
  /// **'Back to saved reels'**
  String get backToSaved;

  /// Short message after Share copied the paper link.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// Screen-reader label of a whole reel: paper title, then authors.
  ///
  /// In en, this message translates to:
  /// **'Paper: {title}. {authors}'**
  String reelSemantics(String title, String authors);

  /// Author line when the paper has more authors than shown. Always write {count} as the number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{authors} +{count} more}}'**
  String authorsMore(String authors, int count);

  /// Screen-reader action: go to the next part of the reel.
  ///
  /// In en, this message translates to:
  /// **'Next scene'**
  String get nextScene;

  /// Screen-reader action: go to the previous part of the reel.
  ///
  /// In en, this message translates to:
  /// **'Previous scene'**
  String get previousScene;

  /// Button/action: resume the reel.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Button/action: pause the reel.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Small label shown while the reel is paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// Screen-reader position inside the reel.
  ///
  /// In en, this message translates to:
  /// **'Scene {current} of {total}'**
  String sceneOf(int current, int total);

  /// Badge: the paper's rank on alphaXiv. alphaXiv is a site name.
  ///
  /// In en, this message translates to:
  /// **'Hot on alphaXiv #{rank}'**
  String hotRank(int rank);

  /// Screen-reader label of the ▲ count (Hugging Face upvotes). Always write {count} as the number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} upvote} other{{count} upvotes}}'**
  String upvotes(int count);

  /// Voice-over button when the voice is on.
  ///
  /// In en, this message translates to:
  /// **'Voice on'**
  String get voiceOn;

  /// Voice-over button when the voice is off.
  ///
  /// In en, this message translates to:
  /// **'Voice off'**
  String get voiceOff;

  /// Screen-reader label of the small notice under a reel.
  ///
  /// In en, this message translates to:
  /// **'Notice: {notice}'**
  String noticeLabel(String notice);

  /// Button: bookmark this reel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Button: remove the bookmark.
  ///
  /// In en, this message translates to:
  /// **'Unsave'**
  String get unsave;

  /// Button: copy the paper link to share it.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// Button: like this paper.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// Button: remove the like.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get unlike;

  /// Button label: open the paper on its site (arXiv, medRxiv, a journal).
  ///
  /// In en, this message translates to:
  /// **'Read on {source}'**
  String readOn(String source);

  /// Short button text when the paper's source has no short name: opens the paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get sourcePaper;

  /// Button label: open the paper's discussion on alphaXiv (a site name).
  ///
  /// In en, this message translates to:
  /// **'Discuss on alphaXiv'**
  String get discussOnAlphaxiv;

  /// Screen-reader announcement at the end of a reel.
  ///
  /// In en, this message translates to:
  /// **'End of reel. Swipe up for the next paper'**
  String get endOfReel;

  /// Prompt at the end of a reel.
  ///
  /// In en, this message translates to:
  /// **'Swipe up for the next paper'**
  String get swipeUp;

  /// Screen-reader label of the small EN badge: this reel is not yet translated and is shown in English.
  ///
  /// In en, this message translates to:
  /// **'Shown in English'**
  String get reelInEnglish;

  /// Title of the account sheet when signed out. Keep PaperReels as is.
  ///
  /// In en, this message translates to:
  /// **'Sign in to PaperReels'**
  String get signInTitle;

  /// Account sheet text. “For you” is the name of the feed tab (use the same translation as feedForYou).
  ///
  /// In en, this message translates to:
  /// **'Optional. Everything works without an account. Signing in adds synced saved papers, likes that shape “For you”, and a daily top-paper notification.'**
  String get signInIntro;

  /// Screen-reader label of a spinner.
  ///
  /// In en, this message translates to:
  /// **'Checking sign-in options'**
  String get checkingSignIn;

  /// Shown when no sign-in method is available yet.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is being set up. Your likes and saved papers stay on this device for now.'**
  String get signInNotReady;

  /// Sign-in button.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// Sign-in button.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// Sign-in button.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get continueWithEmail;

  /// Text field label.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailAddress;

  /// Button: email me a sign-in code.
  ///
  /// In en, this message translates to:
  /// **'Send me a code'**
  String get sendCode;

  /// Error under the email field.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get enterValidEmail;

  /// Text above the code field.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}.'**
  String codeSent(String email);

  /// Text field label for the emailed code.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// Button: check the code and sign in.
  ///
  /// In en, this message translates to:
  /// **'Verify and sign in'**
  String get verifyAndSignIn;

  /// Error: the code is missing or too short.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get enterCode;

  /// Tooltip of the back button in the email sign-in steps.
  ///
  /// In en, this message translates to:
  /// **'Other sign-in options'**
  String get otherSignInOptions;

  /// Back button in the email sign-in steps.
  ///
  /// In en, this message translates to:
  /// **'Other options'**
  String get otherOptions;

  /// An error line in the account sheet.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorLine(String message);

  /// Sign-in error.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Check it and try again.'**
  String get errorBadCode;

  /// Sign-in error.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Ask for a new code.'**
  String get errorTooManyTries;

  /// Error: no internet.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get errorNetwork;

  /// Sign-in error.
  ///
  /// In en, this message translates to:
  /// **'Email sign-in is not available right now.'**
  String get errorMailNotConfigured;

  /// Any other error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// Title of the account sheet when signed in (the reader's own page).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youTitle;

  /// Screen-reader label of the account name.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String signedInAs(String name);

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// First confirmation dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// First confirmation dialog text.
  ///
  /// In en, this message translates to:
  /// **'This removes your account, synced saved papers, likes and notification settings from our servers.'**
  String get deleteAccountBody;

  /// Dialog button: go on to the next step.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// Second confirmation dialog title.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone'**
  String get deleteForeverTitle;

  /// Second confirmation dialog text.
  ///
  /// In en, this message translates to:
  /// **'Your account and its data will be deleted permanently. Delete it now?'**
  String get deleteForeverBody;

  /// Dialog button: delete the account for good.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// Row in the account sheet and title of the language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Screen-reader label of the Language row; name is the current language in its own script.
  ///
  /// In en, this message translates to:
  /// **'Language: {name}'**
  String languageRowLabel(String name);

  /// Title of the one-time card after an interest link (e.g. dentistry) was opened.
  ///
  /// In en, this message translates to:
  /// **'Picked for you'**
  String get welcomePickedForYou;

  /// Same title with the audience (sent by the server, already translated).
  ///
  /// In en, this message translates to:
  /// **'Picked for {audience}'**
  String welcomePickedFor(String audience);

  /// Card text when the interest has no headline. Reels are about 30 seconds long.
  ///
  /// In en, this message translates to:
  /// **'New research in 30-second reels.'**
  String get welcomeDefaultHeadline;

  /// Card text after the headline: the reader can remove the interest later.
  ///
  /// In en, this message translates to:
  /// **'Change anytime.'**
  String get welcomeChangeAnytime;

  /// Tooltip of the Remove button.
  ///
  /// In en, this message translates to:
  /// **'Remove {title} from my feeds'**
  String welcomeRemoveTooltip(String title);

  /// Tooltip of the Got it button.
  ///
  /// In en, this message translates to:
  /// **'Keep {title}'**
  String welcomeKeepTooltip(String title);

  /// Button: close the card and keep the interest.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// Bar on the mobile website. Keep PaperReels as is.
  ///
  /// In en, this message translates to:
  /// **'PaperReels is better in the app'**
  String get getAppText;

  /// Button: open the app store page.
  ///
  /// In en, this message translates to:
  /// **'Get the app'**
  String get getApp;

  /// Close button of a bar.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// Title of the blocking update page. Keep PaperReels as is.
  ///
  /// In en, this message translates to:
  /// **'Update PaperReels'**
  String get updateTitle;

  /// Update text when the server sends none.
  ///
  /// In en, this message translates to:
  /// **'A newer version of PaperReels is available.'**
  String get updateDefaultMessage;

  /// Update banner text.
  ///
  /// In en, this message translates to:
  /// **'Update available. {message}'**
  String updateBanner(String message);

  /// Tooltip of the banner's close button.
  ///
  /// In en, this message translates to:
  /// **'Dismiss update notice'**
  String get dismissUpdate;

  /// Update button on the website: reload the page.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get updateReload;

  /// Update button in the app: open the App Store / Play Store page.
  ///
  /// In en, this message translates to:
  /// **'Open the store'**
  String get updateOpenStore;

  /// Screen-reader frame: a label, then its text (e.g. a card's title and content). Keep both placeholders.
  ///
  /// In en, this message translates to:
  /// **'{label}: {text}'**
  String coreLabelled(String label, String text);

  /// Screen-reader frame: a scene's title, then its text, as two sentences.
  ///
  /// In en, this message translates to:
  /// **'{title}. {text}'**
  String coreTitleThenText(String title, String text);

  /// Separator between list items read by a screen reader, with its spacing (', ' in English; '、' in Japanese/Chinese, '، ' in Arabic).
  ///
  /// In en, this message translates to:
  /// **', '**
  String get coreListSeparator;

  /// Quotation marks around a claim shown big on screen. Use your language's quotation marks (« », „ “, 「 」...).
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String coreQuoted(String text);

  /// ONE opening quotation mark, drawn very large as decoration above a sentence (“ in English, « in French, „ in German, 「 in Japanese...). Only the mark, nothing else.
  ///
  /// In en, this message translates to:
  /// **'“'**
  String get coreOpenQuote;

  /// Small label above the scene that says why the paper matters; drawn in CAPITALS (write normal case). Max ~24 characters.
  ///
  /// In en, this message translates to:
  /// **'Why it matters'**
  String get coreWhyKicker;

  /// Screen-reader label of the 'why it matters' scene.
  ///
  /// In en, this message translates to:
  /// **'Why it matters: {text}'**
  String coreWhySummary(String text);

  /// Screen-reader label of a scene that quotes a sentence from the paper.
  ///
  /// In en, this message translates to:
  /// **'Quote: {text}'**
  String coreQuoteSummary(String text);

  /// Screen-reader label of a quote with its author.
  ///
  /// In en, this message translates to:
  /// **'Quote: {text} — by {by}'**
  String coreQuoteSummaryBy(String text, String by);

  /// Label of the first card in a before/after comparison (used when the reel has no label of its own). Drawn in CAPITALS. Short.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get coreBefore;

  /// Label of the second card in a before/after comparison (used when the reel has no label of its own). Drawn in CAPITALS. Short.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get coreAfter;

  /// Screen-reader label of a before/after comparison: each label with its text.
  ///
  /// In en, this message translates to:
  /// **'{beforeLabel}: {before}. {afterLabel}: {after}'**
  String coreCompareSummary(
    String beforeLabel,
    String before,
    String afterLabel,
    String after,
  );

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get storyTagQuiz;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap an answer'**
  String get storyHintTapAnswer;

  /// Heading shown when the quiz reveals its answer by itself (nobody tapped). Short.
  ///
  /// In en, this message translates to:
  /// **'The answer'**
  String get storyQuizTheAnswer;

  /// Heading after the reader picked the right answer. Short.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get storyQuizCorrect;

  /// Heading after the reader picked a wrong answer; friendly, not harsh. Short.
  ///
  /// In en, this message translates to:
  /// **'Not quite'**
  String get storyQuizNotQuite;

  /// Screen-reader word after an answer option that is the right one (lower case, it follows the option text).
  ///
  /// In en, this message translates to:
  /// **'correct'**
  String get storyOptionCorrect;

  /// Screen-reader word after the wrong option the reader picked (lower case).
  ///
  /// In en, this message translates to:
  /// **'wrong'**
  String get storyOptionWrong;

  /// Screen-reader word after the option the reader voted for in a poll (lower case).
  ///
  /// In en, this message translates to:
  /// **'your pick'**
  String get storyOptionPicked;

  /// Screen-reader label of an answer option: its letter (A, B, C, D) and its text.
  ///
  /// In en, this message translates to:
  /// **'{letter}. {text}'**
  String storyOptionLabel(String letter, String text);

  /// Screen-reader label of an answer option with its state word (correct / wrong / your pick).
  ///
  /// In en, this message translates to:
  /// **'{letter}. {text}, {state}'**
  String storyOptionLabelState(String letter, String text, String state);

  /// Big button: the statement is true. One short word.
  ///
  /// In en, this message translates to:
  /// **'True'**
  String get storyTrue;

  /// Big button: the statement is false. One short word.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get storyFalse;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'True or false?'**
  String get storyTagTrueFalse;

  /// Small hint under a story card (next to a pointing-hand icon). Short. Use the same words as the two buttons.
  ///
  /// In en, this message translates to:
  /// **'Tap True or False'**
  String get storyHintTapTrueFalse;

  /// Heading when the true/false answer is shown: the statement is true.
  ///
  /// In en, this message translates to:
  /// **'It is true'**
  String get storyItIsTrue;

  /// Heading when the true/false answer is shown: the statement is false.
  ///
  /// In en, this message translates to:
  /// **'It is false'**
  String get storyItIsFalse;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A poll that asks the reader's opinion.
  ///
  /// In en, this message translates to:
  /// **'Your take'**
  String get storyTagPoll;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap to vote'**
  String get storyHintTapVote;

  /// Small note after voting: the vote is not sent anywhere.
  ///
  /// In en, this message translates to:
  /// **'Your vote stays on this device'**
  String get storyPollLocal;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Guess the number'**
  String get storyTagGuess;

  /// Small hint under a story card (next to a pointing-hand icon). Short. Drag the slider, then confirm the guess.
  ///
  /// In en, this message translates to:
  /// **'Drag, then lock in'**
  String get storyHintDragLock;

  /// Screen-reader name of the slider that sets the reader's guess.
  ///
  /// In en, this message translates to:
  /// **'Your guess'**
  String get storyYourGuess;

  /// Screen-reader label of the button that confirms the guess.
  ///
  /// In en, this message translates to:
  /// **'Lock in my guess'**
  String get storyLockInGuess;

  /// Button that confirms the guess. Very short.
  ///
  /// In en, this message translates to:
  /// **'Lock in'**
  String get storyLockIn;

  /// Heading when the real number is shown (the reader did not guess). Short.
  ///
  /// In en, this message translates to:
  /// **'The real number'**
  String get storyRealNumber;

  /// Heading when the guess was exactly right. Short and cheerful.
  ///
  /// In en, this message translates to:
  /// **'Spot on'**
  String get storySpotOn;

  /// Heading: how far the guess was from the real number. amount already has its sign and unit (e.g. '▲ +12%').
  ///
  /// In en, this message translates to:
  /// **'{amount} off'**
  String storyGuessOff(String amount);

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A card the reader can turn over.
  ///
  /// In en, this message translates to:
  /// **'Flip card'**
  String get storyTagFlipCard;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap the card'**
  String get storyHintTapCard;

  /// Screen-reader label of the flip card showing its front.
  ///
  /// In en, this message translates to:
  /// **'Card front: {text}. Tap to flip.'**
  String storyCardFront(String text);

  /// Screen-reader label of the flip card showing its back.
  ///
  /// In en, this message translates to:
  /// **'Card back: {text}. Tap to flip.'**
  String storyCardBack(String text);

  /// Tag of an open-question card, and the label on the front of a flip card. Drawn in CAPITALS (write normal case). Short.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get storyQuestion;

  /// Label above the answer (open question, back of a flip card). Drawn in CAPITALS (write normal case). Short.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get storyAnswer;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap for the answer'**
  String get storyHintTapAnswerReveal;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A slider that compares before and now (used when the reel gives no title).
  ///
  /// In en, this message translates to:
  /// **'Before and now'**
  String get storyTagBeforeNow;

  /// Small hint under a story card (next to a pointing-hand icon). Short. The reader drags a slider handle.
  ///
  /// In en, this message translates to:
  /// **'Drag the handle'**
  String get storyHintDragHandle;

  /// Screen-reader name of a slider that compares two states.
  ///
  /// In en, this message translates to:
  /// **'{before} versus {after}'**
  String storyVersus(String before, String after);

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. Two options shown one above the other.
  ///
  /// In en, this message translates to:
  /// **'Side by side'**
  String get storyTagSideBySide;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap a side to focus it'**
  String get storyHintTapSide;

  /// Tiny badge between two compared sides ('versus'). Keep it to 2-4 characters; keep VS if that is usual in your language.
  ///
  /// In en, this message translates to:
  /// **'VS'**
  String get storyVs;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A closed gift card hiding a surprising fact.
  ///
  /// In en, this message translates to:
  /// **'Surprise'**
  String get storyTagSurprise;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get storyHintTapOpen;

  /// Screen-reader label of the closed gift card.
  ///
  /// In en, this message translates to:
  /// **'Closed gift: {teaser}. Tap to open.'**
  String storyClosedGift(String teaser);

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A summary of the main points.
  ///
  /// In en, this message translates to:
  /// **'Recap'**
  String get storyTagRecap;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap to show all'**
  String get storyHintShowAll;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get storyTagDidYouKnow;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap for more'**
  String get storyHintTapMore;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. One thing the reader can do next.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get storyTagNextStep;

  /// Button: read the paper or page. Very short.
  ///
  /// In en, this message translates to:
  /// **'Read it'**
  String get storyNextRead;

  /// Button: try the tool or demo yourself. Very short.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get storyNextTry;

  /// Button: ask a question about it. Very short.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get storyNextAsk;

  /// Button: share it. Very short.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get storyNextShare;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A short dialogue between a researcher and a skeptic.
  ///
  /// In en, this message translates to:
  /// **'Researcher vs skeptic'**
  String get storyTagDialogue;

  /// Small hint under a story card (next to a pointing-hand icon). Short. The next line of the dialogue.
  ///
  /// In en, this message translates to:
  /// **'Tap for the next line'**
  String get storyHintNextLine;

  /// Name above a dialogue bubble: the scientist who wrote the paper. Drawn in CAPITALS (write normal case). Short.
  ///
  /// In en, this message translates to:
  /// **'Researcher'**
  String get storyResearcher;

  /// Name above a dialogue bubble: the person who doubts the claim. Drawn in CAPITALS (write normal case). Short.
  ///
  /// In en, this message translates to:
  /// **'Skeptic'**
  String get storySkeptic;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A newspaper-style headline.
  ///
  /// In en, this message translates to:
  /// **'Headline'**
  String get storyTagHeadline;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. The one thing to remember.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get storyTagTakeaway;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A bold, provocative claim to check against the paper.
  ///
  /// In en, this message translates to:
  /// **'Hot take'**
  String get storyTagHotTake;

  /// Small hint under a story card (next to a pointing-hand icon). Short. What the paper really says about the claim.
  ///
  /// In en, this message translates to:
  /// **'Tap for the verdict'**
  String get storyHintVerdict;

  /// Verdict: the paper supports the claim.
  ///
  /// In en, this message translates to:
  /// **'The paper backs it up'**
  String get storyVerdictSupported;

  /// Verdict: the paper does not support the claim.
  ///
  /// In en, this message translates to:
  /// **'The paper does not back it up'**
  String get storyVerdictUnsupported;

  /// Verdict: the paper supports the claim only in part.
  ///
  /// In en, this message translates to:
  /// **'Only partly backed up'**
  String get storyVerdictPartly;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A 3-2-1 countdown before a result.
  ///
  /// In en, this message translates to:
  /// **'Countdown'**
  String get storyTagCountdown;

  /// Small hint under a story card (next to a pointing-hand icon). Short.
  ///
  /// In en, this message translates to:
  /// **'Tap to skip'**
  String get storyHintSkip;

  /// Tag at the top of a story card, drawn in CAPITALS (write normal case). Short: max ~20 characters. A playful exclamation over an emoji burst. One short word.
  ///
  /// In en, this message translates to:
  /// **'Boom'**
  String get storyTagBoom;

  /// Small hint under a story card (next to a pointing-hand icon). Short. The emojis burst out again.
  ///
  /// In en, this message translates to:
  /// **'Tap to burst again'**
  String get storyHintBurst;

  /// Kicker (small label) above a card that defines a term. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Definition'**
  String get explainKickerDefinition;

  /// Line under a definition that gives an example (the example text comes from the reel).
  ///
  /// In en, this message translates to:
  /// **'For example: {example}'**
  String explainForExample(String example);

  /// Kicker above a card that compares an idea to something familiar. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Analogy'**
  String get explainKickerAnalogy;

  /// Small words between two cards: [idea] is like [familiar thing]. Next to a ≈ sign. Keep very short.
  ///
  /// In en, this message translates to:
  /// **'is like'**
  String get explainIsLike;

  /// Screen-reader summary of the analogy card.
  ///
  /// In en, this message translates to:
  /// **'{thing} is like {analogy}. {why}'**
  String explainAnalogySummary(String thing, String analogy, String why);

  /// Kicker above a card that explains an idea in the simplest words, as to a small child. ALL CAPS in the UI. Keep it short (max ~24 characters).
  ///
  /// In en, this message translates to:
  /// **'Explain like I\'m five'**
  String get explainKickerEli5;

  /// A simple sentence shown in quotation marks. Use your language's usual quotation marks.
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String explainQuoted(String text);

  /// Kicker above two or three one-line takeaways ("too long; didn't read" = the short version). ALL CAPS in the UI. Max ~16 characters; a short word like "In short" is fine.
  ///
  /// In en, this message translates to:
  /// **'TL;DR'**
  String get explainKickerTldr;

  /// Kicker above one question and its answer (frequently asked question). ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get explainKickerFaq;

  /// ONE letter (or one character) inside a small round badge next to the question: the first letter of "Question" in your language.
  ///
  /// In en, this message translates to:
  /// **'Q'**
  String get explainFaqQ;

  /// ONE letter (or one character) inside a small round badge next to the answer: the first letter of "Answer" in your language.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get explainFaqA;

  /// Screen-reader summary of the question and answer card.
  ///
  /// In en, this message translates to:
  /// **'Question: {question} Answer: {answer}'**
  String explainFaqSummary(String question, String answer);

  /// Kicker above a short list of terms and their meanings. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Glossary'**
  String get explainKickerGlossary;

  /// Kicker above a card that shows a common belief (crossed out) and the fact. ALL CAPS in the UI. Max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Myth or fact'**
  String get explainKickerMythFact;

  /// Tag on the panel with the wrong belief (next to an ✗ icon). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Myth'**
  String get explainMyth;

  /// Tag on the panel with the true statement (next to a ✓ icon). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Fact'**
  String get explainFact;

  /// Screen-reader summary of the myth/fact card.
  ///
  /// In en, this message translates to:
  /// **'Myth: {myth}. Fact: {fact}'**
  String explainMythFactSummary(String myth, String fact);

  /// Kicker above a card with strengths (+) and limits (−). ALL CAPS in the UI. Max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Pros and cons'**
  String get explainKickerProsCons;

  /// Heading of the list of strengths (each item has a + badge). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Pros'**
  String get explainPros;

  /// Heading of the list of weaknesses (each item has a − badge). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Cons'**
  String get explainCons;

  /// Screen-reader summary of the pros and cons card.
  ///
  /// In en, this message translates to:
  /// **'{title}. Pros: {pros}. Cons: {cons}'**
  String explainProsConsSummary(String title, String pros, String cons);

  /// Kicker above a card: a cause, an arrow, and its effect. ALL CAPS in the UI. Max ~20 characters.
  ///
  /// In en, this message translates to:
  /// **'Cause and effect'**
  String get explainKickerCauseEffect;

  /// Tag on the cause panel (next to a flag icon). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Cause'**
  String get explainCause;

  /// Tag on the effect panel (next to a lightning icon). ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get explainEffect;

  /// Screen-reader summary: the cause.
  ///
  /// In en, this message translates to:
  /// **'Cause: {text}'**
  String explainCauseLine(String text);

  /// Screen-reader summary: the effect.
  ///
  /// In en, this message translates to:
  /// **'Effect: {text}'**
  String explainEffectLine(String text);

  /// Kicker above a 2×2 grid of four boxes between two axes. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Two by two'**
  String get explainKickerMatrix;

  /// Screen-reader summary of the 2×2 grid. The axis names and box texts come from the reel.
  ///
  /// In en, this message translates to:
  /// **'Vertical axis: {y}. Horizontal axis: {x}. The four boxes, in reading order: {cells}.'**
  String explainMatrixSummary(String y, String x, String cells);

  /// Screen-reader: the box of the 2×2 grid that is highlighted (it has a star).
  ///
  /// In en, this message translates to:
  /// **'Highlighted: {cell}.'**
  String explainMatrixHighlighted(String cell);

  /// Kicker above two overlapping circles (a Venn diagram): what two things share. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Overlap'**
  String get explainKickerVenn;

  /// Legend of the part of one circle that does not overlap the other.
  ///
  /// In en, this message translates to:
  /// **'{name} only'**
  String explainVennOnly(String name);

  /// Legend of the overlap of the two circles (what both share). One short word.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get explainVennBoth;

  /// Kicker above a to-do list with ticked and empty boxes. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get explainKickerChecklist;

  /// Small word at the end of a checklist row that is ticked. Lower case. Max ~10 characters.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get explainDone;

  /// Small word at the end of a checklist row that is not ticked yet. Lower case. Max ~10 characters.
  ///
  /// In en, this message translates to:
  /// **'to do'**
  String get explainToDo;

  /// Screen-reader word for a checklist row that is not ticked.
  ///
  /// In en, this message translates to:
  /// **'not done'**
  String get explainNotDone;

  /// Kicker above a small flowchart: a start, a yes/no question, and two outcomes. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Flowchart'**
  String get explainKickerFlowchart;

  /// Tag on the outcome when the answer to the flowchart question is yes. ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get explainYes;

  /// Tag on the outcome when the answer to the flowchart question is no. ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get explainNo;

  /// Screen-reader summary of the flowchart.
  ///
  /// In en, this message translates to:
  /// **'{title}. Start: {start}. Question: {question} Yes: {yes}. No: {no}'**
  String explainFlowchartSummary(
    String title,
    String start,
    String question,
    String yes,
    String no,
  );

  /// Kicker above numbered stages joined by arrows (a process, step after step). ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get explainKickerPipeline;

  /// Screen-reader: one numbered stage of the pipeline (lower case, it sits inside a list).
  ///
  /// In en, this message translates to:
  /// **'stage {number}, {name}'**
  String explainStage(int number, String name);

  /// Kicker above stacked layers (a stack, widest at the bottom). ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get explainKickerLayers;

  /// Small tag on the top layer of the stack. ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get explainLayersTop;

  /// Small tag on the bottom layer of the stack. ALL CAPS in the UI. One short word.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get explainLayersBase;

  /// Screen-reader summary of the layer stack.
  ///
  /// In en, this message translates to:
  /// **'{title}, from top to base: {layers}'**
  String explainLayersSummary(String title, String layers);

  /// Kicker above a tree diagram: one root, its branches and their leaves. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get explainKickerTree;

  /// Screen-reader summary of the tree diagram.
  ///
  /// In en, this message translates to:
  /// **'{root} splits into {branches}'**
  String explainTreeSummary(String root, String branches);

  /// Kicker above stages arranged in a loop. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Cycle'**
  String get explainKickerCycle;

  /// Last line of a numbered loop: after the last stage it starts again at stage 1.
  ///
  /// In en, this message translates to:
  /// **'Then back to {first}'**
  String explainCycleBackTo(int first);

  /// Screen-reader summary of the loop: the stages in order, then back to the first one.
  ///
  /// In en, this message translates to:
  /// **'{title}: {stages}, and back to {first}'**
  String explainCycleSummary(String title, String stages, String first);

  /// Kicker above dated events on a vertical line. ALL CAPS in the UI. Max ~16 characters.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get explainKickerTimeline;

  /// What kind of review the paper had: it appeared in a journal that checks papers with independent experts.
  ///
  /// In en, this message translates to:
  /// **'Peer-reviewed journal'**
  String get metaVenuePeerReviewed;

  /// What kind of review the paper had: an early version posted before expert review.
  ///
  /// In en, this message translates to:
  /// **'Preprint, not yet peer reviewed'**
  String get metaVenuePreprint;

  /// What kind of publication: a paper presented at a scientific conference.
  ///
  /// In en, this message translates to:
  /// **'Conference paper'**
  String get metaVenueConference;

  /// What kind of publication: a university thesis (doctoral or master's).
  ///
  /// In en, this message translates to:
  /// **'Thesis'**
  String get metaVenueThesis;

  /// Screen-reader label of a link card (to the code or the PDF); the label comes from the reel.
  ///
  /// In en, this message translates to:
  /// **'{label}, opens in the browser'**
  String metaLinkLabel(String label);

  /// Small line on a link card: tapping it opens the web browser.
  ///
  /// In en, this message translates to:
  /// **'Opens in your browser'**
  String get metaOpensInBrowser;

  /// How to get the paper's dataset: anyone can download it.
  ///
  /// In en, this message translates to:
  /// **'Public: download it'**
  String get metaDatasetPublic;

  /// How to get the paper's dataset: ask the authors.
  ///
  /// In en, this message translates to:
  /// **'Available on request'**
  String get metaDatasetOnRequest;

  /// How to get the paper's dataset: it is not shared.
  ///
  /// In en, this message translates to:
  /// **'Not public'**
  String get metaDatasetPrivate;

  /// Screen-reader summary of a card about one limitation of the study.
  ///
  /// In en, this message translates to:
  /// **'Limit: {headline}. {detail}'**
  String metaLimitSummary(String headline, String detail);

  /// Question above the reproducibility status: can other people repeat this work with the authors' code?
  ///
  /// In en, this message translates to:
  /// **'Can you rerun it?'**
  String get metaReproQuestion;

  /// Reproducibility status: the authors published their code. Short.
  ///
  /// In en, this message translates to:
  /// **'Code released'**
  String get metaReproReleased;

  /// Reproducibility status: only part of the code or data is published. Short.
  ///
  /// In en, this message translates to:
  /// **'Partly released'**
  String get metaReproPartial;

  /// Reproducibility status: no code is published. Short.
  ///
  /// In en, this message translates to:
  /// **'Not released'**
  String get metaReproNotReleased;

  /// Screen-reader summary of a card with a privacy, safety or fairness point.
  ///
  /// In en, this message translates to:
  /// **'Ethics: {note}'**
  String metaEthicsSummary(String note);

  /// Small line naming another paper by its arXiv id.
  ///
  /// In en, this message translates to:
  /// **'Paper {id}'**
  String metaPaperId(String id);

  /// Small note under a histogram (vertical bars): what the counts above the bars are measured in. The unit comes from the reel.
  ///
  /// In en, this message translates to:
  /// **'Counts in {unit}'**
  String chartCountsIn(String unit);

  /// Small note under a line chart: what the horizontal axis (left to right) shows. Short.
  ///
  /// In en, this message translates to:
  /// **'Across: {label}'**
  String chartAcross(String label);

  /// Small note under a line chart: the unit of the numbers on the line. Short.
  ///
  /// In en, this message translates to:
  /// **'Values in {unit}'**
  String chartValuesIn(String unit);

  /// Small label under the left end of a trend line: the first value. Lower case, very short.
  ///
  /// In en, this message translates to:
  /// **'start {value}'**
  String chartSparkStart(String value);

  /// Small label under the right end of a trend line: the latest value. Lower case, very short.
  ///
  /// In en, this message translates to:
  /// **'now {value}'**
  String chartSparkNow(String value);

  /// Legend line under a scatter plot: an empty (outlined) circle is a data point that has no label. Short, one line on a phone.
  ///
  /// In en, this message translates to:
  /// **'Hollow dot: a point without a name'**
  String get chartHollowDot;

  /// A measured value with its low and high bounds (an error bar), shown on screen and read aloud. Keep the numbers as given.
  ///
  /// In en, this message translates to:
  /// **'{value} ({low} to {high})'**
  String chartRange(String value, String low, String high);

  /// Same as chartRange when the unit is a word, said once at the end. Keep the numbers as given.
  ///
  /// In en, this message translates to:
  /// **'{value} ({low} to {high}) {unit}'**
  String chartRangeUnit(String value, String low, String high, String unit);

  /// Read aloud after a before/after chart: whether the value went up, went down or stayed the same. One word each, lower case.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{up} down{down} other{unchanged}}'**
  String chartDirection(String direction);

  /// Screen-reader text of a small trend line: the latest value, whether it went up or down from the first one, then all the values in order.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{{last}, up from {first}. Trend: {trend}} down{{last}, down from {first}. Trend: {trend}} other{{last}, unchanged from {first}. Trend: {trend}}}'**
  String chartSparklineSummary(
    String direction,
    String last,
    String first,
    String trend,
  );

  /// Screen-reader text of a scatter plot: the vertical axis name, the horizontal axis name, then the points as (x, y).
  ///
  /// In en, this message translates to:
  /// **'{yLabel} against {xLabel}: {points}'**
  String chartScatterSummary(String yLabel, String xLabel, String points);

  /// Screen-reader text of a dial (gauge): the value and the two ends of the dial.
  ///
  /// In en, this message translates to:
  /// **'{value} on a scale from {min} to {max}'**
  String chartGaugeSummary(String value, String min, String max);

  /// Screen-reader text of a percentage ring: the number, the word percent, then what it is about (may be empty). Example: "45 percent of patients improved".
  ///
  /// In en, this message translates to:
  /// **'{percent} percent {label}'**
  String chartPercentSummary(String percent, String label);

  /// Screen-reader text of a grid of 100 squares with some filled: how many out of 100, then what they stand for (may be empty).
  ///
  /// In en, this message translates to:
  /// **'{filled} out of 100 {label}'**
  String chartWaffleSummary(String filled, String label);

  /// Screen-reader text of a change between two values: up, down or no change, from the old value to the new one.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{up from {from} to {to}} down{down from {from} to {to}} other{no change from {from} to {to}}}'**
  String chartDeltaSummary(String direction, String from, String to);

  /// Same as chartDeltaSummary with the size of the change. The no-change case leaves the amount out.
  ///
  /// In en, this message translates to:
  /// **'{direction, select, up{up by {change}, from {from} to {to}} down{down by {change}, from {from} to {to}} other{no change: {from} to {to}}}'**
  String chartDeltaSummaryBy(
    String direction,
    String from,
    String to,
    String change,
  );

  /// Screen-reader text: what a number is about, then the sentence about it (e.g. "Accuracy: up by 9%, from 62% to 71%"). Use the colon of your language.
  ///
  /// In en, this message translates to:
  /// **'{label}: {text}'**
  String chartLabelled(String label, String text);

  /// Read by screen readers only (not drawn). A drawing of a cell with numbered parts; kind is a cell type from sciCell*, parts lists 'name, note' pairs. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{kind} with {count} part: {parts}} other{{kind} with {count} parts: {parts}}}'**
  String sciCellSummary(int count, String kind, String parts);

  /// Read by screen readers only (not drawn). Kind of cell in a science drawing.
  ///
  /// In en, this message translates to:
  /// **'Animal cell'**
  String get sciCellAnimal;

  /// Read by screen readers only (not drawn). Kind of cell in a science drawing.
  ///
  /// In en, this message translates to:
  /// **'Bacterium'**
  String get sciCellBacterium;

  /// Read by screen readers only (not drawn). Kind of cell in a science drawing (a nerve cell).
  ///
  /// In en, this message translates to:
  /// **'Neuron'**
  String get sciCellNeuron;

  /// Read by screen readers only (not drawn). Kind of particle in a science drawing.
  ///
  /// In en, this message translates to:
  /// **'Virus'**
  String get sciCellVirus;

  /// Read by screen readers only (not drawn). A cell of no particular kind in a science drawing.
  ///
  /// In en, this message translates to:
  /// **'Cell'**
  String get sciCellGeneric;

  /// Read by screen readers only (not drawn). An electric circuit drawing; parts lists each part's kind and label (e.g. 'resistor R1 10 Ω'). Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Series circuit of {count} part: {parts}} other{Series circuit of {count} parts: {parts}}}'**
  String sciCircuitSummary(int count, String parts);

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: an electronic resistor.
  ///
  /// In en, this message translates to:
  /// **'resistor'**
  String get sciPartResistor;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: an electronic capacitor.
  ///
  /// In en, this message translates to:
  /// **'capacitor'**
  String get sciPartCapacitor;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: an electronic inductor (coil).
  ///
  /// In en, this message translates to:
  /// **'inductor'**
  String get sciPartInductor;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: a battery.
  ///
  /// In en, this message translates to:
  /// **'battery'**
  String get sciPartBattery;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: a light-emitting diode; keep the abbreviation if your language uses it.
  ///
  /// In en, this message translates to:
  /// **'LED'**
  String get sciPartLed;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: an electric switch.
  ///
  /// In en, this message translates to:
  /// **'switch'**
  String get sciPartSwitch;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: electrical ground (earth).
  ///
  /// In en, this message translates to:
  /// **'ground'**
  String get sciPartGround;

  /// Read by screen readers only (not drawn). Circuit part in a list, lower case like a common noun: an operational amplifier.
  ///
  /// In en, this message translates to:
  /// **'op-amp'**
  String get sciPartOpamp;

  /// Read by screen readers only (not drawn). A plot of one quantity against another, then its labelled points as (x, y).
  ///
  /// In en, this message translates to:
  /// **'{yLabel} against {xLabel}: {points}'**
  String sciPlotSummary(String yLabel, String xLabel, String points);

  /// Read by screen readers only (not drawn). A phase diagram: two axes split into named regions.
  ///
  /// In en, this message translates to:
  /// **'{yLabel} against {xLabel}, regions {regions}'**
  String sciPhaseSummary(String yLabel, String xLabel, String regions);

  /// Read by screen readers only (not drawn). Where the studied case sits on the phase diagram.
  ///
  /// In en, this message translates to:
  /// **'{marker} is in {region}'**
  String sciPhaseMarker(String marker, String region);

  /// Label drawn next to the dashed mean line of a distribution curve, and read by screen readers. Lower case, short.
  ///
  /// In en, this message translates to:
  /// **'mean {value}'**
  String sciMean(String value);

  /// Label drawn under the spread bracket of a distribution curve (how wide it is), and read by screen readers. Lower case, short.
  ///
  /// In en, this message translates to:
  /// **'spread {value}'**
  String sciSpread(String value);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Normal distribution of {label}'**
  String sciDistNormal(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Right-skewed distribution of {label}'**
  String sciDistSkewedRight(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Left-skewed distribution of {label}'**
  String sciDistSkewedLeft(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Bimodal distribution of {label}'**
  String sciDistBimodal(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Uniform distribution of {label}'**
  String sciDistUniform(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Heavy-tailed distribution of {label}'**
  String sciDistHeavyTail(String label);

  /// Read by screen readers only (not drawn). The shape of a statistical distribution and what it measures (the statistics term).
  ///
  /// In en, this message translates to:
  /// **'Distribution of {label}'**
  String sciDistOther(String label);

  /// Read by screen readers only (not drawn). What a symbol in an equation stands for.
  ///
  /// In en, this message translates to:
  /// **'{symbol} is {meaning}'**
  String sciEquationTerm(String symbol, String meaning);

  /// Read by screen readers only (not drawn). A geometric shape and its measures (name = value unit).
  ///
  /// In en, this message translates to:
  /// **'{shape}: {measures}'**
  String sciGeometrySummary(String shape, String measures);

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get sciShapeTriangle;

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get sciShapeRectangle;

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get sciShapeCircle;

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Pentagon'**
  String get sciShapePentagon;

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Hexagon'**
  String get sciShapeHexagon;

  /// Read by screen readers only (not drawn). Name of a geometric shape.
  ///
  /// In en, this message translates to:
  /// **'Cube'**
  String get sciShapeCube;

  /// Read by screen readers only (not drawn). Values compared on a logarithmic ruler.
  ///
  /// In en, this message translates to:
  /// **'On a log scale: {items}'**
  String sciMagnitudeSummary(String items);

  /// Small note drawn under a logarithmic ruler: every tick mark is ten times the previous one. Keep ×10 as is. Short (one line on a phone).
  ///
  /// In en, this message translates to:
  /// **'log scale: each tick is ×10'**
  String get sciLogScaleNote;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get sciRegionNorthAmerica;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'South America'**
  String get sciRegionSouthAmerica;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get sciRegionEurope;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'Africa'**
  String get sciRegionAfrica;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get sciRegionAsia;

  /// Continent name drawn on a small schematic world map (12 px, may wrap to 2 lines) and in its legend.
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get sciRegionOceania;

  /// Map legend: the place is the whole world (not one continent). Short.
  ///
  /// In en, this message translates to:
  /// **'Worldwide'**
  String get sciRegionWorld;

  /// Read by screen readers only (not drawn). Places pinned on a world map, each with its region in brackets. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} place: {places}} other{{count} places: {places}}}'**
  String sciMapSummary(int count, String places);

  /// Read by screen readers only (not drawn). Size of a grid of numbers (rows by columns), then each row.
  ///
  /// In en, this message translates to:
  /// **'{rows} by {cols} matrix: {cells}'**
  String sciMatrixSummary(int rows, int cols, String cells);

  /// Read by screen readers only (not drawn). A row of a number grid that has no name of its own. Lower case.
  ///
  /// In en, this message translates to:
  /// **'row {number}'**
  String sciMatrixRow(int number);

  /// Read by screen readers only (not drawn). A molecule drawing: how many atoms, laid out in a chain (a chain shape), then the atoms. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} atom in a chain: {atoms}} other{{count} atoms in a chain: {atoms}}}'**
  String sciMoleculeChain(int count, String atoms);

  /// Read by screen readers only (not drawn). A molecule drawing: how many atoms, laid out in a ring (a ring shape), then the atoms. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} atom in a ring: {atoms}} other{{count} atoms in a ring: {atoms}}}'**
  String sciMoleculeRing(int count, String atoms);

  /// Read by screen readers only (not drawn). A molecule drawing: how many atoms, laid out in a star (a star shape), then the atoms. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} atom in a star: {atoms}} other{{count} atoms in a star: {atoms}}}'**
  String sciMoleculeStar(int count, String atoms);

  /// Read by screen readers only (not drawn). A molecule drawing: how many atoms, then the atoms. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} atom: {atoms}} other{{count} atoms: {atoms}}}'**
  String sciMoleculeAtoms(int count, String atoms);

  /// Read by screen readers only (not drawn). A network drawing: how many nodes (points), then their names. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} node: {names}} other{{count} nodes: {names}}}'**
  String sciNetworkNodes(int count, String names);

  /// Read by screen readers only (not drawn). A network drawing: how many links (lines between nodes), then each link. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} link: {links}} other{{count} links: {links}}}'**
  String sciNetworkLinks(int count, String links);

  /// Read by screen readers only (not drawn). One link of a network: a line from one node to another.
  ///
  /// In en, this message translates to:
  /// **'{nodeA} to {nodeB}'**
  String sciNetworkLink(String nodeA, String nodeB);

  /// Read by screen readers only (not drawn). A neural network drawing: how many layers, then each layer's name and size. Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} layer: {layers}} other{{count} layers: {layers}}}'**
  String sciNeuralLayers(int count, String layers);

  /// Read by screen readers only (not drawn). An orbit drawing: the central body, then the bodies that circle it (with their period). Always write {count} as the number in every plural branch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{center} with {count} body in orbit: {bodies}} other{{center} with {count} bodies in orbit: {bodies}}}'**
  String sciOrbitSummary(int count, String center, String bodies);

  /// Read by screen readers only (not drawn). A value and what it means in everyday terms (e.g. '5 km equals about 3 miles').
  ///
  /// In en, this message translates to:
  /// **'{amount} equals {meaning}'**
  String sciUnitEquals(String amount, String meaning);

  /// Read by screen readers only (not drawn). A vector field drawing (arrows that show a flow): its kind, then its label.
  ///
  /// In en, this message translates to:
  /// **'{field}: {label}'**
  String sciFieldSummary(String field, String label);

  /// Label drawn under a vector field (arrows showing a flow): how strong the flow is. Lower case, short.
  ///
  /// In en, this message translates to:
  /// **'strength {value}'**
  String sciStrength(String value);

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): arrows turning around a centre.
  ///
  /// In en, this message translates to:
  /// **'Rotation field'**
  String get sciFieldRotation;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): arrows pointing out from a centre.
  ///
  /// In en, this message translates to:
  /// **'Source field'**
  String get sciFieldSource;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): arrows pointing into a centre.
  ///
  /// In en, this message translates to:
  /// **'Sink field'**
  String get sciFieldSink;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): a saddle point: in along one axis, out along the other.
  ///
  /// In en, this message translates to:
  /// **'Saddle field'**
  String get sciFieldSaddle;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): layers sliding past each other.
  ///
  /// In en, this message translates to:
  /// **'Shear field'**
  String get sciFieldShear;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): all arrows the same direction.
  ///
  /// In en, this message translates to:
  /// **'Uniform field'**
  String get sciFieldUniform;

  /// Read by screen readers only (not drawn). Kind of vector field (physics/maths term): a field of arrows of no named kind.
  ///
  /// In en, this message translates to:
  /// **'Vector field'**
  String get sciFieldOther;

  /// Label drawn under a wave (and read by screen readers): how often it repeats. Lower case, short.
  ///
  /// In en, this message translates to:
  /// **'frequency {value}'**
  String sciFrequency(String value);

  /// Label drawn beside a wave's height marker (and read by screen readers). Lower case, short (fits about 120 px).
  ///
  /// In en, this message translates to:
  /// **'amplitude {value}'**
  String sciAmplitude(String value);

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): smooth up-and-down wave.
  ///
  /// In en, this message translates to:
  /// **'Sine wave'**
  String get sciWaveSine;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): jumps between two levels.
  ///
  /// In en, this message translates to:
  /// **'Square wave'**
  String get sciWaveSquare;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): rises slowly, drops at once.
  ///
  /// In en, this message translates to:
  /// **'Sawtooth wave'**
  String get sciWaveSawtooth;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): short spikes.
  ///
  /// In en, this message translates to:
  /// **'Pulse wave'**
  String get sciWavePulse;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): gets smaller over time.
  ///
  /// In en, this message translates to:
  /// **'Decaying wave'**
  String get sciWaveDecay;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): frequency rises over time.
  ///
  /// In en, this message translates to:
  /// **'Chirp'**
  String get sciWaveChirp;

  /// Read by screen readers only (not drawn). Kind of wave (physics/signal term): any other wave.
  ///
  /// In en, this message translates to:
  /// **'Wave'**
  String get sciWaveOther;

  /// Bottom navigation bar: the reels feed (like Home in TikTok or Instagram).
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Button next to the feed tabs: shows or hides the row of topic chips (AI, Security, Mathematics, ...).
  ///
  /// In en, this message translates to:
  /// **'Filter by topic'**
  String get filterTopics;

  /// Same button while a topic is picked; name is the picked topic.
  ///
  /// In en, this message translates to:
  /// **'Filter by topic, now: {name}'**
  String filterTopicsOn(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'it',
    'ja',
    'pt',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
