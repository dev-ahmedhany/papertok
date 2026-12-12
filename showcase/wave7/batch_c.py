"""Wave 7, dentistry rewrite batch C."""
from rewrite import *

put("openalex-W7223127232", [
    H("Three AI chatbots answered dental X-ray safety questions. Experts rated them."),
    P("science", "The test", "Three radiologists rated single answers from ChatGPT, Gemini and Copilot to 20 dental radiology questions."),
    Q("Which setup got the most favourable accuracy and safety ratings?", ["ChatGPT", "Gemini", "Copilot"], 0,
      "ChatGPT beat Gemini and Copilot on accuracy, relevance, safety and misinformation.",
      "ChatGPT got more favourable ratings than Gemini and Copilot for accuracy, relevance, safety and misinformation."),
    TF("Every ChatGPT accuracy and safety rating was the maximum.", True,
       "The abstract reports 100% maximum ratings, a ceiling effect.", "ChatGPT's accuracy and safety ratings were all at the maximum, a ceiling effect."),
    HT("AI chatbots are now safe sources of dental X-ray advice.", "mixed",
       "ChatGPT rated best here, but on 20 questions, one answer each, with unequal setups.",
       "ChatGPT rated best, but on 20 questions with one answer each and unequal setups, so only partly proven."),
    TK("Ratings differed, but the test was small and unequal.", "Expert ratings differed across platforms, but the test had 20 questions and 60 answers, one per question.",
       detail="It does not prove general superiority."),
    O("Read the paper"),
])

put("openalex-W7150718891", [
    H("Teenagers' dental fear scores fell after one check-up in a Zagreb study."),
    P("groups", "The study", "150 children aged 12 to 18 in Zagreb, Croatia, were measured for dental fear."),
    SC("Before", "Average fear score (MDAS): 9.79", "After", "Average fear score (MDAS): 8.03",
       "Average MDAS fell from 9.79 before the check-up to 8.03 after it, still mild anxiety.", title="One check-up"),
    GN("Before the check-up, what share of children showed mild dental anxiety?", 55.3, 0, 100,
       "41.3% showed moderate and 3.3% severe anxiety.", "At first, 55.3% of children showed mild dental anxiety, 41.3% moderate and 3.3% severe.", unit="%"),
    TF("Anxiety kept falling significantly from the check-up to three months later.", False,
       "The difference between those two time points was not significant (p = 0.616).",
       "Between right after the check-up and three months later, the difference was not statistically significant."),
    TK("Most children were less anxious after the check-up.", "Dental anxiety decreased in most children, and greater initial fear went with a greater drop.",
       detail="This links, but does not prove cause."),
    O("Read the paper"),
])

put("openalex-W7135200035", [
    H("Six phone photos and an AI mapped plaque on children's teeth, with no dye."),
    P("image", "The tool", "PlaqueSAM analyses six guided smartphone photos of a child's teeth, without disclosing agents or retractors."),
    GN("What accuracy did PlaqueSAM reach for plaque on the 81 test children?", 79.6, 0, 100,
       "Sensitivity was 76.58% and specificity 82.47%.", "PlaqueSAM reached 79.60% accuracy on 81 children, with sensitivity 76.58% and specificity 82.47%.", unit="%"),
    FC("What did it need to see plaque?", "Six smartphone photos taken with alignment overlays. No dye, no plastic retractors.",
       "It needs six smartphone photos taken with alignment overlays: no disclosing agents or retractors."),
    HT("Parents can already use it at home.", "unsupported",
       "The authors say home use still needs validation in real-world, user-operated conditions.",
       "Not yet: home-based use requires further validation under real-world, user-operated conditions."),
    TK("A promising plaque screen, not yet proven at home.", "PlaqueSAM may support future plaque screening, but home use needs real-world validation.",
       detail="Trained on 3,402 photos from 567 children."),
    O("Read the paper"),
])

put("openalex-W7215132463", [
    H("Two thirds of 15 herbal toothpastes tested had under 600 ppm fluoride."),
    P("science", "Lab test", "Fifteen commercial herbal toothpastes were tested for fluoride, antibacterial effect and cell toxicity."),
    SS("Low fluoride", "66.67% had under 600 ppm", "About 1500", "Only 20% reached about 1500 ppm",
       "66.67% of the products had under 600 ppm fluoride and only 20% reached about 1500 ppm."),
    Q("How many of the 15 had strong antibacterial activity?", ["About a quarter", "About half", "Nearly all"], 0,
      "26.67% of samples, with inhibition zones of 2.12 to 2.18 cm.",
      "Strong antibacterial activity was seen in 26.67% of samples, about a quarter."),
    TF("Higher fluoride went with higher toxicity to cells.", False,
       "Fluoride concentration showed no association with greater cytotoxicity.",
       "Fluoride concentration showed no association with greater cytotoxicity."),
    TK("Strong antibacterial effect often came with higher toxicity to cells.",
       "Strong antibacterial herbal toothpastes often showed moderate to high cytotoxicity; clearer labels are needed.",
       detail="Lab tests only, one bacterial species."),
    O("Read the paper"),
])
