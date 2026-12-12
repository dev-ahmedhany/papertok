# PaperReels — store listing (Google Play + App Store)

App name: **PaperReels** · id `com.zadcode.paperreels` · publisher **Zad Code**
Language: English (US). Character counts are checked by `python3 docs/check-listing.py` (see bottom).

## Name and short texts

| Field | Limit | Text |
|---|---|---|
| App name (both stores) | 30 | `PaperReels` |
| Play — short description | 80 | `Research papers as 30-second animated reels. Swipe, listen, learn.` |
| App Store — subtitle | 30 | `Research papers, as reels` |
| App Store — promotional text | 170 | `Research papers from every arXiv topic, retold as 30-second animated reels in plain English, with voice. Open a topic from a link. Swipe up, listen, save. No ads.` |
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
• A daily notification with the top paper of the day (you can turn it off at any time).
• "For you": recommendations that learn from the papers you save and like.
• Saved papers: keep the ones you want to come back to.
• Read the original in one tap: every reel links to the paper on arXiv and to the discussion on alphaXiv.
• Accounts with Google, Apple or email, so your saved papers follow you to a new phone. An account is optional for browsing.
• No ads. No tracking.

WHERE THE PAPERS COME FROM
Paper titles, authors and abstracts come from arXiv. The "Hot" ranking comes from alphaXiv. The "Trending" ranking comes from Hugging Face Daily Papers. PaperReels is an independent app and is not affiliated with or endorsed by arXiv, alphaXiv or Hugging Face.

HONEST ABOUT THE SUMMARIES
The reels are short summaries written with the help of AI from each paper's abstract. They simplify, and they can contain mistakes. They are a way to discover papers, not a substitute for reading them. Numbers shown in a reel come from the abstract; check the original paper before relying on them.

YOUR DATA
We collect only what the app needs: your email (and name, if you give it), the papers you save and like, a push-notification token, and crash reports. We never sell data and there is no advertising. You can delete your account and all its data inside the app. Full policy: see the Privacy Policy link on this page.

Built by Zad Code.
```

## Release notes — 1.0.0 (2)

```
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

Run `python3 docs/check-listing.py` — it prints the length of every field against its limit.
