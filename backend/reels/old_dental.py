"""Convert the 18 finished dental scripts of the old video project (~/coord/old-dental/<key>/) into PaperTok reels.

    python -m backend.reels.old_dental stage      # write the 18 reels to <data>/reels-staged/ (no database needed)
    python -m backend.reels.old_dental publish    # copy those whose paper is in <data>/papertok.db into <data>/reels/

Each old `summary.json` has the headline, numbers and caveats. The wording below is rewritten for our scene types:
facts and numbers as in the summary, findings only (no treatment advice), the study's limits in the last scene.
Every reel is validated against the paper's own abstract (from the database if the paper is stored, else meta.json).
The paper ids are the ones agent 1 stores: openalex-W<number> (the 11 pmc-/doi- keys were looked up by DOI).
"""
import json
import os
import shutil
import sys

from backend.reels import compose
from backend.reels.compose import C, H, O, P, S, W

OLD = os.path.expanduser("~/coord/old-dental")


def reels():
    return [
        ("doi-10.1007_s00784-026-07182-2", "openalex-W7220835484", "amber", "🦷", [
            H("1 in 5 children had chalky molars. Early illness explains little of it."),
            P("groups", "The sample", "Bavarian children were examined and their parents answered questionnaires."),
            S("20.0%", "of 1,315 children had molar-incisor hypomineralization (MIH)"),
            P("insights", "Early illness", "Middle-ear infection (odds ratio 1.91) and antibiotics (1.86) in the first year were linked to MIH."),
            P("warning", "Too few cases", "These links involved few cases and cannot explain the 20.0% prevalence; the cause of MIH remains unclear."),
            W("Only 26.9% of parents returned questionnaires, and they recalled illnesses years later.", 5500),
            O()]),
        ("doi-10.1371-journal.pone.0361147", "openalex-W7224846304", "teal", "🧪", [
            H("Bone chemistry may show tobacco use, but the burial site muddies the signal."),
            P("science", "Archaeometabolomics", "Mass spectrometry of bone from 257 Dutch people of the 17th to 19th centuries."),
            S("0.375", "balanced error rate of the C18 model"),
            P("insights", "Site matters", "Adding sex, site and age cut the error rate from 0.445 to 0.341; site had the largest importance."),
            W("Site and period are confounded, and site and sex may affect the signal.", 5000),
            O()]),
        ("doi-10.1371-journal.pone.0361422", "openalex-W7224820077", "violet", "🦷", [
            H("Losing all teeth was linked to disability in daily tasks among older adults."),
            P("groups", "Three countries", "63,074 older adults in national ageing studies in England, the United States and India."),
            S("1.30", "pooled odds ratio for disability in basic daily tasks"),
            P("insights", "Grip strength", "Grip strength accounted for 52.8% of the link in England and 52.0% in the United States."),
            P("check_circle", "Shopping and money", "For shopping-and-money tasks, the pooled odds ratio was 1.27."),
            W("The study is observational: other differences or reverse causation could explain part of the link.", 5500),
            O()]),
        ("doi-10.3389-fdmed.2026.1987579", "openalex-W7223320110", "rose", "😬", [
            H("About 1 in 10 Norwegian dental patients reported moderate dental anxiety."),
            S("5,880", "dental patients across Norway took the anxiety scale"),
            P("insights", "How common", "About one in ten reported moderate dental anxiety (MDAS 15+), one in twenty high anxiety (MDAS 19+)."),
            P("insights", "Fear of injections", "Among patients with high anticipatory anxiety, eight out of ten also feared local anesthetic injections."),
            P("groups", "Who", "The highest anxiety scores were among women and patients aged 20 to 40."),
            W("The response rate is unknown, dentists were not randomly selected and data covered one week.", 5500),
            O()]),
        ("doi-10.3389-froh.2026.1937905", "openalex-W7223127232", "sky", "🩻", [
            H("Three AI chatbots answered dental X-ray safety questions. Experts rated them."),
            P("science", "The test", "Three radiologists rated single answers from ChatGPT, Gemini and Copilot to 20 dental radiology questions."),
            S("100%", "of 60 ChatGPT accuracy and safety ratings were the maximum"),
            P("warning", "Outdated advice", "Gemini gave outdated named shielding advice in 12 of 20 answers; Copilot in 11 of 20."),
            W("Setups were unequal, with one answer per question and no patients measured; it does not prove general superiority.", 6000),
            O()]),
        ("doi-10.3390-children13101384", "openalex-W7150718891", "lime", "🦷", [
            H("Teenagers' dental fear scores fell after one check-up in a Zagreb study."),
            P("groups", "The study", "150 children aged 12 to 18 in Zagreb, Croatia, were measured for dental fear."),
            C("Average fear score 9.79 before the check-up", "Average fear score 8.03 after the check-up", "Before", "After"),
            P("insights", "Linked factors", "Money for dental care, clinic type and a positive past dentist visit were linked to fear levels."),
            W("Only 61 of 150 children returned at three months, and the design shows links, not causes.", 5500),
            O()]),
        ("openalex-W7135200035", "openalex-W7135200035", "teal", "📱", [
            H("Six phone photos and an AI mapped plaque on children's teeth, with no dye."),
            P("image", "The tool", "PlaqueSAM analyses six guided smartphone photos of a child's teeth, without disclosing agents or retractors."),
            S("79.60%", "plaque accuracy on 81 test children"),
            P("insights", "Training data", "3,402 photographs from 567 preschool children across 11 kindergartens in Hong Kong."),
            P("check_circle", "Per tooth", "Sensitivity was 76.58% and specificity 82.47% for plaque on each tooth."),
            W("Trained staff took all photos on one phone; use by parents at home was not tested here.", 5500),
            O()]),
        ("openalex-W7202325201", "openalex-W7202325201", "violet", "🧬", [
            H("In babies the shared home shapes mouth bacteria; in adults genes matter more."),
            P("groups", "Twin study", "Saliva from 3,387 Swedish twin pairs was sequenced to compare infants and adults."),
            S(">50%", "of infant variance came from the shared environment"),
            P("insights", "Adults", "Genes explained 19-45% of variance in core diversity metrics; shared environment contributed little."),
            P("science", "Oral taxa", "Several clinically relevant oral taxa were roughly one-third heritable in adults."),
            W("It is cross-sectional: infants and adults were different twins, not followed over time.", 5500),
            O()]),
        ("openalex-W7215132463", "openalex-W7215132463", "amber", "🪥", [
            H("Two thirds of 15 herbal toothpastes tested had under 600 ppm fluoride."),
            P("science", "Lab test", "Fifteen commercial herbal toothpastes were tested for fluoride, antibacterial effect and cell toxicity."),
            S("66.67%", "of the products had less than 600 ppm fluoride"),
            P("insights", "A trade-off", "Stronger antibacterial action went with higher toxicity to cultured cells (rs = -0.579 in L929 cells)."),
            P("warning", "Labels", "Most products did not state the fluoride type or concentration on the label."),
            W("All tests used bacteria and cells in the lab, not people's mouths, with one bacterial species.", 5500),
            O()]),
        ("openalex-W7220663654", "openalex-W7220663654", "rose", "💊", [
            H("Sugar and acid in children's medicines: a lab check of 20 Belgian products."),
            S("7 of 20", "medicines contained fermentable sugars"),
            P("warning", "Acidity", "13 of 20 had a pH below 5.5, an approximate critical pH for enamel, including sugar-free products."),
            P("insights", "Daily sugar", "At the maximum labelled dose, sugar from one product ranged from 0.19 to 14.9 g a day."),
            W("It was a lab test of 20 products picked on purpose; effects on real teeth were not measured.", 5500),
            O()]),
        ("openalex-W7220959411", "openalex-W7220959411", "sky", "🎹", [
            H("Children who play piano reported less dental anxiety in one Turkish study."),
            P("groups", "The groups", "80 children aged 7 to 11 having sealants: 40 took regular piano lessons, 40 did not."),
            C("Anxiety score 20.4 before, 15.0 after", "Anxiety score 21.2 before, 18.0 after", "Piano", "Others"),
            P("insights", "Heart rate", "In the piano group, heart rate fell from 89.5 to 85.5 beats per minute during the visit."),
            W("It is an observational snapshot, not a trial: piano families differed, so the cause is unproven.", 5500),
            O()]),
        ("openalex-W7222877258", "openalex-W7222877258", "teal", "🤖", [
            H("An AI read the first x-ray after implant placement and flagged later bone disease."),
            P("science", "The data", "195 implants in 108 patients from two centres, followed for 7.5 years on average."),
            S("0.83", "AUC of the best model, a frozen InceptionV3"),
            P("insights", "Accuracy", "The best model classified 74% of implants correctly; 28 of 195 developed peri-implantitis."),
            P("warning", "Retraining", "Fully retraining the networks did worse, with AUCs of 0.63 to 0.69."),
            W("It is retrospective, 2D x-rays miss gum tissue, and the model has not been tested in a clinic.", 5500),
            O()]),
        ("openalex-W7223013247", "openalex-W7223013247", "violet", "🩺", [
            H("Diabetes plus gum disease: a 51% higher death rate than having neither."),
            P("groups", "The cohort", "10,632 US adults aged 30 and over, followed for up to a decade; 978 had both conditions."),
            S("1.51", "times the all-cause death rate versus neither condition"),
            P("insights", "Versus gum disease alone", "Both conditions: 31% higher death rate than gum disease alone; 55% higher cardiovascular death rate."),
            P("psychology", "Risk model", "Machine-learning models predicted 5-year death with a C-index of 0.86; blood inflammation scores added nothing."),
            W("It is observational: both conditions were measured once, so the link may reflect other causes.", 5500),
            O()]),
        ("pmc-PMC13686476", "openalex-W7223131182", "lime", "😴", [
            H("In 104,636 Canadians, dry mouth and mouth pain were linked to insomnia."),
            S("1.904", "odds ratio for dry mouth and insomnia"),
            P("insights", "Mouth pain", "Oral pain was linked to insomnia (odds ratio 1.826) and to unrefreshing sleep (1.937)."),
            P("check_circle", "Poor oral health", "Poor oral health was linked to short sleep (odds ratio 1.623)."),
            P("science", "Adjusted", "All four oral health indicators were linked to most sleep outcomes in the fully adjusted model."),
            W("It is cross-sectional and self-reported: it cannot show whether mouth problems disturb sleep or the reverse.", 6000),
            O()]),
        ("pmc-PMC13690905", "openalex-W7223170664", "amber", "👑", [
            H("Tooth-coloured crowns matched steel crowns for 12 months on children's molars."),
            P("groups", "The trial", "A randomized trial of 74 children aged 4 to 6, using the Hall technique on baby molars."),
            C("Steel crowns: 94.6% still succeeding at 12 months", "White crowns: 91.9% still succeeding at 12 months", "Steel", "White"),
            P("warning", "Wear", "White crowns wore through in 2 of 37 teeth and collected more plaque; children and parents preferred their look."),
            W("No major failure such as an abscess in either group, but only 74 children were followed for 12 months.", 6000),
            O()]),
        ("pmc-PMC13702894", "openalex-W7222933924", "rose", "🩻", [
            H("Cropping dental X-rays made ChatGPT worse and Gemini better in one test."),
            P("science", "The test", "50 endodontic X-rays were classified by dental students, Gemini and ChatGPT."),
            C("ChatGPT: 68.0% accuracy on full images", "ChatGPT: 50.0% accuracy when cropped", "Full", "Cropped"),
            P("insights", "Gemini", "Gemini rose from 72.0% to 82.0% when cropped, a change that was not statistically significant."),
            P("groups", "Students", "Postgraduate students scored 84.9% and undergraduates 78.7%."),
            W("Only 50 X-rays, one answer per AI per image, no clinical information; chatbot versions change fast.", 5500),
            O()]),
        ("pmc-PMC13703409", "openalex-W7223176878", "sky", "💬", [
            H("The most accurate dental chatbot was also the hardest to read."),
            P("science", "The test", "Four chatbots answered 33 dental patient questions, with Turkish-language readability assessed."),
            S("132", "chatbot answers assessed by three dental evaluators"),
            P("insights", "Gemini", "Gemini had the highest quality and clinical accuracy scores, but its readability score was significantly lower."),
            W("No model won on every measure, and expert raters agreed poorly on quality.", 5000),
            O()]),
        ("pmc-PMC13703584", "openalex-W7216181558", "teal", "⏱️", [
            H("Under a countdown, deep underfilling rose in a test of 42 dentists and students."),
            P("science", "The test", "42 dentists and students placed fillings in model teeth, with and without time pressure."),
            C("Fillings underfilled by 1 mm or more: 4 of 42", "Fillings underfilled by 1 mm or more: 9 of 42", "No limit", "Countdown"),
            P("insights", "Layered technique", "Under time pressure: 36% of low-confidence operators' fillings were good, 0% of high-confidence ones."),
            W("It is a small lab study on model teeth; across all participants the confidence difference was not significant.", 6000),
            O()]),
    ]


def meta_of(key):
    with open(os.path.join(OLD, key, "meta.json"), encoding="utf-8") as f:
        m = json.load(f)
    authors = [a.strip() for a in m["authors"].replace(" et al.", "").split(",") if a.strip()]
    return {"title": m["title"], "authors": authors, "abstract": m["abstract"], "category": "openalex:Dentistry/" + m.get("category", ""),
            "published": m["publication_date"], "paper_url": m.get("url") or "https://doi.org/" + m["id"], "source": "openalex"}


def stage(staged):
    ok = 0
    for key, pid, accent, emoji, scenes in reels():
        errs = compose.write_reel(pid, accent, emoji, scenes, meta=meta_of(key), out=staged)
        if errs:
            print("FAIL", pid, key)
            for e in errs:
                print("   -", e)
        else:
            ok += 1
    print(f"staged {ok}/{len(reels())} in {staged}")
    return ok == len(reels())


def publish(staged):
    moved = 0
    for _key, pid, *_ in reels():
        src = os.path.join(staged, pid + ".json")
        if not os.path.exists(src):
            continue
        row = compose._paper(pid)
        if row is None:
            print("waiting for the paper:", pid)
            continue
        with open(src, encoding="utf-8") as f:
            reel = json.load(f)
        errs = compose.validate_reel(reel, row["abstract"])   # again, now against the stored abstract
        if row.get("paper_url"):
            reel["links"] = {"paper": row["paper_url"]}
        if errs:
            print("FAIL", pid, errs)
            continue
        os.makedirs(compose.OUT, exist_ok=True)
        tmp = os.path.join(compose.OUT, f".{pid}.tmp")
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(reel, f, ensure_ascii=False, indent=2)
            f.write("\n")
        os.replace(tmp, os.path.join(compose.OUT, pid + ".json"))
        moved += 1
    print(f"published {moved} reels to {compose.OUT}")


if __name__ == "__main__":
    staged = os.path.join(compose.DATA, "reels-staged")
    if len(sys.argv) > 1 and sys.argv[1] == "publish":
        publish(staged)
    else:
        sys.exit(0 if stage(staged) else 1)
