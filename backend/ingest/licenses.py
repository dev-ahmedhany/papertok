"""Licence codes from the paper sources, as readable names for the app. Unknown codes pass through."""

NAMES = {
    "cc-by": "CC BY 4.0", "cc_by": "CC BY 4.0",
    "cc-by-sa": "CC BY-SA 4.0", "cc_by_sa": "CC BY-SA 4.0",
    "cc-by-nd": "CC BY-ND 4.0", "cc_by_nd": "CC BY-ND 4.0",
    "cc-by-nc": "CC BY-NC 4.0", "cc_by_nc": "CC BY-NC 4.0",
    "cc-by-nc-sa": "CC BY-NC-SA 4.0", "cc_by_nc_sa": "CC BY-NC-SA 4.0",
    "cc-by-nc-nd": "CC BY-NC-ND 4.0", "cc_by_nc_nd": "CC BY-NC-ND 4.0",
    "cc0": "CC0 1.0", "cc0_ng": "CC0 1.0",
    "cc_no": "No CC license",
}


def license_name(code: str | None) -> str | None:
    code = (code or "").strip()
    return NAMES.get(code, code or None)
