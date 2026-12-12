"""Wave 7, dentistry rewrite batch D."""
from rewrite import *

put("openalex-W7220663654", [
    H("Sugar and acid in children's medicines: a lab check of 20 Belgian products."),
    P("science", "Lab test", "20 paediatric medicines from Belgian pharmacies: 10 syrups, 7 granules and 3 effervescent tablets."),
    GN("How many of the 20 medicines contained fermentable sugars?", 7, 0, 20,
       "6 syrups and 1 granule.", "Fermentable sugars were detected in 7 of the 20 products: 6 syrups and 1 granule.", unit=" of 20"),
    SS("Sugars", "Found in 7 of 20 products", "Acidic", "13 of 20 had a pH below 5.5",
       "7 of 20 products had fermentable sugars and 13 of 20 had a pH below 5.5."),
    TF("Sugar-free medicines were never acidic.", False,
       "Some sugar-free products remained acidic and/or highly titratable.",
       "Some sugar-free products remained acidic and/or highly titratable."),
    TK("Sugar-free does not always mean low-acid.", "Plotting pH against sugar exposure found products with both, and sugar-free ones that stayed acidic.",
       detail="A lab test of 20 products, not of teeth."),
    O("Read the paper"),
])

put("openalex-W7220959411", [
    H("Children who play piano reported less dental anxiety in one Turkish study."),
    P("groups", "The groups", "80 children aged 7 to 11 having sealants: 40 took regular piano lessons, 40 did not."),
    SC("Before", "Dental anxiety: no difference between groups", "After", "Dental anxiety: lower in the piano group",
       "Before treatment the groups did not differ in dental anxiety; afterwards it was lower in the piano group.", title="Anxiety scores"),
    TF("The piano group already had lower dental anxiety before treatment.", False,
       "Pre-treatment anxiety did not differ; stress scores were lower in the piano group already.",
       "Pre-treatment dental anxiety scores did not differ; perceived stress was already lower in the piano group."),
    HT("Piano lessons make children less afraid of the dentist.", "mixed",
       "Piano training was associated with lower anxiety, but a cross-sectional study cannot show cause.",
       "Regular piano training was associated with lower anxiety, but a cross-sectional study cannot show cause."),
    TK("Piano training went with calmer dental visits.", "Regular piano training was associated with lower dental anxiety, perceived stress and some physiological responses.",
       detail="An association; some p values were unadjusted."),
    O("Read the paper"),
])

put("openalex-W7222877258", [
    H("An AI read the first x-ray after implant placement and flagged later bone disease."),
    P("science", "The data", "195 implants in 108 patients, from the University of Michigan and King's College London."),
    GN("What was the best AUC, reached by InceptionV3?", 0.83, 0.5, 1,
       "The best models ranged from 0.74 to 0.83.", "InceptionV3 reached the highest AUC, 0.83; the best models ranged from 0.74 to 0.83.", ms=6500),
    SC("Frozen", "Feature extraction: AUC 0.74 to 0.83", "Fine-tuned", "Fine-tuning: AUC generally 0.42 to 0.69",
       "Non-hybrid feature extraction gave AUCs of 0.74 to 0.83; fine-tuning generally gave 0.42 to 0.69.", title="Two strategies"),
    HT("AI can predict implant disease from the first x-ray.", "mixed",
       "Performance was moderate, on retrospective data; larger prospective studies are needed.",
       "Performance was moderate on retrospective data; the authors want larger prospective studies first."),
    TK("Promising but moderate: prospective studies come first.", "Transfer learning may assist early risk stratification, but larger prospective studies are needed.",
       detail="Models may serve as adjunctive tools."),
    O("Read the paper"),
])

put("openalex-W7223013247", [
    H("Diabetes plus gum disease: a 51% higher death rate than having neither."),
    P("groups", "The cohort", "10,632 US adults from a national survey, 2009-2014; 978 had both diabetes and periodontitis."),
    GN("What was the all-cause mortality hazard ratio, both conditions versus neither?", 1.51, 0.5, 2.5,
       "Against gum disease alone it was 1.31.", "Both conditions carried a hazard ratio of 1.51 for all-cause mortality versus neither.", ms=6500),
    SS("Perio alone", "Higher: all-cause HR 1.31, CV sHR 1.55", "Diabetes", "No significant difference in either outcome",
       "Versus periodontitis alone, mortality was higher; versus diabetes alone, there was no significant difference."),
    HT("Inflammation scores sharpen mortality prediction.", "unsupported",
       "Adding eight composite inflammatory indices did not significantly improve prediction.",
       "Adding eight composite inflammatory indices did not significantly improve prediction beyond clinical predictors."),
    DK("Observed 5-year mortality across predicted-risk groups was 3.7%, 7.4% and 21.2%.",
       "Observed 5-year mortality across predicted-risk tertiles was 3.7%, 7.4% and 21.2%.",
       more="This was an observational study."),
    O("Read the paper"),
])
