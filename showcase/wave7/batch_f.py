"""Wave 7, 20 new medRxiv dentistry reels, part 1."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.11.04.26367297", [
    H("Structured and narrative dental diagnoses each matched experts only about half the time."),
    P("science", "The records", "4,542 periodontal encounters at two academic dental centres sharing one EHR; a 20% sample reviewed by periodontists."),
    GN("How often did the two diagnosis formats diverge when both were documented?", 14.8, 0, 100,
       "8.4% differed by two or more stages.", "Pooled across sites, the formats diverged in 14.8% of dual-documented encounters.", unit="%"),
    Q("When they disagreed, which format carried the milder stage?", ["Structured fields", "Narrative notes", "Neither"], 0,
      "Structured fields, in 67.9% of disagreements.", "In 67.9% of disagreements the structured field carried the milder stage."),
    TF("One format was consistently more complete than the other.", False,
       "Completeness ranged from 34.7% to 84.5%, depending on site and format.", "Completeness varied from 34.7% to 84.5% by site and format; neither format was consistently more complete."),
    TK("Neither format alone is a dependable source of diagnoses.", "Each format matched expert review only about half the time, so data quality workflows must combine both.",
       detail="The patterns look systematic across sites."),
    O(PRE),
], accent="sky", emoji="🗂️")

put("medrxiv-2026.10.18.26365833", [
    H("Dental disease was documented more often with Staph aureus bacteremia than with E. coli."),
    P("science", "The cohort", "A retrospective cohort: 16,435 adults with S. aureus bacteremia and 24,942 with E. coli bacteremia."),
    GN("What share of S. aureus bacteremia patients had documented dental disease?", 3.21, 0, 10,
       "For E. coli bacteremia it was 0.72%.", "Dental disease was documented in 3.21% of S. aureus patients and 0.72% of E. coli patients.", unit="%"),
    SS("S. aureus", "Dental disease in 3.21% of patients", "E. coli", "Dental disease in 0.72% of patients",
       "Dental disease occurred in 3.21% of S. aureus bacteremia patients and 0.72% of E. coli patients (adjusted OR 3.86)."),
    TF("The study shows dental disease caused the bacteremia.", False,
       "The authors say the data do not show that dental disease caused it.", "These data do not show that dental disease caused the bacteremia."),
    QN("When was dental disease usually first recorded?", "Mostly after the bacteremia was recognised: 333 of 437 patients with a first finding date.",
       "Most dental findings were first recorded after the bacteremia was recognised, during evaluation: 333 of 437 patients."),
    O(PRE),
], accent="rose", emoji="🦠")

put("medrxiv-2026.09.29.26364219", [
    H("45% of 3,659 nicotine pouch users reported an oral or dental side effect."),
    P("groups", "Three sources", "A survey of 3,659 users, a survey of 126 UK dental professionals and in-person checks of 33 users."),
    Q("Which side effect was reported most often?", ["Gum recession", "Burning sensation", "Dry mouth"], 0,
      "Gingival recession 60%, burning 41%, white patches 30%, dry mouth 29%.",
      "Most common: gingival recession (60%), burning sensations (41%), white patches (30%) and dry mouth (29%)."),
    HT("Nicotine pouches are harmless to the mouth.", "unsupported",
       "Side effects were common and biopsies found dysplasia at pouch sites, though cause is not established.",
       "Side effects were common and dysplasia was found at pouch placement sites, though causality is not established."),
    TF("Some lesions improved after users stopped using pouches.", True,
       "In two cases follow-up showed partial or complete resolution.", "In two cases, lesions partly or fully resolved after users stopped using pouches."),
    TK("Oral changes were common and may be partly reversible.", "Side effects were common, and some changes improved after stopping, though causality cannot be established.",
       detail="Cross-sectional surveys and a small clinical group."),
    O(PRE),
], accent="amber", emoji="🫧")

put("medrxiv-2026.09.24.26363871", [
    H("Dental problems made up 0.55% of emergency department visits in Victoria over five years."),
    P("groups", "The data", "44,382 emergency presentations for dental conditions in Victorian hospitals, from 2018-19 to 2022-23."),
    GN("What share of emergency presentations were for dental conditions?", 0.55, 0, 5,
       "That is 44,382 visits over five years.", "0.55% of emergency department presentations by Victorian residents were due to dental conditions.", unit="%"),
    TF("Patients aged 20 to 44 had the highest relative risk of a dental emergency visit.", True,
       "The abstract names 20 to 44 as the highest-risk group compared with other age groups.",
       "Patients aged 20 to 44 years had the highest relative risk compared with other age groups."),
    TF("Living in a more disadvantaged area raised the relative risk.", True,
       "So did Aboriginal background, needing an interpreter and living outside a major city.",
       "Aboriginal background, needing an interpreter, living outside a major city and disadvantage all raised the risk."),
    TK("Inequity shows up in who reaches the emergency department with dental problems.", "Patient characteristics help show which groups face higher risk, to inform prevention policy.",
       detail="A descriptive study of five years of hospital data."),
    O(PRE),
], accent="teal", emoji="🚑")
