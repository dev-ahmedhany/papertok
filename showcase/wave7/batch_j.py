"""Wave 7, new medRxiv dentistry reels, part 5."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.10.25.26366089", [
    H("Students scored 49% after reading an orthodontic leaflet, against 80% for a simpler one."),
    P("science", "The test", "Students read two leaflets with eye-tracking, then answered clarity and knowledge questions."),
    SC("Standard", "Rated 'very clear' by 36.8%", "Simpler", "Rated 'very clear' by 66%",
       "36.8% rated the orthodontic leaflet very clear, against 66% for the simpler Designed to Smile leaflet.", title="Clarity"),
    GN("What share of questions did readers answer correctly for the orthodontic leaflet?", 48.9, 0, 100,
       "For the simpler leaflet it was 80%.", "Readers answered 48.9% correctly for the orthodontic leaflet and 80% for the simpler one.", unit="%"),
    Q("What did eye-tracking show readers looked at longer in the orthodontic leaflet?", ["Images", "Headings"], 0,
      "Images: a median 22.2% of time against 8.2% in the simpler leaflet.",
      "Participants looked at images for a median 22.2% of the time, against 8.2% for the simpler leaflet."),
    TK("Clearer design went with better recall.", "Suggested fixes were more images and shorter blocks of text.",
       detail="Readers were non-medical students, not patients."),
    O(PRE),
], accent="sky", emoji="📄")

put("medrxiv-2026.09.28.26363990", [
    H("Mouth-cancer tissue was stiffer than normal mouth lining in every human study reviewed."),
    P("science", "The review", "Eight human studies with 436 patients were included; elastography was the most common method."),
    TF("Stiffness was higher in tumour tissue than in normal mucosa in all studies.", True,
       "That held for all eight studies.", "Matrix stiffness was consistently higher in tumour tissue than in normal mucosa in all studies."),
    GN("How many studies showed a significant link between stiffness and tumour thickness?", 3, 0, 8,
       "Three of eight studies.", "Three studies demonstrated a significant positive correlation between stiffness and tumour thickness.", unit=" of 8"),
    HT("Stiffness is a proven way to predict survival.", "unsupported",
       "Only one study reported that high stiffness predicted worse survival (HR 4.022).",
       "Only one study found that high stiffness predicted worse overall survival (HR 4.022)."),
    TK("Stiffness looks higher in oral cancer, but heterogeneity is high.", "A meta-analysis of five studies (307 patients) found significantly higher stiffness, with I-squared of 98.6%.",
       detail="Substantial heterogeneity."),
    O(PRE),
], accent="violet", emoji="🔬")

put("medrxiv-2026.09.25.26364045", [
    H("Dental fear was weakly linked to heart-risk scores through a chain of habits."),
    P("groups", "The data", "1,859 people in the Northern Finland Birth Cohort 1966, at the 46-year follow-up, analysed by structural modelling."),
    Q("What was the chain of links the study found for dental anxiety?", ["Late visits, gums, heart", "Sugar, caries, tooth loss", "No chain"], 0,
      "Anxiety, delayed attendance, gum disease burden, then cardiovascular risk.",
      "Dental anxiety went with delayed attendance and poorer home care, then gum disease, then cardiovascular risk."),
    GN("What was the standardized overall link between dental anxiety and cardiovascular risk?", 0.066, 0, 1,
       "A small association: beta 0.066.", "The overall association between dental anxiety and cardiovascular risk was small, beta 0.066.", ms=6500),
    HT("Dental fear causes heart disease.", "unsupported",
       "The data were cross-sectional and the association small; the authors call the support preliminary.",
       "The data were cross-sectional and the association small; the authors call the support preliminary."),
    TK("A small, preliminary link, not a cause.", "The population evaluation gives preliminary support to the conceptual model.",
       detail="Cross-sectional data."),
    O(PRE),
], accent="rose", emoji="💓")

put("medrxiv-2026.11.04.26367310", [
    H("An antibiotic paste matched a standard baby-molar root treatment for 24 months."),
    P("groups", "The trial", "199 baby molars in children aged 3 to 9 were randomized to CTZ paste or conventional zinc oxide-eugenol pulpectomy."),
    SC("ZOE", "Success at 24 months: 58.7%", "CTZ", "Success at 24 months: 64.3%",
       "Success was 64.3% with CTZ paste and 58.7% with zinc oxide-eugenol pulpectomy.", title="24-month success"),
    GN("How long did the clinical treatment take on average with CTZ, in minutes?", 36.3, 0, 90,
       "Zinc oxide-eugenol took 63.0 minutes.", "Mean clinical time was 36.3 minutes with CTZ and 63.0 minutes with zinc oxide-eugenol.", unit=" min"),
    TF("Children's behaviour and postoperative pain differed between the groups.", False,
       "They were similar between groups.", "Children's behaviour, immediate discomfort and postoperative pain were similar between groups."),
    TK("CTZ was non-inferior at two years in this trial.", "LSTR with CTZ paste was non-inferior to conventional pulpectomy after 24 months.",
       detail="A trial in children; not treatment advice."),
    O(PRE),
], accent="teal", emoji="🦷")
