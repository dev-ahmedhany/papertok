"""Wave 7, dentistry rewrite batch B."""
from rewrite import *

put("2609.21628", [
    H("Detecting teeth on panoramic X-rays is solved. Outlining them is not."),
    P("science", "The corpus", "1,422 panoramic radiographs with 42,142 expert-delineated tooth polygons."),
    SC("640 px", "Mask mAP50-95: 0.656", "1280 px", "Mask mAP50-95: 0.717",
       "Resolution dominates: mask mAP50-95 rose from 0.656 at 640 px to 0.717 at 1280 px.", title="Resolution"),
    TF("A transformer with 2.1x the parameters beat the one-stage detector in-domain.", False,
       "It was statistically equivalent, and 5.5x slower on CPU.",
       "A transformer with 2.1x the parameters was statistically equivalent to a one-stage detector in-domain."),
    GN("How much of mask mAP50-95 did zero-shot transfer to a new cohort cost?", 62, 0, 100,
       "It cost only 18% of mAP50.", "Zero-shot transfer cost 62% of mask mAP50-95 but only 18% of mAP50.", unit="%"),
    TK("Boundary precision is the binding constraint.", "Boundary precision is the binding constraint, with residual error in the apical third of the tooth.",
       detail="Resolution and acquisition diversity matter more than architecture."),
    O("Read the paper"),
])

put("openalex-W7220835484", [
    H("1 in 5 children had chalky molars. Early illness explains little of it."),
    P("groups", "The sample", "5,418 Bavarian children aged 8 to 10 were examined; 1,315 parent questionnaires came back complete."),
    GN("What share of the 1,315 children had molar-incisor hypomineralization (MIH)?", 20, 0, 100,
       "That is 263 children, with 3.3 affected teeth on average.", "20.0% of the children, 263 of them, were diagnosed with MIH.", unit="%"),
    SS("Otitis media", "Linked to MIH: adjusted odds ratio 1.91", "Antibiotics", "Year one of life: adjusted odds ratio 1.86",
       "Otitis media (aOR 1.91) and antibiotic use in the first year (aOR 1.86) were associated with MIH."),
    HT("Antibiotics in infancy cause chalky molars.", "mixed",
       "Antibiotic use was associated with MIH, but an observational study cannot show cause.",
       "Antibiotic use was associated with MIH, but this observational study cannot show cause."),
    TK("The cause of MIH remains unclear.", "The links involved few cases and cannot explain the 20.0% prevalence, so the cause of MIH remains unclear.",
       detail="The authors call for further research."),
    O("Read the paper"),
])

put("openalex-W7224846304", [
    H("Bone chemistry may show tobacco use, but the burial site muddies the signal."),
    P("science", "Archaeometabolomics", "Mass spectrometry of human bone from Dutch communities, before and after tobacco arrived."),
    DK("Pipe notches in teeth reveal tobacco use, but when teeth are missing there is no sign.",
       "Pipe notches and staining on teeth reveal tobacco use, but not when teeth are missing.",
       more="Bone chemistry could fill that gap."),
    GN("What balanced error rate did the single-block C18 model reach?", 0.375, 0, 1,
       "It was biased towards correctly classifying the tobacco-consumer group.",
       "The single-block C18 model had a balanced estimation error of 0.375.", ms=6500),
    TF("The authors say the method is ready to replace the examination of teeth.", False,
       "They say it could complement morphological methods once validated.",
       "The authors say the method could be validated and complement morphological methods, not replace them."),
    TK("Bone chemistry hints at tobacco use, with caveats.", "Mass spectrometry of bone showed some separation between tobacco and non-tobacco groups, with caveats.",
       detail="Tightly dated samples are needed."),
    O("Read the paper"),
])

put("openalex-W7223320110", [
    H("About 1 in 10 Norwegian dental patients reported moderate dental anxiety."),
    P("groups", "The survey", "5,880 dental patients from all regions of Norway completed the Modified Dental Anxiety Scale."),
    Q("How many patients in ten reported moderate dental anxiety?", ["About one", "About four", "About seven"], 0,
      "About one in ten; one in twenty had high anxiety.", "About one in ten patients reported moderate dental anxiety, and one in twenty high anxiety."),
    SS("Moderate", "About one in ten (MDAS 15 or more)", "High", "About one in twenty (MDAS 19 or more)",
       "About one in ten patients had moderate anxiety (MDAS 15 or more) and one in twenty high (MDAS 19 or more)."),
    DL([("researcher", "About one in ten patients reported moderate anxiety."),
        ("skeptic", "Is it just fear of the drill?"),
        ("researcher", "No: eight in ten highly anxious patients also feared injections.")],
       "One in ten had moderate anxiety; among highly anxious patients, eight in ten also feared injections."),
    TK("Dental anxiety deserves systematic assessment.", "The authors underscore the need for systematic assessment and early management of dental anxiety.",
       detail="Women and patients aged 20 to 40 scored highest."),
    O("Read the paper"),
])
