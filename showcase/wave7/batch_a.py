"""Wave 7, dentistry rewrite batch A (medRxiv x4, arXiv x2). Facts and numbers are the ones in each abstract."""
from rewrite import *

put("medrxiv-2026.03.11.26348163", [
    H("A temporal AI model predicted periodontitis progression from gingival fluid proteins."),
    P("science", "The cohort", "413 participants, 501 periodontal sites, 64 protein biomarkers measured every 2 months for 12 months."),
    GN("How well did the model predict next-visit progression, 2 months ahead (AUC-ROC, 0 to 1)?", 0.867, 0.5, 1,
       "Current-visit classification scored 0.886.",
       "Next-visit progression, 2 months ahead, scored an AUC-ROC of 0.867.", ms=6500),
    SC("Linear model", "Attachment level error: 1.139 mm", "Temporal GRU", "Attachment level error: 0.596 mm",
       "Attachment level error fell 47.7%, from 1.139 mm with linear regression to 0.596 mm with the GRU.", title="Prediction error"),
    HT("AI can already warn of gum disease before damage shows.", "mixed",
       "It forecast progression 2 months ahead in one prospective cohort. It is a preprint.",
       "AI forecast gum disease progression 2 months ahead, in one cohort and a preprint, so only partly proven."),
    TK("Gum fluid proteins over time may flag progression early.",
       "Gum fluid proteins tracked over time may flag progression early. One cohort, a preprint.",
       detail="Periostin, VEGF, MMP-2, IL-1RA and MCP-4 led the biomarkers."),
    O("Preprint: read the paper"),
])

put("medrxiv-2026.04.17.26350883", [
    H("Eight AI systems read bitewings for secondary caries. Sensitivity stayed moderate."),
    P("science", "The test", "200 anonymized bitewings with 885 restored tooth surfaces; five commercial and three experimental systems."),
    SC("Specificity", "0.957 to 0.986: healthy surfaces rightly cleared", "Sensitivity", "0.327 to 0.487: many lesions missed",
       "Specificity ran from 0.957 to 0.986 but sensitivity only from 0.327 to 0.487, so many lesions were missed.", title="Two sides"),
    Q("Which kind of AI system was significantly better?", ["Commercial", "Experimental", "Neither"], 2,
      "Accuracy ran from 0.882 to 0.917; differences were not significant.",
      "No AI was significantly better: accuracy ran from 0.882 to 0.917 with no significant differences."),
    TF("Radiographic overlap and restoration edges were the main sources of error.", True,
       "The authors name overlapping, marginal defects and cervical artifacts.",
       "Overlap and restoration edges were the main sources of error, along with cervical artifacts."),
    TK("A cautious assistant: few false alarms, many misses.",
       "the systems favoured specificity over sensitivity: adjuncts, not a replacement for expert judgment.",
       detail="A cross-sectional study of 200 bitewings."),
    O("Preprint: read the paper"),
])

put("medrxiv-2026.07.23.26357672", [
    H("More than half of Medicaid preschoolers with untreated decay had a treatment gap."),
    P("groups", "The cohort", "766 eligible children in 18 pediatric practices in Northeastern Ohio; 487 (63.6%) saw a dentist within a year."),
    GN("Of children with untreated decay at baseline, what share had a treatment gap?", 58.1, 0, 100,
       "That is 90 of 155 children.", "58.1% of children with baseline decay had a treatment gap, 90 of 155.", unit="%"),
    SS("Back teeth", "More decayed back teeth: odds ratio 1.90", "Front teeth", "More decayed front teeth: odds ratio 2.19",
       "A treatment gap went with more decayed back teeth (OR 1.90) and more decayed front teeth (OR 2.19)."),
    HT("A caregiver's education decides whether decay gets treated.", "unsupported",
       "Age, sex, race and ethnicity, and caregiver education were not significantly associated with a gap.",
       "Caregiver education did not decide treatment: other socio-demographic variables were not significant."),
    DK("The authors point to silver diamine fluoride, which primary care providers can apply, to help close the gap.",
       "The authors point to silver diamine fluoride, which primary care providers can apply.",
       more="This was a retrospective look at trial data."),
    O("Preprint: read the paper"),
])

put("medrxiv-2026.10.19.26365937", [
    H("Three AI chatbots sat ten years of prosthodontic residency exams."),
    P("science", "The test", "ChatGPT-o1, Grok 3 and Gemini 2.0 Pro answered 1,487 questions from the 2015-2024 exams."),
    GN("What share of the 1,487 questions did ChatGPT-o1 get right?", 78.4, 0, 100,
       "Grok 3 got 76.4% and Gemini 2.0 Pro 73.2%.", "ChatGPT-o1 got 78.4% of 1,487 exam questions right.", unit="%"),
    Q("Which model gave the most consistent answers to duplicate questions?", ["ChatGPT-o1", "Grok 3", "Gemini 2.0 Pro"], 1,
      "Grok 3: 79.2% perfect matches, against 69.4% and 64.5%.",
      "Grok 3 was the most consistent on duplicate questions: 79.2% perfect matches against 69.4% and 64.5%."),
    TF("The models' year-to-year variability differed significantly.", False,
       "It did not: the P value was 0.097 or higher.", "The models' year-to-year variability did not differ significantly."),
    TK("70 to 80% on multiple choice: promising, but needs human oversight.",
       "70 to 80% accuracy on multiple choice is promising, but residual error warrants human oversight.",
       detail="The authors ask for transparent reporting before curricular use."),
    O("Preprint: read the paper"),
])

put("2612.03671", [
    H("What if a dental AI's test images were already in its training set?"),
    P("science", "DentUnity", "10,456 distinct images with 64,226 annotations in four tasks, mapped to 36 clinical concepts."),
    TF("Most official panoramic test images had no copy in the training data.", False,
       "96.1% were copies of training images.", "96.1% of the official panoramic test images were copies of training images."),
    SC("Leaked", "Scores inflated: classification macro-AP up 9.4 points", "Clean", "No test image has a detected copy in training",
       "Leaked splits inflate classification macro-AP by 9.4 points; clean splits have no detected copies.", title="Why clean splits"),
    SS("Intraoral", "Detection reached 14.8 mAP", "Panoramic", "Detection reached 14.1 mAP",
       "Reference models reach 14.8 mAP on intraoral and 14.1 mAP on panoramic detection."),
    TK("Clean splits make dental AI scores honest.", "Clean test splits make dental AI scores honest. The kit, splits, code and baselines are released.",
       detail="Build kit, splits, code and baselines are released."),
    O("Read the paper"),
])

put("2611.33643", [
    H("A benchmark asks AI to find caries on 3D intraoral scans, tooth by tooth."),
    P("science", "CariesBench", "5,932 3D intraoral scans, 85,455 multi-view renderings and 133,994 clinically grounded questions."),
    QN("Is screening a whole arch easier for AI than reasoning tooth by tooth?",
       "Yes: across 24 baseline models, arch-level screening scored higher than tooth-level reasoning.",
       "Whole-arch screening is easier for AI than tooth-level reasoning, across 24 baseline models."),
    SC("Baseline", "Qwen3-VL-8B: 52.7% clinical accuracy", "IntraoralGPT", "After CariesBench fine-tuning: 69.5%",
       "Fine-tuning on CariesBench raised the 19-task macro-average clinical accuracy from 52.7% to 69.5%.", title="Fine-tuning"),
    GN("After fine-tuning, what was the tooth-level reasoning (TDR) overall score?", 44.7, 0, 100,
       "It was 34.4% before fine-tuning.", "tooth-level reasoning rose from 34.4% to 44.7% after fine-tuning.", unit="%"),
    TK("Tooth-level reasoning is the hard part for AI.", "Tooth-level reasoning is the hard part: fine-tuning helped, but TDR stays below 45%.",
       detail="TDR overall went from 34.4% to 44.7%."),
    O("Read the paper"),
])
