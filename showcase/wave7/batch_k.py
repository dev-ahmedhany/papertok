"""Wave 7, the 20th new medRxiv dentistry reel."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.11.28.26369172", [
    H("Seven in ten dental trainees in Chennai knew a light-based gum therapy."),
    P("groups", "The survey", "150 dental postgraduates and interns in Chennai, India answered an online questionnaire in 2025."),
    GN("What share of the 150 respondents were aware of the therapy?", 71.3, 0, 100,
       "That is 107 respondents, 61.4% of postgraduates and 75.5% of interns.", "107 of 150 respondents (71.3%) were aware of transgingival antimicrobial photodynamic therapy.", unit="%"),
    SS("Typical", "Median knowledge score 13 of 15", "Uneven", "28.0% scored 8 or less",
       "Among those aware, the median score was 13 of 15, but 28.0% scored 8 or less."),
    TF("Postgraduates scored significantly higher than interns.", False,
       "Knowledge showed no difference between the groups (p = 0.261).", "Median knowledge scores did not differ between postgraduates and interns (p = 0.261)."),
    TK("Awareness was common, knowledge was uneven.", "A substantial minority understood little of the mechanism; the authors call for structured training.",
       detail="A self-reported online survey."),
    O(PRE),
], accent="lime", emoji="💡")
