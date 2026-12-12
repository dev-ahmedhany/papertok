"""Wave 7, new medRxiv dentistry reels, part 2."""
from rewrite import *
PRE = "Preprint: read the paper"

put("medrxiv-2026.09.11.26362881", [
    H("A phone app will be tested to stop tooth decay in babies, in a 540-pair trial."),
    P("groups", "The plan", "A randomized trial in Chennai, India will compare the Zero-Cavity app with standard care for 540 mother-infant pairs."),
    GN("How many children worldwide are affected by early childhood caries?", 600, 0, 1000,
       "It is largely preventable.", "Early childhood caries affects over 600 million children globally and is largely preventable.", unit=" million", ms=6000),
    TF("The trial results are already in.", False,
       "It is a trial protocol: the study will enrol 540 dyads, and results are not in yet.",
       "This is a trial protocol describing a planned study, so it reports no results yet."),
    HT("Apps are a proven way to prevent baby tooth decay.", "unsupported",
       "Anticipatory guidance is proven, but reinforcing it through a mobile app has not yet been tested.",
       "Anticipatory guidance is proven, but reinforcing it through a mobile app has not yet been tested."),
    TK("The app is an untested idea until the trial reports.", "The trial will test whether sustained guidance through an app prevents decay in infants aged 6 to 12 months.",
       detail="Dentists will examine the children every quarter."),
    O(PRE),
], accent="lime", emoji="📱")

put("medrxiv-2026.09.02.26362012", [
    H("Zirconia and metal-framework full-arch implant bridges survived equally well in a review."),
    P("science", "The review", "Eight retrospective cohort studies, 396 patients and 551 prostheses, were compared."),
    SC("Ti-PMMA", "20-year cost per patient: £23,295", "Zirconia", "20-year cost per patient: £29,170",
       "Modelled over 20 years, titanium-PMMA cost £23,295 per patient and monolithic zirconia £29,170.", title="Modelled cost"),
    TF("Zirconia bridges survived significantly better.", False,
       "Survival was high in both arms, with no statistical difference for any primary outcome.",
       "Prosthesis and implant survival were high in both arms with no statistical difference for any primary outcome."),
    GN("In what share of 10,000 simulations was zirconia cost-effective?", 0.5, 0, 100,
       "At the £20,000 per QALY threshold.", "The sensitivity analysis found zirconia cost-effective in only 0.50% of 10,000 iterations.", unit="%"),
    TK("No clear clinical gain for the extra cost, on weak evidence.", "Survival did not differ significantly, and all the evidence was graded at very low certainty.",
       detail="A meta-analysis was not possible."),
    O(PRE),
], accent="violet", emoji="🦷")

put("medrxiv-2026.09.01.26361874", [
    H("Published AI-versus-dentist accuracy numbers can hide how uncertain they are."),
    P("science", "The problem", "Studies often report AI and dentist accuracy separately, so the paired uncertainty of the difference is missing."),
    GN("On one 282-unit study, how many different joint tables fit the published accuracies?", 38, 0, 60,
       "Their confidence intervals differ in width by a factor of 2.5.", "Two published accuracies fit 38 distinct joint tables whose intervals differ in width by a factor of 2.5.", ms=6500),
    TF("One extra number is enough to repair the comparison.", True,
       "The number of units both arms classify correctly restores standard paired inference.",
       "One additional integer, the number of units both arms classify correctly, restores standard paired inference."),
    HT("A paired test was reported in most recent AI-dentist studies.", "unsupported",
       "Of a purposive sample of 9 recent comparative studies, only 1 reported a paired test.",
       "Of 9 recent comparative studies in a purposive sample, only 1 reported a paired test on discordant units."),
    TK("Report how many cases both AI and dentist got right.", "That single count lets readers judge whether a claimed AI advantage is real.",
       detail="The authors also offer DentalPair-Cert for cases where it is missing."),
    O(PRE),
], accent="sky", emoji="⚖️")

put("medrxiv-2026.08.13.26360345", [
    H("A filling on one tooth was linked to deeper gum pockets on its neighbours."),
    P("groups", "The data", "The Study of Health in Pomerania followed thousands of adults: SHIP-START (up to 2,715) and SHIP-TREND (2,123)."),
    Q("What did neighbouring-tooth restorations raise on the focal tooth?", ["Probing depth", "Bleeding on probing", "Nothing"], 0,
      "Probing depth and deep-pocket risk; attachment loss and bleeding showed none.",
      "Neighbouring restorations raised probing depth and deep-pocket risk; attachment loss and bleeding did not."),
    SS("Own tooth", "Restoration linked to worse gum status there", "Neighbour", "Smaller effect, fading by two to three teeth",
       "Own-tooth restorations went with worse gum status; the neighbour effect was smaller and faded by two to three teeth."),
    TF("An unrestored opposing tooth showed the same spillover.", False,
       "The opposing-tooth negative control showed none.", "An opposing-tooth negative control showed no spillover."),
    TK("A restoration's gum footprint reaches slightly beyond its own tooth.", "The effect was local, specific to probing depth and modest in size.",
       detail="An observational study: it shows links, not causes."),
    O(PRE),
], accent="teal", emoji="🧲")
