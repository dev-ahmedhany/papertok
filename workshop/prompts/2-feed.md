Do steps 1 and 2 of PLAN.md.
- lib/api: Reel and Scene models with tolerant fromJson (unknown fields ignored, unknown scene types kept as "unknown"), and an ApiClient for GET /feed/{feed}?limit=10&cursor=…
- lib/feed: full-screen vertical PageView, one page per reel, tabs Hot · Trending · New. Each page shows emoji, title, authors for now. Load the next page when 3 or fewer reels are left.
- Replace the default test/widget_test.dart (it doesn't match your app) with a unit test that parses sample-feed.json.
Then run flutter analyze and flutter test and fix every issue.
