"""Wave 7, new medRxiv dentistry reels, part 4."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.11.03.26367143", [
    H("About 55% of 227 dental patients in Dhaka had periodontitis."),
    P("groups", "The study", "A cross-sectional study of 227 patients at three tertiary hospitals in Dhaka, Bangladesh."),
    GN("What share of the patients were classified as having periodontitis?", 55, 0, 100,
       "Diabetes, smoking and smokeless tobacco were all linked to it.", "About 55% of the patients were classified as having periodontitis.", unit="%"),
    Q("Which habit had the highest odds of periodontitis?", ["Smoking", "Smokeless tobacco", "Tooth picking"], 1,
      "Smokeless tobacco: odds 7.27 times higher; smokers 3.69 times.",
      "Smokeless tobacco users had 7.27 times the odds of periodontitis; smokers had 3.69 times."),
    TF("Having diabetes was linked to higher odds of periodontitis.", True,
       "Odds were 2.87 times higher (95% CI 1.516 to 5.441).", "Participants with diabetes had 2.87 times higher odds of periodontitis."),
    TK("Diabetes, tobacco and poor hygiene went with gum disease.", "These were linked to periodontitis in a cross-sectional study of 227 patients.",
       detail="It shows links, not causes."),
    O(PRE),
], accent="rose", emoji="🇧🇩")

put("medrxiv-2026.10.27.26366652", [
    H("A lozenge cut bleeding gums in a tiny six-week trial of 20 older adults."),
    P("groups", "The trial", "A double-blind randomized pilot of the PTx800 lozenge versus an active placebo in older adults in Cleveland."),
    SC("Placebo", "Bleeding on probing reduced by 82%", "PTx800", "Bleeding on probing reduced by 100%",
       "Bleeding on probing fell by 100% with PTx800 and by 82% with an active placebo.", title="Gum bleeding"),
    TF("The trial enrolled hundreds of older adults.", False,
       "The final sample was only 20 older adults.", "The final sample was only 20 older adults, in a pilot trial."),
    HT("This lozenge is proven to treat gum disease.", "unsupported",
       "It is a six-week pilot with 20 people; the authors call it promising.",
       "It is a six-week pilot with 20 people; the authors call the approach promising, not proven."),
    TK("Promising in a pilot; larger trials are needed.", "PTx800 improved clinical and microbiological gum measures against an active placebo in 20 older adults.",
       detail="Pilot size: no firm conclusions."),
    O(PRE),
], accent="teal", emoji="💊")

put("medrxiv-2026.10.25.26366410", [
    H("Nearly a third of fragile gum-disease patients in Lille were at high infection risk."),
    P("groups", "The study", "39 medically compromised patients with periodontitis at Lille University Hospital, a single-centre retrospective study."),
    GN("What share of the 34 risk-rated patients had a moderate-risk profile?", 67.6, 0, 100,
       "32.4% were high risk; none were low or very high.", "Of 34 patients, 67.6% had a moderate-risk profile and 32.4% high risk.", unit="%"),
    TF("Gum inflammation was uncommon in this group.", False,
       "Periodontal inflammation was very common: 92%.", "Periodontal inflammation was very common, at 92%."),
    SS("Stage III", "28.2% of cases", "Stage IV", "46.2% of cases",
       "74.4% of cases were stage III (28.2%) or stage IV (46.2%) periodontitis."),
    TK("Severe gum disease was common in this fragile group.", "Medically compromised patients had a high prevalence of severe, active periodontitis.",
       detail="39 patients, one hospital."),
    O(PRE),
], accent="amber", emoji="🏥")

put("medrxiv-2026.09.04.26351324", [
    H("Data from 1,501 jaw-pain patients was used to build diagnostic profiles."),
    P("groups", "The data", "1,501 patients were recorded in a structured note system; 15 of 126 possible diagnoses had enough cases."),
    GN("How many diagnoses had enough cases (at least 24) for analysis?", 15, 0, 126,
       "Out of 126 possible TMD and orofacial pain diagnoses.", "Of 126 possible diagnoses, 15 had at least 24 exemplars and were analysed.", ms=6000),
    SS("Median AUC", "0.64 to 0.96 across the profiles", "DC-TMD", "Complete concordance for 7 major categories",
       "The 15 profiles had median AUCs of 0.64 to 0.96, with complete concordance with DC-TMD for seven categories."),
    HT("Computer profiles can now diagnose jaw pain.", "mixed",
       "The profiles discriminated well, but the authors describe them as support for diagnostic-assist software.",
       "The profiles discriminated well, but the authors frame them as support for diagnostic-assist software."),
    TK("A data-driven start for objective jaw-pain criteria.", "Structured records gave 15 evidence-based diagnostic profiles.",
       detail="TMDs and orofacial pain affect about one third of people."),
    O(PRE),
], accent="violet", emoji="🦴")
