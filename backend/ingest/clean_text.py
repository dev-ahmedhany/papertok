"""Turn the LaTeX that arXiv titles and abstracts contain into plain text (Unicode where it is simple).

    clean("Decay at $\\sqrt{s}=13$ TeV, $\\alpha^2$ \\textbf{bold} 5\\%")  ->  "Decay at √s=13 TeV, α² bold 5%"

Used by the ingest upsert, and by the one-off fix of the live DB. Pure and idempotent: clean(clean(x)) == clean(x).
Only things we know are LaTeX are changed; a lone "$5" or a path like C:\\Users is left alone.
"""
import re

GREEK = {  # \name -> letter
    "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "epsilon": "ε", "varepsilon": "ε", "zeta": "ζ", "eta": "η",
    "theta": "θ", "vartheta": "ϑ", "iota": "ι", "kappa": "κ", "lambda": "λ", "mu": "μ", "nu": "ν", "xi": "ξ", "pi": "π",
    "rho": "ρ", "sigma": "σ", "tau": "τ", "upsilon": "υ", "phi": "φ", "varphi": "φ", "chi": "χ", "psi": "ψ", "omega": "ω",
    "Gamma": "Γ", "Delta": "Δ", "Theta": "Θ", "Lambda": "Λ", "Xi": "Ξ", "Pi": "Π", "Sigma": "Σ", "Upsilon": "Υ",
    "Phi": "Φ", "Psi": "Ψ", "Omega": "Ω",
}
SYMBOLS = {
    "times": "×", "pm": "±", "mp": "∓", "cdot": "·", "cdots": "⋯", "ldots": "…", "dots": "…", "leq": "≤", "le": "≤",
    "geq": "≥", "ge": "≥", "neq": "≠", "ne": "≠", "approx": "≈", "simeq": "≃", "sim": "∼", "lesssim": "≲", "gtrsim": "≳",
    "ll": "≪", "gg": "≫", "infty": "∞", "to": "→", "rightarrow": "→", "leftarrow": "←", "Rightarrow": "⇒",
    "leftrightarrow": "↔", "mapsto": "↦", "in": "∈", "subset": "⊂", "subseteq": "⊆", "cup": "∪", "cap": "∩",
    "partial": "∂", "nabla": "∇", "sum": "Σ", "prod": "Π", "int": "∫", "ell": "ℓ", "star": "⋆", "ast": "∗",
    "circ": "∘", "degree": "°", "propto": "∝", "equiv": "≡", "forall": "∀", "exists": "∃", "hbar": "ħ", "langle": "⟨",
    "rangle": "⟩", "oplus": "⊕", "otimes": "⊗", "dagger": "†", "prime": "′", "perp": "⊥", "parallel": "∥",
    "log": "log", "ln": "ln", "exp": "exp", "sin": "sin", "cos": "cos", "tan": "tan", "min": "min", "max": "max",
    "lim": "lim", "det": "det", "dim": "dim", "Pr": "Pr", "bmod": "mod", "quad": " ", "qquad": " ", "ldotp": ".",
    "lbrace": "{", "rbrace": "}", "backslash": "\\", "mid": "|", "vert": "|", "Vert": "‖",
}
WRAPPERS = ("mathcal", "mathbb", "mathbf", "mathrm", "mathit", "mathsf", "mathtt", "boldsymbol", "bm", "rm", "text",
            "textrm", "operatorname", "mathscr", "mathfrak", "it", "bf", "cal", "scriptstyle", "displaystyle")
TEXT_CMDS = ("textbf", "textit", "emph", "texttt", "textrm", "textsc", "textsf", "textnormal", "underline", "mbox",
             "textsuperscript", "textsubscript", "href", "url", "cite", "citep", "citet", "ref", "label", "footnote")
SUP = dict(zip("0123456789+-=()ni", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ⁿⁱ"))
SUB = dict(zip("0123456789+-=()aehijklmnoprstuvx", "₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ"))

_MATH = re.compile(r"\$\$(.+?)\$\$|\$([^$\n]{1,300}?)\$", re.S)


def _math_or_money(m):
    body = m.group(1) or m.group(2)
    if not re.search(r"[\\<>=+^_{}]", body) and (body != body.strip() or re.match(r"\d[\d,.]*\s", body)):
        return m.group(0)                                   # "$5 and $10": money, not math
    return _math(body)


def _balanced(s, i):
    """s[i] == '{': return (inside, index after the matching '}') or None."""
    depth = 0
    for j in range(i, len(s)):
        if s[j] == "{": depth += 1
        elif s[j] == "}":
            depth -= 1
            if depth == 0: return s[i + 1:j], j + 1
    return None


def _script(body, table, mark):
    body = body.strip()
    if body and all(c in table for c in body): return "".join(table[c] for c in body)
    body = body.replace("-", "−")
    return mark + (body if len(body) == 1 else f"({body})")


def _math(m):
    s = m.strip()
    # \sqrt{..} \sqrt[..]{..} \sqrt x
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            j = i + 1
            if s[j].isalpha():
                while j < len(s) and s[j].isalpha(): j += 1
                name = s[i + 1:j]
                if name == "sqrt":
                    k = j
                    root = ""
                    if k < len(s) and s[k] == "[" and "]" in s[k:]:
                        e = s.index("]", k); root = {"3": "∛", "4": "∜"}.get(s[k + 1:e], s[k + 1:e] + "√"); k = j = e + 1
                    while k < len(s) and s[k] == " ": k += 1
                    if k < len(s) and s[k] == "{" and (b := _balanced(s, k)):
                        inner = _math(b[0]); out.append((root or "√") + (inner if len(inner) == 1 else f"({inner})")); i = b[1]; continue
                    if k < len(s): out.append((root or "√") + _math(s[k])); i = k + 1; continue
                if name == "frac":
                    k = j
                    a = _balanced(s, k) if k < len(s) and s[k] == "{" else None
                    b = _balanced(s, a[1]) if a and a[1] < len(s) and s[a[1]] == "{" else None
                    if a and b: out.append(f"{_math(a[0])}/{_math(b[0])}"); i = b[1]; continue
                if name in WRAPPERS:
                    k = j
                    while k < len(s) and s[k] == " ": k += 1
                    if k < len(s) and s[k] == "{" and (b := _balanced(s, k)): out.append(_math(b[0])); i = b[1]; continue
                    i = j; continue
                if name in GREEK: out.append(GREEK[name])
                elif name in SYMBOLS: out.append(SYMBOLS[name])
                # unknown commands (\left, \right, \,, \mathrm without arg ...) are dropped
                i = j
                continue
            # \% \& \_ \, \; \! \{ \}
            out.append({",": " ", ";": " ", ":": " ", "!": "", " ": " "}.get(s[j], s[j])); i = j + 1; continue
        if c in "^_":
            k = i + 1
            if k < len(s) and s[k] == "{" and (b := _balanced(s, k)): body, nxt = _math(b[0]), b[1]
            elif k < len(s) and s[k] == "\\":
                j = k + 1
                while j < len(s) and s[j].isalpha(): j += 1
                if j < len(s) and s[j] == "{" and (b := _balanced(s, j)): j = b[1]   # \mathcal{N}
                body, nxt = _math(s[k:j]), j
            elif k < len(s): body, nxt = s[k], k + 1
            else: body, nxt = "", k
            out.append(_script(body, SUP if c == "^" else SUB, c)); i = nxt; continue
        if c in "{}": i += 1; continue
        out.append(c); i += 1
    return re.sub(r"\s+", " ", "".join(out)).strip() if "\n" in s else "".join(out)


def clean(text):
    if not text: return text
    s = text
    s = _MATH.sub(_math_or_money, s)
    for cmd in TEXT_CMDS:                                   # \textbf{x} -> x   (also nested)
        for _ in range(3):
            s = re.sub(r"\\" + cmd + r"\*?\{([^{}]*)\}", r"\1", s)
    s = re.sub(r"\\(?:rm|bf|it|em)\{([^{}]*)\}", r"\1", s)  # {\rm (stat)} style left over from math
    s = re.sub(r"\\\((.+?)\\\)", lambda m: _math(m.group(1)), s)             # \( x \)
    s = re.sub(r"\\(?:item|par|noindent|tt|bigskip|medskip)\b\s*", "", s)
    s = re.sub(r"\\[vh]space\*?\{[^{}]*\}", "", s)
    s = re.sub(r"\\([A-Za-z]+)\b", lambda m: GREEK.get(m.group(1)) or SYMBOLS.get(m.group(1)) or m.group(0), s)
    s = re.sub(r"\^\{(\d+)\}", lambda m: _script(m.group(1), SUP, "^"), s)
    s = re.sub(r"\\(begin|end)\{(itemize|enumerate)\}", "", s)
    s = s.replace("\\%", "%").replace("\\&", "&").replace("\\_", "_").replace("\\#", "#").replace("\\$", "$")
    s = re.sub(r"``|''", '"', s)
    s = re.sub(r"(?<=\S)~(?=\S)", " ", s)                   # TeX non-breaking space; "~3x" (approx) is kept
    s = re.sub(r"(?<=\w)--(?=\w)", "–", s)
    s = re.sub(r"[ \t]{2,}", " ", s)
    return s.strip()
