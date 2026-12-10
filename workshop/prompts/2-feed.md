Do steps 1 and 2 of the plan.
- lib/api: Reel and Scene models with tolerant fromJson (unknown fields ignored, unknown scene types kept as "unknown"), and an ApiClient for GET /feed/{feed}?limit=10&cursor=…
- lib/feed: full-screen vertical PageView, one page per reel, tabs Hot · Trending · New. Each page shows emoji, title, authors for now. Load more when 3 reels are left.
- A unit test that parses sample-feed.json.
Then run flutter analyze and flutter test and fix every issue.
