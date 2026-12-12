"""Wave 7, dentistry rewrite batch E (the last five of the 23 existing dentistry reels)."""
from rewrite import *

put("openalex-W7223131182", [
    H("Dry mouth and mouth pain went with poor sleep in Canadian adults."),
    P("groups", "The survey", "Adults in the 2017-2018 Canadian Community Health Survey: four oral health indicators, four sleep outcomes."),
    GN("What was the adjusted odds ratio for insomnia symptoms with dry mouth?", 1.904, 1, 3,
       "Oral pain was close behind at 1.826.", "Dry mouth had the strongest link with insomnia symptoms: adjusted odds ratio 1.904, oral pain 1.826.", ms=6500),
    Q("Which indicator linked most strongly to unrefreshing sleep?", ["Oral pain", "Dry mouth", "Bleeding gums"], 0,
      "Oral pain (AOR 1.937), ahead of dry mouth (1.808).",
      "Oral pain (AOR 1.937) and dry mouth (AOR 1.808) were linked to higher odds of unrefreshing sleep."),
    TF("This survey shows that mouth problems cause poor sleep.", False,
       "It found associations in survey data; cause and direction are not shown.",
       "The study found associations between oral health problems and sleep disturbance, not cause."),
    TK("Mouth problems and poor sleep go together.", "Oral health problems are associated with multiple dimensions of sleep disturbance.",
       detail="The authors urge screening across dental and sleep medicine."),
    O("Read the paper"),
])

put("openalex-W7223170664", [
    H("Tooth-coloured crowns matched steel crowns for 12 months on children's molars."),
    P("groups", "The trial", "74 healthy children aged 4 to 6 were randomly given BioFlex or stainless-steel crowns using the Hall technique."),
    SC("Steel", "Success at 12 months: 94.6%", "BioFlex", "Success at 12 months: 91.9%",
       "At 12 months success was 94.6% for steel crowns and 91.9% for BioFlex crowns, not significantly different.", title="Crown success"),
    TF("BioFlex crowns collected less plaque than steel crowns.", False,
       "They showed higher plaque at 6 and 12 months.", "BioFlex crowns showed higher plaque than steel crowns at 6 and 12 months."),
    SS("Children", "Satisfaction favoured BioFlex crowns", "Parents", "Higher satisfaction with colour and overall",
       "Child satisfaction favoured BioFlex crowns; parents were more satisfied with colour and overall."),
    TK("A tooth-coloured option, with careful case selection.", "BioFlex crowns are an esthetic alternative, but perforation risk and plaque call for careful selection.",
       detail="Longer-term follow-up is needed."),
    O("Read the paper"),
])

put("openalex-W7222933924", [
    H("Cropping dental X-rays made ChatGPT worse and Gemini better in one test."),
    P("science", "The test", "50 periapical X-rays in 5 endodontic categories; two AI systems, 25 undergraduate and 20 postgraduate students."),
    SC("Full image", "ChatGPT accuracy: 68.0%", "Cropped", "ChatGPT accuracy: 50.0%",
       "Cropping significantly reduced ChatGPT accuracy, from 68.0% to 50.0% (p = 0.0117).", title="Cropping"),
    GN("What overall accuracy did the postgraduate students reach?", 84.9, 0, 100,
       "Undergraduate students reached 78.7%.", "Postgraduate students had the highest overall accuracy, 84.9%, ahead of undergraduates at 78.7%.", unit="%"),
    TF("Cropping significantly changed Gemini's accuracy.", False,
       "It rose from 72.0% to 82.0%, but not significantly (p = 0.3018).", "Gemini rose from 72.0% to 82.0% when cropped, not a significant change (p = 0.3018)."),
    TK("AI did not consistently beat trained humans.", "AI performance was heterogeneous and did not consistently exceed trained human observers.",
       detail="It should not replace clinical assessment."),
    O("Read the paper"),
])

put("openalex-W7223176878", [
    H("The most accurate dental chatbot was also the hardest to read."),
    P("science", "The test", "Four chatbots answered 33 dental patient questions, giving 132 responses rated by three dental evaluators."),
    Q("Which chatbot had the highest quality and accuracy scores?", ["ChatGPT 5.2", "Gemini", "Grok 3"], 1,
      "But its readability score was significantly lower than the others.",
      "Gemini had the highest quality, accuracy, understandability and actionability, but lower readability."),
    TF("One chatbot beat the others on all five dimensions.", False,
       "No model dominated another across all five dimensions.", "No model dominated another across all five dimensions."),
    HT("AI chatbots give uniformly good dental answers.", "unsupported",
       "Strengths were model-specific, and rater reliability was poor for quality and accuracy.",
       "The chatbots showed model-specific strengths rather than uniform superiority."),
    TK("Judge chatbots on many dimensions, not one.", "The chatbots showed model-specific strengths rather than uniform superiority.",
       detail="Accuracy, readability and actionability pulled apart."),
    O("Read the paper"),
])

put("openalex-W7216181558", [
    H("Under a countdown, deep underfilling rose in a test of 42 dentists and students."),
    P("science", "The test", "42 dentists and dental students filled three cavities each in a randomised laboratory experiment."),
    TF("Skill confidence reliably predicted filling quality.", False,
       "Neither confidence nor self-assessed quality reflected externally assessed quality.",
       "Neither skill confidence nor self-assessed filling quality reliably reflected externally assessed quality."),
    SS("Dentists", "Reported higher skill confidence", "Students", "Reported lower skill confidence",
       "Dentists reported higher skill confidence than students for both techniques."),
    HT("A bulk-fill base technique protects quality under time pressure.", "unsupported",
       "Overall filling quality did not differ significantly between the two techniques.",
       "Overall filling quality under time pressure did not differ significantly between the two techniques."),
    TK("Feeling confident is not the same as filling well.", "Self-assessed and externally assessed filling quality were not associated.",
       detail="A small laboratory experiment."),
    O("Read the paper"),
])
