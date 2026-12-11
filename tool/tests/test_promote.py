"""Offline tests: the promote scripts against a fake API. Run: python3 -m unittest discover -s tool/tests"""
import os, sys, unittest
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import asc_promote, play_promote  # noqa: E402


class Fake:
    def __init__(self, routes):
        self.routes, self.calls = routes, []
    def __call__(self, method, path, body=None, **q):
        key = path.split("/androidpublisher/v3/applications/")[-1]
        self.calls.append((method, key))
        for (m, suffix), resp in self.routes.items():
            if m == method and key.endswith(suffix):
                return resp
        raise AssertionError(f"unexpected {method} {key}")


class Play(unittest.TestCase):
    def routes(self, status="completed"):
        return {("POST", "/edits"): {"id": "e1"},
                ("GET", "/tracks/internal"): {"releases": [{"versionCodes": ["12"], "status": status, "name": "1.0"}]},
                ("PUT", "/tracks/production"): {}, ("POST", ":commit"): {}, ("DELETE", "/edits/e1"): {}}
    def test_dry_run_deletes_edit_and_changes_nothing(self):
        f = Fake(self.routes()); out = []
        play_promote.plan(f, "p", 12, False, out.append)
        self.assertNotIn(("PUT", "p/edits/e1/tracks/production"), f.calls)
        self.assertIn(("DELETE", "p/edits/e1"), f.calls)
    def test_promote_commits(self):
        f = Fake(self.routes()); play_promote.plan(f, "p", 12, True, lambda s: None)
        self.assertIn(("POST", "p/edits/e1:commit"), f.calls)
    def test_unknown_code_exits_and_cleans_up(self):
        f = Fake(self.routes())
        with self.assertRaises(SystemExit): play_promote.plan(f, "p", 99, True, lambda s: None)
        self.assertIn(("DELETE", "p/edits/e1"), f.calls)
    def test_draft_release_refused(self):
        with self.assertRaises(SystemExit): play_promote.plan(Fake(self.routes("draft")), "p", 12, True, lambda s: None)


class Asc(unittest.TestCase):
    def api(self, state="PREPARE_FOR_SUBMISSION", builds=True):
        self.calls = []
        def call(method, path, body=None, **q):
            self.calls.append((method, path))
            if path == "/v1/apps": return {"data": [{"id": "A"}]}
            if path == "/v1/builds": return {"data": [{"id": "B", "attributes": {"version": "7", "usesNonExemptEncryption": False}}] if builds else []}
            if path.endswith("/appStoreVersions") and method == "GET": return {"data": [{"id": "V", "attributes": {"appStoreState": state}}]}
            if path == "/v1/reviewSubmissions" and method == "POST": return {"data": {"id": "S"}}
            return {}
        return call
    def test_dry_run_reads_only(self):
        asc_promote.plan(self.api(), "b", "1.0", False, lambda s: None)
        self.assertTrue(all(m == "GET" for m, _ in self.calls))
    def test_submit_sequence(self):
        asc_promote.plan(self.api(), "b", "1.0", True, lambda s: None)
        self.assertEqual([c for c in self.calls if c[0] != "GET"],
            [("PATCH", "/v1/appStoreVersions/V/relationships/build"), ("POST", "/v1/reviewSubmissions"),
             ("POST", "/v1/reviewSubmissionItems"), ("PATCH", "/v1/reviewSubmissions/S")])
    def test_no_build(self):
        with self.assertRaises(SystemExit): asc_promote.plan(self.api(builds=False), "b", "1.0", True, lambda s: None)
    def test_version_in_review_refused(self):
        with self.assertRaises(SystemExit): asc_promote.plan(self.api("IN_REVIEW"), "b", "1.0", True, lambda s: None)


if __name__ == "__main__":
    unittest.main()
