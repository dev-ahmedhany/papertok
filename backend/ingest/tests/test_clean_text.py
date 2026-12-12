import pytest
from backend.ingest.clean_text import clean


@pytest.mark.parametrize("raw,want", [
    ("Search at $\\sqrt{s} = 13$ TeV", "Search at √s = 13 TeV"),
    ("collisions at sqrts = 13 TeV", "collisions at sqrts = 13 TeV"),          # already broken upstream: not guessable
    ("a $\\alpha^2$ b", "a α² b"),
    ("$π^2$-Flow and $A^2$-R1", "π²-Flow and A²-R1"),
    ("5\\% of cases", "5% of cases"),
    ("FOCS,~2019", "FOCS, 2019"),
    ("about ~3x faster", "about ~3x faster"),
    ("\\item First", "First"),
    ("we present \\textbf{DexWAM}, a model", "we present DexWAM, a model"),
    ("a $4/5$-Approximation", "a 4/5-Approximation"),
    ("$2.50\\times$ speedup", "2.50× speedup"),
    ("$T_\\mathcal{N}= 248 \\pm 23 \\rm{(stat)}$ keV", "T_N= 248 ± 23 (stat) keV"),
    ("$S^1_\\beta\\times S^{d-1}$", "S¹_β× S^(d−1)"),
    ("$o(\\log n)$ time", "o(log n) time"),
    ("rate-$1/3$ codes", "rate-1/3 codes"),
    ("$β/H_\\star\\lesssim5$--$8$", "β/H_⋆≲5–8"),
    ("tsk\\_recover on disks", "tsk_recover on disks"),
    ("costs $5 and $10 each", "costs $5 and $10 each"),                          # money is not math
    ("path C:\\Users\\me", "path C:\\Users\\me"),
    ("H$_2$O and CO$_2$", "H₂O and CO₂"),
    ("$\\sqrt[3]{x}$", "∛x"),
    ("$0 < \\mu< L$ ok", "0 < μ< L ok"),
    ("an \\alpha of 5 \\pm 2 and x^{2}", "an α of 5 ± 2 and x²"),
    ("\\par text\\vspace{3pt} end", "text end"),
])
def test_clean(raw, want):
    assert clean(raw) == want


def test_idempotent_and_empty():
    for s in ["$\\alpha$ \\item x ~y", "plain text", "", None, "a $b$ c"]:
        assert clean(clean(s)) == clean(s)
