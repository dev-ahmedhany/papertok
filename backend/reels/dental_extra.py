"""Seven hand-written dental reels (medRxiv + arXiv) that bring the dentistry interest to 25 reels.

    REELS_DATA=<data folder> python -m backend.reels.dental_extra

Findings only, no treatment advice; numbers are the abstract's. Preprints say so in the outro.
"""
from backend.reels.compose import C, H, O, P, S, W, run_batch

run_batch([
    ("medrxiv-2026.03.11.26348163", "violet", "🧪", [
        H("A temporal AI model predicted periodontitis progression from gingival fluid proteins."),
        P("science", "The cohort", "413 participants, 501 periodontal sites, 64 protein biomarkers measured every 2 months for 12 months."),
        S("0.867", "AUC-ROC for next-visit progression, 2 months ahead"),
        P("insights", "Error cut", "Attachment level prediction error fell 47.7% (1.139 to 0.596 mm) against linear regression."),
        P("warning", "One cohort", "The abstract reports results from a single prospective cohort, and it is a preprint."),
        W("Periostin, VEGF, MMP-2, IL-1RA and MCP-4 were the core biomarkers, with different profiles for current and next-visit tasks.", 6000),
        O("Preprint: read the paper")]),
    ("medrxiv-2026.07.23.26357672", "rose", "🧒", [
        H("More than half of Medicaid preschoolers with untreated decay had a treatment gap."),
        P("groups", "The cohort", "766 eligible children in 18 pediatric practices in Northeastern Ohio; 487 (63.6%) saw a dentist within a year."),
        S("58.1%", "of 155 children with baseline decay had a treatment gap"),
        P("insights", "Where decay was", "A gap was linked to more decayed posterior teeth (OR 1.90) and anterior teeth (OR 2.19)."),
        P("warning", "Design", "A retrospective analysis of a cluster-randomized trial; treatment was identified from Medicaid claims."),
        W("Other socio-demographic variables were not significantly associated with a treatment gap.", 5000),
        O("Preprint: read the paper")]),
    ("medrxiv-2026.04.17.26350883", "teal", "🩻", [
        H("Eight AI systems read bitewings for secondary caries. Sensitivity stayed moderate."),
        P("science", "The test", "200 anonymized bitewings with 885 restored tooth surfaces; five commercial and three experimental systems."),
        C("Specificity 0.957 to 0.986 across systems", "Sensitivity 0.327 to 0.487 across systems", "High", "Moderate"),
        P("insights", "No winner", "Accuracy ranged from 0.882 to 0.917, with no significant differences among models."),
        P("warning", "Misclassification", "Radiographic overlapping, marginal restoration defects and cervical artifacts were the main sources."),
        W("It is a cross-sectional diagnostic accuracy study on 200 bitewings, posted as a preprint.", 5000),
        O("Preprint: read the paper")]),
    ("medrxiv-2026.10.19.26365937", "amber", "🎓", [
        H("Three AI chatbots sat ten years of prosthodontic residency exams."),
        P("science", "The test", "ChatGPT-o1, Grok 3 and Gemini 2.0 Pro answered 1,487 questions from the 2015-2024 exams."),
        S("78.4%", "ChatGPT-o1 accuracy (Grok 3 76.4%, Gemini 73.2%)"),
        P("insights", "Consistency", "On duplicate questions Grok 3 gave perfect matches 79.2% of the time, versus 69.4% and 64.5%."),
        W("The authors say residual error and inconsistency warrant human oversight; the content was multiple choice.", 5500),
        O("Preprint: read the paper")]),
    ("2612.03671", "sky", "🗂️", [
        H("96.1% of one dental X-ray test set were copies of training images."),
        P("science", "DentUnity", "10,456 distinct images with 64,226 annotations in four tasks, mapped to 36 clinical concepts."),
        S("96.1%", "of official panoramic test images were training copies"),
        P("insights", "Leaked scores", "Leaked splits inflate classification macro-AP by 9.4 points."),
        P("check_circle", "Clean splits", "No test image of any task has a detected copy in any task's training data."),
        W("The build kit, splits, code and baselines are released.", 4500),
        O()]),
    ("2611.33643", "lime", "🦷", [
        H("A benchmark asks AI to find caries on 3D intraoral scans, tooth by tooth."),
        P("science", "CariesBench", "5,932 3D intraoral scans, 85,455 multi-view renderings and 133,994 clinically grounded questions."),
        P("insights", "Two levels", "Across 24 baseline models, arch-level screening scored higher than tooth-level diagnostic reasoning."),
        C("Qwen3-VL-8B baseline: 52.7% clinical accuracy", "After fine-tuning on CariesBench: 69.5%", "Baseline", "IntraoralGPT"),
        W("Fine-tuning raised the tooth-level overall score from 34.4% to 44.7%.", 4500),
        O()]),
    ("2609.21628", "violet", "📐", [
        H("Detecting teeth on panoramic X-rays is solved. Outlining them is not."),
        P("science", "The corpus", "1,422 panoramic radiographs with 42,142 expert-delineated tooth polygons."),
        S("0.717", "mask mAP50-95 at 1280 px, up from 0.656 at 640 px"),
        P("insights", "Architecture", "A transformer with 2.1x the parameters was statistically equivalent to a one-stage detector in-domain."),
        P("warning", "Domain shift", "Zero-shot transfer to an independent cohort cost 62% of mask mAP50-95 but only 18% of mAP50."),
        W("The authors conclude boundary precision is the binding constraint, with residual error in the apical third.", 5500),
        O()]),
])
