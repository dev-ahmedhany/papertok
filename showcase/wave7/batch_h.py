"""Wave 7, new medRxiv dentistry reels, part 3."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.08.17.26360439", [
    H("Gum graft surgery held for up to 16 years in a study of 710 sites."),
    P("groups", "The cohort", "74 patients with 710 receding-gum sites were treated with a tunnel technique and a connective tissue graft."),
    GN("What share of treated sites reached complete root coverage?", 83.4, 0, 100,
       "Mean recession fell by 2.72 mm.", "Complete root coverage was achieved at 83.4% of treated sites; mean recession fell by 2.72 mm.", unit="%"),
    TF("Some treated sites relapsed by 1 mm or more after healing.", False,
       "At the final follow-up, no site relapsed by 1 mm or more or fell below its baseline.",
       "At final follow-up no treated site relapsed by 1 mm or more, or deteriorated beyond its baseline recession."),
    HT("This proves the technique works for everyone.", "mixed",
       "It is a retrospective cohort: mean follow-up was 6.0 years, and the maximum was 16 years.",
       "It is a retrospective cohort; mean follow-up was 6.0 years and only the longest reached 16 years."),
    TK("Results looked durable, within a retrospective design.", "Tunnel surgery with a graft was linked to high root-coverage predictability and stable gum margins.",
       detail="Follow-up averaged 6.0 years."),
    O(PRE),
], accent="rose", emoji="🦷")

put("medrxiv-2026.08.10.26360076", [
    H("A custom scan body helped a smartphone video scan of dental implants get more accurate."),
    P("science", "The test", "A model jaw with six implants was scanned four ways, each repeated 10 times."),
    Q("Which method did the custom scan body outperform?", ["Stock scan bodies", "Photogrammetry", "Open-tray impression"], 0,
      "Custom beat stock scan bodies in trueness and precision (p < 0.001).",
      "The custom scan body outperformed stock scan bodies in trueness and precision for RMS and linear measures."),
    TF("The smartphone method beat photogrammetry in precision.", False,
       "Photogrammetry achieved the best precision across RMS, linear and angular measures.",
       "Photogrammetry achieved the best precision across RMS, linear and angular measurements."),
    HT("Phone-video implant scans are ready for patients.", "unsupported",
       "It was an in vitro test on one model; the authors call neural reconstruction early stage.",
       "It was an in vitro test on one model, and the authors call the approach early stage."),
    TK("Promising, but only proven on a model so far.", "The optimised scan body improved the deep-learning scan; early-stage neural reconstruction may become an option.",
       detail="No patients were scanned."),
    O(PRE),
], accent="amber", emoji="📹")

put("medrxiv-2026.08.06.26359897", [
    H("Over half of Ghanaian toddlers had a sugary feeding habit linked to cavities."),
    P("groups", "The survey", "3,007 children aged 6 to 23 months from the 2022 Ghana Demographic and Health Survey, in 600 clusters."),
    GN("What was the weighted national prevalence of cariogenic feeding?", 52.97, 0, 100,
       "It ranged from 27.95% in Savannah Region to 73.55% in Western Region.", "Weighted national prevalence was 52.97%, from 27.95% in Savannah Region to 73.55% in Western Region.", unit="%"),
    SS("Poorest", "32.87% exposed", "Richest", "74.45% exposed",
       "Exposure was 32.87% in the poorest wealth quintile and 74.45% in the richest.", ms=5500),
    Q("Which area type had the higher exposure?", ["Urban", "Rural"], 0,
      "Urban 63.07%, rural 43.90%.", "Exposure was 63.07% in urban areas versus 43.90% in rural areas."),
    TK("Sugary feeding was more common in richer, urban homes.", "Wealth and maternal education were the strongest correlates, and clusters lay along the southern coast.",
       detail="A cross-sectional survey: it shows patterns, not causes."),
    O(PRE),
], accent="lime", emoji="🍼")
