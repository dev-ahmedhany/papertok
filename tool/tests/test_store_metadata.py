"""Store listing as code in ten languages, the screenshot captions and the legal pages' language note.
Run: python3 -m unittest discover -s tool/tests"""
import copy
import importlib.util
import json
import os
import re
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import store_metadata as sm  # noqa: E402

DOC = sm.LISTING.read_text(encoding="utf-8")
LANGS = ("en", "es", "fr", "pt", "it", "de", "hi", "ja", "zh", "ar")
FIELDS = ("name", "short", "subtitle", "promo", "keywords", "full", "notes")


class Locales(unittest.TestCase):
    def test_the_ten_languages_and_their_store_codes(self):
        self.assertEqual(tuple(sm.LOCALES), LANGS)
        self.assertEqual([p for p, _ in sm.LOCALES.values()],
                         ["en-US", "es-ES", "fr-FR", "pt-BR", "it-IT", "de-DE", "hi-IN", "ja-JP", "zh-CN", "ar"])
        self.assertEqual([i for _, i in sm.LOCALES.values()],
                         ["en-US", "es-ES", "fr-FR", "pt-BR", "it", "de-DE", "hi", "ja", "zh-Hans", "ar-SA"])

    def test_codes_are_languages_fastlane_accepts(self):
        self.assertEqual(sm.locale_problems(), [])
        self.assertNotIn("it-IT", sm.APPSTORE_LOCALES)  # App Store uses bare "it", "ja", "hi"
        self.assertNotIn("zh-Hans", sm.PLAY_LOCALES)

    def test_same_languages_as_the_backend(self):
        spec = importlib.util.spec_from_file_location("i18n_for_test", sm.ROOT / "backend" / "i18n.py")
        i18n = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(i18n)
        self.assertEqual(tuple(sm.LOCALES), tuple(i18n.CODES))


class Listing(unittest.TestCase):
    def setUp(self):
        self.all = sm.listings()

    def test_every_language_has_every_field(self):
        self.assertEqual(tuple(self.all), LANGS)
        for lang, d in self.all.items():
            for f in FIELDS:
                self.assertTrue(d[f].strip(), f"{lang} {f} is empty")

    def test_every_language_is_within_the_store_limits(self):
        for lang, d in self.all.items():
            self.assertEqual(sm.limit_failures(d), [], lang)

    def test_wording_rules_hold_in_every_language(self):
        for lang, d in self.all.items():
            self.assertEqual(sm.wording_problems(lang, d), [], lang)

    def test_translations_are_translated(self):
        en = self.all["en"]
        for lang, d in self.all.items():
            if lang == "en":
                continue
            for f in ("short", "subtitle", "promo", "keywords", "full", "notes"):
                self.assertNotEqual(d[f], en[f], f"{lang} {f} is still English")

    def test_arabic_keywords_are_arabic(self):
        words = self.all["ar"]["keywords"].split(",")
        arabic = [w for w in words if re.search(r"[؀-ۿ]", w)]
        self.assertGreaterEqual(len(arabic), len(words) - 2, words)

    def test_arabic_lines_start_with_arabic_so_they_render_right_to_left(self):
        d = self.all["ar"]
        for f in ("short", "subtitle", "promo", "full", "notes"):
            for line in filter(None, d[f].split("\n")):
                first = re.search(r"[^\W\d_]", line).group(0)  # first letter, after bullets and digits
                self.assertRegex(first, r"[؀-ۿ]", f"ar {f}: {line[:40]}")

    def test_english_keeps_its_wording(self):
        en = self.all["en"]
        self.assertEqual(en["short"], "Research papers as 30-second animated reels. Swipe, listen, learn.")
        self.assertIn("paperreels.zadcode.com/dentistry", en["full"])
        self.assertIn("Ten languages", en["full"])

    def test_keywords_count_bytes_and_the_rest_counts_characters(self):
        d = dict(self.all["en"])
        d["keywords"] = ",".join(["论文"] * 17)  # 50 characters, 118 bytes
        self.assertEqual([f[0] for f in sm.limit_failures(d)], ["App Store keywords"])
        d["keywords"] = "a" * 100
        self.assertEqual(sm.limit_failures(d), [])
        d["keywords"] = "a" * 101
        self.assertEqual([f[0] for f in sm.limit_failures(d)], ["App Store keywords"])
        d["subtitle"] = "研究" * 15  # 30 characters, 90 bytes: fits
        d["keywords"] = "a"
        self.assertEqual(sm.limit_failures(d), [])
        d["notes"] = "x" * 501  # Play "What's new" is 500
        self.assertEqual([f[0] for f in sm.limit_failures(d)], ["Play release notes"])

    def test_banned_wording_in_every_language(self):
        hits = [("en", "Like TikTok"), ("en", "the new tik tok"), ("en", "in one minute"), ("en", "one-minute reels"),
                ("en", "in 60 seconds"), ("es", "en un minuto"), ("fr", "en une minute"), ("pt", "em um minuto"),
                ("it", "in un minuto"), ("de", "in einer Minute"), ("de", "60-Sekunden-Reels"), ("hi", "एक मिनट में"),
                ("ja", "1分で"), ("ja", "一分で"), ("zh", "一分钟看懂"), ("ar", "في دقيقة واحدة"), ("fr", "façon TikTok")]
        for lang, text in hits:
            self.assertTrue(sm.banned_hits(lang, text), (lang, text))
        fine = [("en", "30-second reels"), ("ar", "معلومات دقيقة"), ("ja", "全分野"), ("ja", "30秒"),
                ("de", "30-Sekunden-Reels"), ("zh", "30 秒"), ("es", "30 segundos"), ("en", "minutes of reading")]
        for lang, text in fine:
            self.assertFalse(sm.banned_hits(lang, text), (lang, text))
        d = dict(self.all["fr"], promo="Comme TikTok, mais pour la science.")
        self.assertTrue(sm.wording_problems("fr", d))

    def test_a_missing_translation_or_row_is_an_error(self):
        no_ja = re.sub(r"^### ja · .*?(?=^### )", "", DOC, flags=re.M | re.S)
        with self.assertRaisesRegex(ValueError, "ja"):
            sm.listings(no_ja)
        de = re.search(r"^### de · .*?(?=^### )", DOC, re.M | re.S).group(0)
        no_row = DOC.replace(de, re.sub(r"^\| App Store — subtitle .*\n", "", de, flags=re.M))
        with self.assertRaisesRegex(ValueError, "de: no table row 'App Store — subtitle'"):
            sm.listings(no_row)
        no_notes = DOC.replace(de, de.replace("#### Release notes", "#### Notes"))
        with self.assertRaisesRegex(ValueError, "release notes"):
            sm.listings(no_notes)

    def test_wording_checks_catch_a_lost_topic_link(self):
        d = dict(self.all["es"], full=self.all["es"]["full"].replace("paperreels.zadcode.com/dentistry", "la app"))
        self.assertIn("full description does not mention 'paperreels.zadcode.com/dentistry'",
                      sm.wording_problems("es", d))


class Files(unittest.TestCase):
    def test_committed_files_are_up_to_date_and_none_left_over(self):
        self.assertEqual(sm.stale_problems(sm.listings()), [])

    def test_fastlane_layout_for_every_locale(self):
        files = sm.text_files(sm.listings())
        self.assertEqual(len(files), len(LANGS) * 12)
        rel = {p.relative_to(sm.ROOT).as_posix() for p in files}
        for play, ios in sm.LOCALES.values():
            for name in ("title.txt", "short_description.txt", "full_description.txt", "changelogs/default.txt"):
                self.assertIn(f"store/play/metadata/android/{play}/{name}", rel)
            for name in ("name.txt", "subtitle.txt", "description.txt", "keywords.txt", "promotional_text.txt",
                         "release_notes.txt", "support_url.txt", "privacy_url.txt"):
                self.assertIn(f"store/appstore/metadata/{ios}/{name}", rel)

    def test_write_then_find_stale_missing_and_left_over_files(self):
        all_listings = sm.listings()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sm.write_text_files(all_listings, root)
            self.assertEqual(sm.stale_problems(all_listings, root), [])
            play, ios = root / "store/play/metadata/android", root / "store/appstore/metadata"
            (play / "en-US/images/phoneScreenshots").mkdir(parents=True)
            (play / "en-US/images/phoneScreenshots/01.png").write_bytes(b"png")  # images are ignored
            self.assertEqual(sm.stale_problems(all_listings, root), [])
            (play / "es-ES/title.txt").write_text("Otra\n", encoding="utf-8")
            (play / "ar/short_description.txt").unlink()
            (ios / "it/old.txt").write_text("x\n", encoding="utf-8")
            (ios / "it-IT").mkdir()
            probs = sm.stale_problems(all_listings, root)
            self.assertEqual(len(probs), 4, probs)
            self.assertTrue(any(p.startswith("stale ") and p.endswith("es-ES/title.txt (run: python3 tool/store_metadata.py build)") for p in probs))
            self.assertIn("missing store/play/metadata/android/ar/short_description.txt", probs)
            self.assertIn("left over store/appstore/metadata/it/old.txt", probs)
            self.assertIn("left over locale folder store/appstore/metadata/it-IT", probs)

    def test_files_end_with_one_newline_and_are_utf8(self):
        for path in sm.text_files(sm.listings()):
            raw = path.read_bytes()
            self.assertTrue(raw.endswith(b"\n") and not raw.endswith(b"\n\n"), path)
            raw.decode("utf-8")


class Captions(unittest.TestCase):
    def setUp(self):
        self.caps = json.loads(sm.CAPTIONS.read_text(encoding="utf-8"))

    def test_committed_captions_pass(self):
        self.assertEqual(sm.caption_problems(self.caps), [])

    def test_english_captions_match_the_screenshot_script(self):
        script = (sm.ROOT / "showcase/screenshots/store-wave8.mjs").read_text(encoding="utf-8")
        live = dict(re.findall(r"name: '([^']+)', caption: '([^']+)'", script))
        self.assertEqual(live, self.caps["captions"]["en"])
        self.assertEqual(tuple(live), sm.SHOTS)

    def test_long_missing_or_wrong_captions_are_caught(self):
        bad = copy.deepcopy(self.caps)
        bad["captions"]["fr"]["chart"] = "Les chiffres de cet article, mis en graphiques."  # 7 words
        bad["captions"]["ja"]["saved"] = "論文を保存して、あとでゆっくり読む。"  # 18 characters
        bad["captions"]["de"]["dentistry"] = "Zahnmedizin als kurze Reels."
        bad["captions"]["es"]["story"] = "Como TikTok."
        del bad["captions"]["ar"]["for-you"]
        probs = sm.caption_problems(bad)
        self.assertEqual(len(probs), 5, probs)
        del bad["captions"]["hi"]
        self.assertTrue(any(p.startswith("languages ") for p in sm.caption_problems(bad)))


class LegalPages(unittest.TestCase):
    """English is binding; each page opens with a short note in the nine other languages."""
    PAGES = ("privacy", "terms", "support", "delete-account")
    WANT = {"es", "fr", "pt-BR", "it", "de", "hi", "ja", "zh-Hans", "ar"}

    def test_binding_note_in_nine_languages(self):
        for page in self.PAGES:
            html = (sm.ROOT / "app/web" / page / "index.html").read_text(encoding="utf-8")
            self.assertIn('<html lang="en">', html)
            note = re.search(r'<main>\n(<aside class="binding".*?</aside>)\n<h1>', html, re.S)
            self.assertIsNotNone(note, f"{page}: the note must open <main>, before the <h1>")
            paras = re.findall(r'<p lang="([A-Za-z-]+)"( dir="rtl")?>(.*?)</p>', note.group(1))
            self.assertEqual({p[0] for p in paras}, self.WANT, page)
            self.assertEqual(len(paras), 9, page)
            for lang, rtl, text in paras:
                self.assertEqual(bool(rtl), lang == "ar", (page, lang))
                self.assertIn('href="mailto:support@zadcode.com"', text, (page, lang))
            self.assertNotRegex(html, r"(?i)tik\s*tok")

    def test_the_note_is_the_same_on_every_page(self):
        notes = {re.search(r'<aside class="binding".*?</aside>', (sm.ROOT / "app/web" / p / "index.html")
                           .read_text(encoding="utf-8"), re.S).group(0) for p in self.PAGES}
        self.assertEqual(len(notes), 1)


if __name__ == "__main__":
    unittest.main()
