"""Build all offline-first Telugu curriculum JSON assets for the Flutter app.

Outputs into ../app/assets/curriculum/:
  - learning_graph.json          (30 Grade 1–10 DAG nodes LG-01..LG-30)
  - varnamala_and_gunintalu.json (Achulu, Hallulu, Gunintalu, Ottulu, Class 1 units)
  - crosswords.json              (5 progressive Telugu Akshara crossword levels)
  - picture_words.json           (4-mode Match Picture-to-Word & minimal-pair decks)
  - assessments.json             (4-skill test packs: Pronunciation, Reading, Listening, Matching)
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Dict, List

from crossword_generator import CrosswordEntry, generate_crossword
from grammar_seed import build_grammar_labs
from telugu_akshara import GUNINTAM_SIGNS, build_gunintam_row, tokenize_aksharas

OUTPUT_DIR = Path(__file__).resolve().parent.parent / "app" / "assets" / "curriculum"


def build_learning_graph() -> List[dict]:
    """30-node Grade 1–10 Learning Graph DAG."""
    return [
        # Tier 1: Grade 1 — Script Foundations
        {
            "id": "LG-01",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "మొదటి అక్షరాలు (పడవ, పనస)",
            "title_en": "First Words & Letters (ప డ వ న స)",
            "prereqs": [],
            "target_chars": ["ప", "డ", "వ", "న", "స"],
            "games": ["picture_word_l1", "box_combo", "trace_pad"],
            "ap_scert_ref": "Class 1 Ch. 1: పడవ, చందమామ రావె",
        },
        {
            "id": "LG-02",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "మౌలిక హల్లులు & అచ్చులు",
            "title_en": "Core Consonants & Vowels (గ ం ఉ త బ ల అ ర క)",
            "prereqs": ["LG-01"],
            "target_chars": ["గ", "ం", "ఉ", "త", "బ", "ల", "అ", "ర", "క"],
            "games": ["crossword_l1", "akshara_rain", "word_maze"],
            "ap_scert_ref": "Class 1 Ch. 2–3: మేలుకొలుపు, ఉడత, తకధిమితోం, అరక",
        },
        {
            "id": "LG-03",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "అచ్చులు & పోలిక అక్షరాలు",
            "title_en": "Vowels & Look-Alike Pairs",
            "prereqs": ["LG-02"],
            "target_chars": ["ఆ", "ఇ", "ఈ", "ఊ", "ఎ", "ఏ", "ఐ", "ట", "జ", "ద", "చ", "మ", "య"],
            "games": ["minimal_pair_trap", "crossword_l1"],
            "ap_scert_ref": "Class 1 Ch. 4–6: ఊహల ఊయల, ఆట, జడ–దండ, ఇల్లు–ఈగ, ఎలుకమ్మ",
        },
        {
            "id": "LG-04",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "మహాప్రాణాలు & పూర్తి వర్ణమాల",
            "title_en": "Aspirates & Complete Varnamala",
            "prereqs": ["LG-03"],
            "target_chars": ["ఒ", "ఓ", "ఔ", "ఖ", "ఘ", "ఛ", "ఝ", "ఠ", "ఢ", "ణ", "థ", "ధ", "ఫ", "భ", "శ", "ష", "హ", "ళ"],
            "games": ["varnamala_speed", "aspirate_ear_drill"],
            "ap_scert_ref": "Class 1 Ch. 7–8: అమ్మ ఒడి, మేఘం–ఛత్రం, పాఠశాల పండుగ",
        },
        {
            "id": "LG-05",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "పదబంధం & జంటపదాలు",
            "title_en": "Padabandham Fluency & Reduplicatives",
            "prereqs": ["LG-04"],
            "target_chars": ["గలగల", "కిలకిల", "చకచక"],
            "games": ["padabandham_wheel", "crossword_l1"],
            "ap_scert_ref": "Class 1 Ch. 9: గలగల మాటలు & పదబంధం 1–9",
        },
        {
            "id": "LG-06",
            "grade": 1,
            "tier": 1,
            "tier_name": "Script Foundations",
            "title_te": "గుణింతపు గుర్తులు పరిచయం",
            "title_en": "Gunintapu Gurthulu (Vowel Diacritics)",
            "prereqs": ["LG-05"],
            "target_chars": ["ా", "ి", "ీ", "ు", "ూ", "ృ", "ె", "ే", "ై", "ొ", "ో", "ౌ"],
            "games": ["gunintam_forge"],
            "ap_scert_ref": "Class 1 Ch. 9: గుణింతాలం",
        },
        # Tier 2: Grade 2 — Syllables & Conjuncts
        {
            "id": "LG-07",
            "grade": 2,
            "tier": 2,
            "tier_name": "Syllables & Conjuncts",
            "title_te": "సాధారణ గుణింతాలు",
            "title_en": "Regular Gunintalu Fluency",
            "prereqs": ["LG-06"],
            "target_chars": ["వాన", "చిలక", "పూలు", "కోతి"],
            "games": ["gunintam_matrix_race", "crossword_l2", "picture_word_l2"],
            "ap_scert_ref": "Class 2 Ch. 1–3: వాన, పూచినపూలు, కొంటెకోతి",
        },
        {
            "id": "LG-08",
            "grade": 2,
            "tier": 2,
            "tier_name": "Syllables & Conjuncts",
            "title_te": "ప్రత్యేక గుణింతాలు",
            "title_en": "Irregular Gunintalu Shapes (క మ య వ జ హ స ప)",
            "prereqs": ["LG-07"],
            "target_chars": ["కి", "కీ", "మి", "ము", "మొ", "పు", "పూ"],
            "games": ["shape_shifter_spotter", "trace_pad"],
            "ap_scert_ref": "Class 2 Gunintalu Deep Dive",
        },
        {
            "id": "LG-09",
            "grade": 2,
            "tier": 2,
            "tier_name": "Syllables & Conjuncts",
            "title_te": "ద్విత్వాక్షరాలు (ఒత్తులు — 1)",
            "title_en": "Geminate Ottulu (అమ్మ, అక్క, అప్పడాలు)",
            "prereqs": ["LG-08"],
            "target_chars": ["మ్మ", "క్క", "ప్ప", "ట్ట", "ల్ల", "న్న"],
            "games": ["ottu_forge", "crossword_l2"],
            "ap_scert_ref": "Class 2 Ch. 4–7: అప్పడాలు–బజ్జీలు, సబ్బుబిళ్ళ, అరటిచెట్టు, అమ్మమ్మగారిల్లు",
        },
        {
            "id": "LG-10",
            "grade": 2,
            "tier": 2,
            "tier_name": "Syllables & Conjuncts",
            "title_te": "సంయుక్తాక్షరాలు (ఒత్తులబుట్ట)",
            "title_en": "Consonant Cluster Ottulu (ప్రశ్న, విద్య, రాష్ట్రం)",
            "prereqs": ["LG-09"],
            "target_chars": ["ప్ర", "శ్న", "ద్య", "ష్ట్ర"],
            "games": ["ottu_cluster_builder", "crossword_l2"],
            "ap_scert_ref": "Class 2 Ch. 8–9: పాపనవ్వు, ఒత్తులబుట్ట, కాలచక్రం",
        },
        # Tier 3: Grades 3–4 — Core Grammar & Sentences
        {
            "id": "LG-11",
            "grade": 3,
            "tier": 3,
            "tier_name": "Core Grammar & Sentences",
            "title_te": "భాషాభాగాలు పరిచయం",
            "title_en": "Parts of Speech (Noun, Pronoun, Adj, Verb)",
            "prereqs": ["LG-10"],
            "target_chars": ["నామవాచకం", "సర్వనామం", "విశేషణం", "క్రియ"],
            "games": ["word_class_sorter"],
            "ap_scert_ref": "Class 3: తెలుగు తల్లి, మర్యాద చేద్దాం",
        },
        {
            "id": "LG-12",
            "grade": 3,
            "tier": 3,
            "tier_name": "Core Grammar & Sentences",
            "title_te": "వచనాలు, వ్యతిరేక పదాలు, విరామ చిహ్నాలు",
            "title_en": "Plurals (-లు), Opposites & Punctuation",
            "prereqs": ["LG-11"],
            "target_chars": ["పుస్తకాలు", "ఇళ్ళు", "పగలు×రాత్రి"],
            "games": ["crossword_l3", "punctuation_fixer"],
            "ap_scert_ref": "Class 3: మంచి బాలుడు, పొడుపు–విడుపు",
        },
        {
            "id": "LG-13",
            "grade": 3,
            "tier": 3,
            "tier_name": "Core Grammar & Sentences",
            "title_te": "వాక్య నిర్మాణం & గౌరవ వాచకాలు",
            "title_en": "SOV Word Order, Politeness & మనం vs మేము",
            "prereqs": ["LG-12"],
            "target_chars": ["నువ్వు", "మీరు", "మనం", "మేము"],
            "games": ["sentence_train"],
            "ap_scert_ref": "Class 3 Spoken & Formal Bridge",
        },
        {
            "id": "LG-14",
            "grade": 4,
            "tier": 3,
            "tier_name": "Core Grammar & Sentences",
            "title_te": "కాలాలు & క్రియా రూపాలు",
            "title_en": "Tenses (Past/Present/Future) & PNG Agreement",
            "prereqs": ["LG-11"],
            "target_chars": ["భూతకాలం", "వర్తమానకాలం", "భవిష్యత్ కాలం"],
            "games": ["verb_sandbox", "picture_word_l3"],
            "ap_scert_ref": "Class 4: గోపాల్ తెలివి, పరివర్తన, సత్యమహిమ",
        },
        {
            "id": "LG-15",
            "grade": 4,
            "tier": 3,
            "tier_name": "Core Grammar & Sentences",
            "title_te": "లింగాలు, నిషేధం & సహాయక క్రియలు",
            "title_en": "Gender Agreement, కాదు vs లేదు & Modals",
            "prereqs": ["LG-14"],
            "target_chars": ["కాదు", "లేదు", "వచ్చు", "ఆలి"],
            "games": ["error_buster", "sentence_train"],
            "ap_scert_ref": "Class 4: ముగ్గుల్లో సంక్రాంతి, బారిష్టర్ పార్వతీశం",
        },
        # Tier 4: Grades 5–6 — Structural Grammar & Word Mechanics
        {
            "id": "LG-16",
            "grade": 6,
            "tier": 4,
            "tier_name": "Structural Grammar",
            "title_te": "వర్ణోత్పత్తి & హల్లుల విభాగాలు",
            "title_en": "Phonology Classes (పరుషాలు, సరళాలు, స్థిరాలు)",
            "prereqs": ["LG-10"],
            "target_chars": ["పరుషాలు", "సరళాలు", "అనునాసికాలు", "ఊష్మాలు"],
            "games": ["sound_group_sorter"],
            "ap_scert_ref": "Class 6 Grammar Unit 1",
        },
        {
            "id": "LG-17",
            "grade": 5,
            "tier": 4,
            "tier_name": "Structural Grammar",
            "title_te": "విభక్తి ప్రత్యయాలు (8 Cases)",
            "title_en": "All 8 Vibhaktulu & Dative Subject",
            "prereqs": ["LG-13", "LG-15"],
            "target_chars": ["ని/ను", "తో", "కి/కు", "నుండి", "లో"],
            "games": ["vibhakti_snap", "crossword_l3"],
            "ap_scert_ref": "Class 5–6: ఏ దేశమేగినా, సాయం, విభక్తులు",
        },
        {
            "id": "LG-18",
            "grade": 6,
            "tier": 4,
            "tier_name": "Structural Grammar",
            "title_te": "తెలుగు సంధులు",
            "title_en": "Telugu Sandhis (ఉత్వ, ఇత్వ, అత్వ, యడాగమం)",
            "prereqs": ["LG-16"],
            "target_chars": ["ఉత్వసంధి", "ఇత్వసంధి", "అత్వసంధి", "యడాగమం"],
            "games": ["sandhi_ninja", "crossword_l4"],
            "ap_scert_ref": "Class 5–6 Grammar Unit 3",
        },
        {
            "id": "LG-19",
            "grade": 6,
            "tier": 4,
            "tier_name": "Structural Grammar",
            "title_te": "సంస్కృత సంధులు — 1",
            "title_en": "Sanskrit Sandhis (సవర్ణదీర్ఘ, గుణ సంధులు)",
            "prereqs": ["LG-18"],
            "target_chars": ["సవర్ణదీర్ఘ", "గుణసంధి"],
            "games": ["sandhi_ninja", "crossword_l4"],
            "ap_scert_ref": "Class 6 Grammar Unit 4",
        },
        {
            "id": "LG-20",
            "grade": 6,
            "tier": 4,
            "tier_name": "Structural Grammar",
            "title_te": "సమాసాలు — 1 & వాక్య రకాలు",
            "title_en": "Dvandva/Dvigu Samasalu & Sentence Types",
            "prereqs": ["LG-17"],
            "target_chars": ["ద్వంద్వ", "ద్విగు", "సామాన్య", "సంక్లిష్ట", "సంయుక్త"],
            "games": ["sentence_combiner", "crossword_l4"],
            "ap_scert_ref": "Class 6 Grammar Units 5–6",
        },
        # Tier 5: Grades 7–8 — Intermediate Syntax & Expression
        {
            "id": "LG-21",
            "grade": 7,
            "tier": 5,
            "tier_name": "Intermediate Syntax",
            "title_te": "ఉన్నత సంధులు",
            "title_en": "Advanced Sandhis (యణాదేశ, వృద్ధి, సరళాదేశ, త్రిక)",
            "prereqs": ["LG-19"],
            "target_chars": ["యణాదేశ", "వృద్ధి", "సరళాదేశ", "త్రిక"],
            "games": ["sandhi_ninja", "crossword_l4"],
            "ap_scert_ref": "Class 7–8: అక్షరం, మర్రిచెట్టు, అమ్మకోసం",
        },
        {
            "id": "LG-22",
            "grade": 7,
            "tier": 5,
            "tier_name": "Intermediate Syntax",
            "title_te": "సమాసాలు — 2",
            "title_en": "Tatpurusha, Karmadharaya & Bahuvrihi",
            "prereqs": ["LG-20"],
            "target_chars": ["తత్పురుష", "కర్మధారయ", "బహువ్రీహి"],
            "games": ["samasa_matcher", "crossword_l4"],
            "ap_scert_ref": "Class 7–8 Grammar",
        },
        {
            "id": "LG-23",
            "grade": 8,
            "tier": 5,
            "tier_name": "Intermediate Syntax",
            "title_te": "కర్తరి–కర్మణి & ప్రత్యక్ష–పరోక్ష వాక్యాలు",
            "title_en": "Active/Passive Voice & Reported Speech",
            "prereqs": ["LG-20"],
            "target_chars": ["కర్తరి", "కర్మణి", "ప్రత్యక్ష", "పరోక్ష"],
            "games": ["perspective_flipper"],
            "ap_scert_ref": "Class 8: ఇల్లు–ఆనందాల హరివిల్లు, భూదానం",
        },
        {
            "id": "LG-24",
            "grade": 8,
            "tier": 5,
            "tier_name": "Intermediate Syntax",
            "title_te": "ప్రకృతి–వికృతి, జాతీయాలు & సామెతలు",
            "title_en": "Prakriti–Vikriti, Idioms & Proverbs",
            "prereqs": ["LG-18"],
            "target_chars": ["ప్రకృతి–వికృతి", "జాతీయాలు", "సామెతలు"],
            "games": ["picture_word_l4", "crossword_l4"],
            "ap_scert_ref": "Class 7–8: మన విశిష్ట ఉత్సవాలు, అజంతా చిత్రాలు",
        },
        {
            "id": "LG-25",
            "grade": 8,
            "tier": 5,
            "tier_name": "Intermediate Syntax",
            "title_te": "లేఖలు, వ్యాసాలు & కరపత్రాలు",
            "title_en": "Letters, Essays & Formal Writing",
            "prereqs": ["LG-23"],
            "target_chars": ["లేఖ", "వ్యాసం", "కరపత్రం"],
            "games": ["ai_composition_studio"],
            "ap_scert_ref": "Class 7–8: ప్రియ మిత్రునికి, వ్యాసాలు",
        },
        # Tier 6: Grades 9–10 — Classical & Literary Mastery
        {
            "id": "LG-26",
            "grade": 9,
            "tier": 6,
            "tier_name": "Classical & Literary Mastery",
            "title_te": "ఛందస్సు మౌలికాంశాలు",
            "title_en": "Prosody Basics (లఘువు–గురువు, గణ విభజన)",
            "prereqs": ["LG-21"],
            "target_chars": ["లఘువు (I)", "గురువు (U)", "యమతారాజభానస"],
            "games": ["chandassu_rhythm_tap"],
            "ap_scert_ref": "Class 9: ధర్మబోధ, ఛందస్సు",
        },
        {
            "id": "LG-27",
            "grade": 9,
            "tier": 6,
            "tier_name": "Classical & Literary Mastery",
            "title_te": "పద్య ఛందస్సులు",
            "title_en": "Meters (ఉత్పలమాల, చంపకమాల, కందం, తేటగీతి)",
            "prereqs": ["LG-26"],
            "target_chars": ["ఉత్పలమాల", "చంపకమాల", "కందం", "తేటగీతి"],
            "games": ["chandassu_rhythm_tap", "crossword_l5"],
            "ap_scert_ref": "Class 9–10: పద్యభాగం & ఛందస్సు",
        },
        {
            "id": "LG-28",
            "grade": 10,
            "tier": 6,
            "tier_name": "Classical & Literary Mastery",
            "title_te": "అలంకారాలు",
            "title_en": "Figures of Speech (ఉపమ, రూపక, ఉత్ప్రేక్ష, అతిశయోక్తి)",
            "prereqs": ["LG-22"],
            "target_chars": ["ఉపమాలంకారం", "రూపకాలంకారం", "అతిశయోక్తి", "అనుప్రాస"],
            "games": ["alankaram_detective", "crossword_l5"],
            "ap_scert_ref": "Class 10 Grammar: అలంకారాలు",
        },
        {
            "id": "LG-29",
            "grade": 10,
            "tier": 6,
            "tier_name": "Classical & Literary Mastery",
            "title_te": "శతక మాధుర్యం & రామాయణం పఠనం",
            "title_en": "Classic Sataka Verses & Ramayana Reading",
            "prereqs": ["LG-24", "LG-27", "LG-28"],
            "target_chars": ["శతకం", "రామాయణం"],
            "games": ["crossword_l5", "verse_reciter"],
            "ap_scert_ref": "Class 10: శతక మాధుర్యం, రామాయణం (6 Kandas)",
        },
        {
            "id": "LG-30",
            "grade": 10,
            "tier": 6,
            "tier_name": "Classical & Literary Mastery",
            "title_te": "సంపూర్ణ తెలుగు ప్రావీణ్యం & ఉపన్యాస కళ",
            "title_en": "Complete Grade 10 Fluency & Oratory",
            "prereqs": ["LG-25", "LG-29"],
            "target_chars": ["ఉపన్యాస కళ", "కన్యాశుల్కం"],
            "games": ["grand_mastery_challenge"],
            "ap_scert_ref": "Class 10 Capstone: ఉపన్యాస కళ, కన్యాశుల్కం",
        },
    ]


def build_varnamala_and_gunintalu() -> dict:
    achulu = [
        {"char": "అ", "translit": "a", "ipa": "/a/", "length": "short", "example": "అమ్మ (amma - mother)", "chapter": 3},
        {"char": "ఆ", "translit": "ā", "ipa": "/aː/", "length": "long", "example": "ఆట (āṭa - play)", "chapter": 5},
        {"char": "ఇ", "translit": "i", "ipa": "/i/", "length": "short", "example": "ఇల్లు (illu - house)", "chapter": 6},
        {"char": "ఈ", "translit": "ī", "ipa": "/iː/", "length": "long", "example": "ఈగ (īga - fly)", "chapter": 6},
        {"char": "ఉ", "translit": "u", "ipa": "/u/", "length": "short", "example": "ఉడత (uḍata - squirrel)", "chapter": 2},
        {"char": "ఊ", "translit": "ū", "ipa": "/uː/", "length": "long", "example": "ఊయల (ūyala - swing)", "chapter": 4},
        {"char": "ఋ", "translit": "ṛ", "ipa": "/ru/", "length": "short", "example": "ఋషి (ṛṣi - sage)", "chapter": 8},
        {"char": "ఎ", "translit": "e", "ipa": "/e/", "length": "short", "example": "ఎలుక (eluka - mouse)", "chapter": 6},
        {"char": "ఏ", "translit": "ē", "ipa": "/eː/", "length": "long", "example": "ఏనుగు (ēnugu - elephant)", "chapter": 6},
        {"char": "ఐ", "translit": "ai", "ipa": "/aj/", "length": "diphthong", "example": "ఐదు (aidu - five)", "chapter": 6},
        {"char": "ఒ", "translit": "o", "ipa": "/o/", "length": "short", "example": "ఒంటె (oṇṭe - camel)", "chapter": 7},
        {"char": "ఓ", "translit": "ō", "ipa": "/oː/", "length": "long", "example": "ఓడ (ōḍa - ship)", "chapter": 7},
        {"char": "ఔ", "translit": "au", "ipa": "/aw/", "length": "diphthong", "example": "ఔషధం (auṣadhaṁ - medicine)", "chapter": 7},
        {"char": "అం", "translit": "aṁ", "ipa": "/am/", "length": "modifier", "example": "అందం (andaṁ - beauty)", "chapter": 2},
        {"char": "అః", "translit": "aḥ", "ipa": "/ah/", "length": "modifier", "example": "అంతఃపురం (antaḥpuraṁ)", "chapter": 8},
    ]

    hallulu_raw = [
        # (char, translit, varga, aspirated, retroflex, chapter, ottu_tier)
        ("క", "ka", "క-వర్గం (Velar)", False, False, 3, 3),
        ("ఖ", "kha", "క-వర్గం (Velar)", True, False, 7, 1),
        ("గ", "ga", "క-వర్గం (Velar)", False, False, 2, 1),
        ("ఘ", "gha", "క-వర్గం (Velar)", True, False, 7, 2),
        ("ఙ", "ṅa", "క-వర్గం (Velar)", False, False, 8, 1),
        ("చ", "ca", "చ-వర్గం (Palatal)", False, False, 4, 2),
        ("ఛ", "cha", "చ-వర్గం (Palatal)", True, False, 7, 2),
        ("జ", "ja", "చ-వర్గం (Palatal)", False, False, 5, 1),
        ("ఝ", "jha", "చ-వర్గం (Palatal)", True, False, 7, 2),
        ("ఞ", "ña", "చ-వర్గం (Palatal)", False, False, 8, 1),
        ("ట", "ṭa", "ట-వర్గం (Retroflex)", False, True, 5, 1),
        ("ఠ", "ṭha", "ట-వర్గం (Retroflex)", True, True, 8, 1),
        ("డ", "ḍa", "ట-వర్గం (Retroflex)", False, True, 1, 1),
        ("ఢ", "ḍha", "ట-వర్గం (Retroflex)", True, True, 8, 1),
        ("ణ", "ṇa", "ట-వర్గం (Retroflex)", False, True, 8, 1),
        ("త", "ta", "త-వర్గం (Dental)", False, False, 2, 3),
        ("థ", "tha", "త-వర్గం (Dental)", True, False, 8, 2),
        ("ద", "da", "త-వర్గం (Dental)", False, False, 5, 2),
        ("ధ", "dha", "త-వర్గం (Dental)", True, False, 8, 2),
        ("న", "na", "త-వర్గం (Dental)", False, False, 1, 3),
        ("ప", "pa", "ప-వర్గం (Labial)", False, False, 1, 2),
        ("ఫ", "pha", "ప-వర్గం (Labial)", True, False, 8, 2),
        ("బ", "ba", "ప-వర్గం (Labial)", False, False, 3, 1),
        ("భ", "bha", "ప-వర్గం (Labial)", True, False, 8, 2),
        ("మ", "ma", "ప-వర్గం (Labial)", False, False, 4, 3),
        ("య", "ya", "అంతస్థాలు (Approximants)", False, False, 4, 3),
        ("ర", "ra", "అంతస్థాలు (Approximants)", False, False, 3, 3),
        ("ల", "la", "అంతస్థాలు (Approximants)", False, False, 3, 3),
        ("వ", "va", "అంతస్థాలు (Approximants)", False, False, 1, 3),
        ("శ", "śa", "ఊష్మాలు (Sibilants)", False, False, 8, 2),
        ("ష", "ṣa", "ఊష్మాలు (Sibilants)", False, True, 8, 2),
        ("స", "sa", "ఊష్మాలు (Sibilants)", False, False, 1, 2),
        ("హ", "ha", "ఊష్మాలు (Sibilants)", False, False, 8, 2),
        ("ళ", "ḷa", "అదనపు (Additional)", False, True, 8, 1),
        ("క్ష", "kṣa", "అదనపు (Additional)", False, False, 8, 2),
        ("ఱ", "ṟa", "అదనపు (Additional)", False, False, 8, 1),
    ]

    hallulu = []
    for ch, tr, varga, asp, retro, chap, ottu_tier in hallulu_raw:
        hallulu.append(
            {
                "char": ch,
                "translit": tr,
                "varga": varga,
                "aspirated": asp,
                "retroflex": retro,
                "chapter": chap,
                "ottu_tier": ottu_tier,
                "dvitva_example": ch + "\u0C4D" + ch if len(ch) == 1 else ch,
                "gunintam": build_gunintam_row(ch, tr),
            }
        )

    padabandham_lessons = [
        {
            "id": "pb_1",
            "chapter": 1,
            "lesson_te": "పడవ",
            "lesson_en": "Boat",
            "boxes": ["ప", "డ", "వ"],
            "combos": [
                {"indices": [1, 2, 3], "word": "పడవ", "translit": "paḍava", "meaning": "Boat"},
                {"indices": [3, 2], "word": "వడ", "translit": "vaḍa", "meaning": "Savory fritter"},
            ],
        },
        {
            "id": "pb_2",
            "chapter": 1,
            "lesson_te": "చందమామ రావె",
            "lesson_en": "Come, Moon",
            "boxes": ["ప", "డ", "వ", "న", "స"],
            "combos": [
                {"indices": [1, 4, 5], "word": "పనస", "translit": "panasa", "meaning": "Jackfruit"},
                {"indices": [3, 5], "word": "వస", "translit": "vasa", "meaning": "Sweet flag herb"},
                {"indices": [4, 2], "word": "నడ", "translit": "naḍa", "meaning": "Walk (root)"},
            ],
        },
        {
            "id": "pb_3",
            "chapter": 3,
            "lesson_te": "తకధిమితోం & అరక",
            "lesson_en": "Rhythm & Plough",
            "boxes": ["త", "బ", "ల", "అ", "ర", "క"],
            "combos": [
                {"indices": [1, 2, 3], "word": "తబల", "translit": "tabala", "meaning": "Tabla drum"},
                {"indices": [1, 3], "word": "తల", "translit": "tala", "meaning": "Head"},
                {"indices": [4, 5, 6], "word": "అరక", "translit": "araka", "meaning": "Plough"},
                {"indices": [6, 5, 6, 5], "word": "కరకర", "translit": "karakara", "meaning": "Crunchy sound"},
            ],
        },
    ]

    return {
        "achulu": achulu,
        "hallulu": hallulu,
        "gunintam_signs": [
            {
                "id": g.id,
                "vowel": g.vowel,
                "sign": g.sign,
                "name_te": g.name_te,
                "name_en": g.name_en,
                "translit": g.translit,
            }
            for g in GUNINTAM_SIGNS
        ],
        "padabandham_lessons": padabandham_lessons,
    }


def build_crosswords() -> List[dict]:
    """Generate 5 verified Telugu Akshara crosswords spanning Grades 1–10."""
    puzzles = [
        generate_crossword(
            puzzle_id="cw_l1_padava",
            title_te="సరళ పదకేళి — 1 (పడవ & అరక)",
            title_en="Level 1: Simple Words (No Gunintalu)",
            level=1,
            grade_range="Grade 1",
            node_id="LG-02",
            entries=[
                CrosswordEntry("పడవ", "Floats on water", "నీటి మీద నడిచేది", "3 letters: ప-డ-వ", "⛵", "paḍava"),
                CrosswordEntry("పనస", "Big spiky tropical fruit", "పెద్ద పండు", "Starts with ప", "🍈", "panasa"),
                CrosswordEntry("పలక", "Writing slate for school", "అక్షరాలు రాసేది", "Connects ప, ల, క", "📝", "palaka"),
                CrosswordEntry("నడక", "Walking step by step", "కాళ్ళతో చేసే పని", "Starts with న", "🚶", "naḍaka"),
                CrosswordEntry("అరక", "Farmer's plough", "రైతు పొలం దున్నే పనిముట్టు", "Ends with క", "🚜", "araka"),
                CrosswordEntry("వడ", "Crispy South Indian snack", "రుచికరమైన తిండి", "2 letters: వ-డ", "🍩", "vaḍa"),
                CrosswordEntry("తల", "Top part of the body", "శరీరం పై భాగం", "2 letters: త-ల", "🗣️", "tala"),
                CrosswordEntry("తబల", "Classical hand drum", "సంగీత వాయిద్యం", "Starts with త", "🥁", "tabala"),
            ],
        ),
        generate_crossword(
            puzzle_id="cw_l2_gunintalu",
            title_te="గుణింతాలు & ఒత్తుల పదకేళి — 2",
            title_en="Level 2: Gunintalu & Ottulu",
            level=2,
            grade_range="Grade 2",
            node_id="LG-09",
            entries=[
                CrosswordEntry("పాట", "A melodious song", "వినడానికి ఇంపైనది", "Uses దీర్ఘం (ా)", "🎵", "pāṭa"),
                CrosswordEntry("పాప", "Little baby", "చిన్న పిల్ల", "Starts with పా", "👶", "pāpa"),
                CrosswordEntry("పూట", "Time of day / mealtime", "రోజులోని భాగం", "Ends with ట", "🌤️", "pūṭa"),
                CrosswordEntry("పూలు", "Blossoms in a garden", "తోటలో విరిసేవి", "Starts with పూ", "🌸", "pūlu"),
                CrosswordEntry("పాలు", "White healthy drink", "ఆవు ఇచ్చేది", "Ends with లు", "🥛", "pālu"),
                CrosswordEntry("ఆట", "Fun game to play", "పిల్లలు ఆడేది", "Ends with ట", "⚽", "āṭa"),
                CrosswordEntry("తోట", "Garden full of plants", "మొక్కలు ఉండే చోటు", "Uses ఓత్వం (ో)", "🌳", "tōṭa"),
            ],
        ),
        generate_crossword(
            puzzle_id="cw_l3_grammar",
            title_te="వ్యాకరణ పదకేళి — 3",
            title_en="Level 3: Plurals, Opposites & Grammar",
            level=3,
            grade_range="Grades 3–5",
            node_id="LG-12",
            entries=[
                CrosswordEntry("తెలుగు", "Our sweet language ('Italian of the East')", "మన మాతృభాష", "3 syllables", "📖", "telugu"),
                CrosswordEntry("తెలుపు", "Color white (adjective / విశేషణం)", "నలుపుకు వ్యతిరేక రంగు", "Starts with తె", "⚪", "telupu"),
                CrosswordEntry("వెలుగు", "Light — opposite of చీకటి (darkness)", "చీకటికి వ్యతిరేక పదం", "Ends with గు", "💡", "velugu"),
                CrosswordEntry("గురువు", "Teacher / Mentor", "విద్య నేర్పేవారు", "Starts with గు", "👩‍🏫", "guruvu"),
                CrosswordEntry("పగలు", "Opposite of రాత్రి (night)", "రాత్రికి వ్యతిరేక పదం", "Ends with లు", "☀️", "pagalu"),
                CrosswordEntry("పుస్తకాలు", "Plural of పుస్తకం (book)", "పుస్తకం — బహువచనం", "Ends with లు", "📚", "pustakālu"),
                CrosswordEntry("బాలుడు", "Young boy (masculine noun)", "చిన్న పిల్లవాడు", "Middle syllable లు", "👦", "bāluḍu"),
                CrosswordEntry("బాలిక", "Young girl (feminine noun)", "చిన్న పిల్ల", "Starts with బా", "👧", "bālika"),
            ],
        ),
        generate_crossword(
            puzzle_id="cw_l4_sandhi_samasa",
            title_te="సంధి & సమాస పదకేళి — 4",
            title_en="Level 4: Sandhi & Samasa Mastery",
            level=4,
            grade_range="Grades 6–8",
            node_id="LG-19",
            entries=[
                CrosswordEntry("పరమాత్మ", "సవర్ణదీర్ఘ సంధి: పరమ + ఆత్మ", "పరమ + ఆత్మ = ?", "అ + ఆ = ఆ", "✨", "paramātma"),
                CrosswordEntry("మహాత్మ", "Great soul: మహా + ఆత్మ", "మహా + ఆత్మ = ?", "Ends with త్మ", "🕊️", "mahātma"),
                CrosswordEntry("మహర్షి", "గుణ సంధి: మహా + ఋషి", "మహా + ఋషి = ?", "ఆ + ఋ = అర్", "🧘", "maharṣi"),
                CrosswordEntry("రామయ్య", "అత్వ సంధి: రామ + అయ్య", "రామ + అయ్య = ?", "Starts with రా", "🙏", "rāmayya"),
                CrosswordEntry("రాజేంద్రుడు", "గుణ సంధి: రాజ + ఇంద్రుడు", "రాజ + ఇంద్రుడు = ?", "అ + ఇ = ఏ", "👑", "rājēndruḍu"),
                CrosswordEntry("నవరసాలు", "ద్విగు సమాసం: నవ (9) సంఖ్య గల రసాలు", "తొమ్మిది రసాలు", "Middle syllable ర", "🎭", "navarasālu"),
                CrosswordEntry("కష్టసుఖాలు", "ద్వంద్వ సమాసం: కష్టమును సుఖమును", "కష్టము మరియు సుఖము", "Ends with లు", "⚖️", "kaṣṭasukhālu"),
            ],
        ),
        generate_crossword(
            puzzle_id="cw_l5_literary",
            title_te="సాహిత్య & ఛందస్సు పదకేళి — 5",
            title_en="Level 5: Chandassu, Alankaralu & Epics",
            level=5,
            grade_range="Grades 9–10",
            node_id="LG-29",
            entries=[
                CrosswordEntry("చంపకమాల", "Famous 21-syllable Telugu Vritta meter (న-జ-భ-జ-జ-జ-ర)", "21 అక్షరాల వృత్త పద్యం", "Ends with మాల", "📜", "campakamāla"),
                CrosswordEntry("ఉత్పలమాల", "Famous 20-syllable Telugu Vritta meter (భ-ర-న-భ-భ-ర-వ)", "20 అక్షరాల వృత్త పద్యం", "Starts with ఉ", "🪷", "utpalamāla"),
                CrosswordEntry("ఉపమ", "Simile figure of speech (పోలిక)", "అందమైన పోలిక చెప్పే అలంకారం", "Starts with ఉ", "🪞", "upama"),
                CrosswordEntry("రామాయణం", "Epic studied in Grade 10 Upavachakam", "ఆదికవి వాల్మీకి మహాకావ్యం", "Contains మా", "🏹", "rāmāyaṇaṁ"),
                CrosswordEntry("రూపకం", "Metaphor figure of speech (అభేదం)", "ఉపమేయ ఉపమానాలకు అభేదం", "Contains ప", "🎭", "rūpakaṁ"),
                CrosswordEntry("శతకం", "Collection of 100 moral verses (e.g. సుమతి, వేమన)", "వంద పద్యాల సమాహారం", "Ends with కం", "📖", "śatakaṁ"),
            ],
        ),
    ]
    return puzzles


def build_picture_words() -> List[dict]:
    """4-mode Picture-to-Word matching decks including Minimal-Pair traps."""
    return [
        # Mode 1: Visual Anchor Match (Grade 1)
        {"id": "pw_1", "mode": 1, "grade": 1, "node_id": "LG-01", "word": "పడవ", "translit": "paḍava", "meaning": "Boat", "emoji": "⛵", "trap_words": ["వడ", "పనస"]},
        {"id": "pw_2", "mode": 1, "grade": 1, "node_id": "LG-01", "word": "పనస", "translit": "panasa", "meaning": "Jackfruit", "emoji": "🍈", "trap_words": ["పడవ", "వస"]},
        {"id": "pw_3", "mode": 1, "grade": 1, "node_id": "LG-01", "word": "వడ", "translit": "vaḍa", "meaning": "Vada (Fritter)", "emoji": "🍩", "trap_words": ["పడవ", "జడ"]},
        {"id": "pw_4", "mode": 1, "grade": 1, "node_id": "LG-02", "word": "ఉడత", "translit": "uḍata", "meaning": "Squirrel", "emoji": "🐿️", "trap_words": ["తల", "గంప"]},
        {"id": "pw_5", "mode": 1, "grade": 1, "node_id": "LG-02", "word": "తబల", "translit": "tabala", "meaning": "Tabla Drum", "emoji": "🥁", "trap_words": ["తల", "అరక"]},
        {"id": "pw_6", "mode": 1, "grade": 1, "node_id": "LG-03", "word": "ఇల్లు", "translit": "illu", "meaning": "House", "emoji": "🏠", "trap_words": ["ఈగ", "ఎలుక"]},
        {"id": "pw_7", "mode": 1, "grade": 1, "node_id": "LG-03", "word": "ఎలుక", "translit": "eluka", "meaning": "Mouse", "emoji": "🐭", "trap_words": ["ఇల్లు", "చిలక"]},
        {"id": "pw_8", "mode": 1, "grade": 2, "node_id": "LG-07", "word": "వాన", "translit": "vāna", "meaning": "Rain", "emoji": "🌧️", "trap_words": ["వనం", "పాట"]},
        {"id": "pw_9", "mode": 1, "grade": 2, "node_id": "LG-07", "word": "చిలక", "translit": "cilaka", "meaning": "Parrot", "emoji": "🦜", "trap_words": ["పలక", "ఎలుక"]},
        {"id": "pw_10", "mode": 1, "grade": 2, "node_id": "LG-07", "word": "కోతి", "translit": "kōti", "meaning": "Monkey", "emoji": "🐒", "trap_words": ["కాకి", "పూలు"]},
        # Mode 2: Minimal-Pair Picture Traps (Vowel length & Ottu precision)
        {"id": "pw_mp_1", "mode": 2, "grade": 2, "node_id": "LG-08", "word": "కల", "translit": "kala", "meaning": "Dream (short a)", "emoji": "💭", "trap_words": ["కాలం", "కళ్ళు"]},
        {"id": "pw_mp_2", "mode": 2, "grade": 2, "node_id": "LG-08", "word": "కాలం", "translit": "kālaṁ", "meaning": "Time (long ā)", "emoji": "⏳", "trap_words": ["కల", "కలం"]},
        {"id": "pw_mp_3", "mode": 2, "grade": 2, "node_id": "LG-09", "word": "కప్ప", "translit": "kappa", "meaning": "Frog", "emoji": "🐸", "trap_words": ["కప్పు", "కలప"]},
        {"id": "pw_mp_4", "mode": 2, "grade": 2, "node_id": "LG-09", "word": "కప్పు", "translit": "kappu", "meaning": "Cup", "emoji": "☕", "trap_words": ["కప్ప", "పప్పు"]},
        {"id": "pw_mp_5", "mode": 2, "grade": 2, "node_id": "LG-08", "word": "మల", "translit": "mala", "meaning": "Mountain", "emoji": "⛰️", "trap_words": ["మాల", "కల"]},
        {"id": "pw_mp_6", "mode": 2, "grade": 2, "node_id": "LG-08", "word": "మాల", "translit": "māla", "meaning": "Garland", "emoji": "💐", "trap_words": ["మల", "పాల"]},
        # Mode 3: Action & Tense Scene Match (Grades 3–5)
        {"id": "pw_act_1", "mode": 3, "grade": 4, "node_id": "LG-14", "word": "అతడు పరుగెత్తుతున్నాడు", "translit": "ataḍu parugettutunnāḍu", "meaning": "He is running (Present)", "emoji": "🏃‍♂️", "trap_words": ["ఆమె పరుగెత్తింది", "అతడు పరుగెత్తాడు"]},
        {"id": "pw_act_2", "mode": 3, "grade": 4, "node_id": "LG-14", "word": "ఆమె పుస్తకం చదివింది", "translit": "āme pustakaṁ cadivindi", "meaning": "She read a book (Past)", "emoji": "👩‍🎓📖", "trap_words": ["అతడు పుస్తకం చదువుతున్నాడు", "ఆమె పాడుతుంది"]},
        # Mode 4: Idiom Scene Match (Grades 6–10)
        {"id": "pw_idm_1", "mode": 4, "grade": 8, "node_id": "LG-24", "word": "అగ్నికి ఆజ్యం పోసినట్లు", "translit": "agniki ājyaṁ pōsinaṭlu", "meaning": "Adding fuel to the fire", "emoji": "🔥🛢️", "trap_words": ["చెవిలో ఇల్లు కట్టుకొని", "కళ్ళకు కట్టినట్లు"]},
    ]


def build_assessments() -> List[dict]:
    """4-Skill Node Gate Test packs covering Pronunciation, Reading, Listening, Matching."""
    return [
        {
            "id": "test_lg01",
            "node_id": "LG-01",
            "title_te": "మొదటి అక్షరాలు — చతుర్విధ పరీక్ష",
            "title_en": "LG-01 Mastery Test (4 Skills)",
            "pass_overall": 80,
            "min_skill": 65,
            "pronunciation": [
                {"prompt_te": "పడవ", "translit": "paḍava", "meaning": "Boat", "focus": "Retroflex డ vs clear ప/వ"},
                {"prompt_te": "పనస", "translit": "panasa", "meaning": "Jackfruit", "focus": "Clear dental న & స"},
                {"prompt_te": "వడ", "translit": "vaḍa", "meaning": "Vada", "focus": "Short vowels without lengthening"},
            ],
            "reading": [
                {"prompt_te": "పడవ", "question": "What does this word mean?", "options": ["Boat", "Jackfruit", "House", "Tree"], "answer": "Boat"},
                {"prompt_te": "పనస", "question": "Pick the correct transliteration:", "options": ["paḍava", "panasa", "vaḍa", "tala"], "answer": "panasa"},
                {"prompt_te": "వడ", "question": "Which letters build this word?", "options": ["వ + డ", "ప + డ", "న + స", "ప + న"], "answer": "వ + డ"},
            ],
            "listening": [
                {"audio_text": "పడవ", "translit": "paḍava", "question": "Listen and tap the matching Telugu word:", "options": ["పడవ", "పనస", "వడ", "వస"], "answer": "పడవ"},
                {"audio_text": "పనస", "translit": "panasa", "question": "Listen and tap the matching Telugu word:", "options": ["వడ", "నడ", "పనస", "పడవ"], "answer": "పనస"},
                {"audio_text": "న", "translit": "na", "question": "Listen and tap the letter you hear:", "options": ["ప", "డ", "వ", "న"], "answer": "న"},
            ],
            "matching": [
                {"left": "⛵ Boat", "right": "పడవ"},
                {"left": "🍈 Jackfruit", "right": "పనస"},
                {"left": "🍩 Vada", "right": "వడ"},
                {"left": "🔊 na", "right": "న"},
            ],
        },
        {
            "id": "test_lg07",
            "node_id": "LG-07",
            "title_te": "గుణింతాలు — చతుర్విధ పరీక్ష",
            "title_en": "LG-07 Gunintalu Test (4 Skills)",
            "pass_overall": 80,
            "min_skill": 65,
            "pronunciation": [
                {"prompt_te": "వాన", "translit": "vāna", "meaning": "Rain", "focus": "Long vowel వా (ā) vs short న (a)"},
                {"prompt_te": "చిలక", "translit": "cilaka", "meaning": "Parrot", "focus": "Short గుడి (ి) on చ"},
                {"prompt_te": "పూలు", "translit": "pūlu", "meaning": "Flowers", "focus": "Long కొమ్ము దీర్ఘం (ూ) on ప"},
            ],
            "reading": [
                {"prompt_te": "చిలక", "question": "What does చిలక mean?", "options": ["Parrot", "Monkey", "Rain", "Flower"], "answer": "Parrot"},
                {"prompt_te": "కోతి", "question": "Which vowel sign is on క?", "options": ["ఓత్వం (ో)", "గుడి (ి)", "దీర్ఘం (ా)", "కొమ్ము (ు)"], "answer": "ఓత్వం (ో)"},
            ],
            "listening": [
                {"audio_text": "వాన", "translit": "vāna", "question": "Tap the word you hear:", "options": ["వనం", "వాన", "పాన", "నవ"], "answer": "వాన"},
                {"audio_text": "పూలు", "translit": "pūlu", "question": "Tap the word you hear:", "options": ["పులి", "పూలు", "పాలు", "పలక"], "answer": "పూలు"},
            ],
            "matching": [
                {"left": "🌧️ Rain", "right": "వాన"},
                {"left": "🦜 Parrot", "right": "చిలక"},
                {"left": "🐒 Monkey", "right": "కోతి"},
                {"left": "🌸 Flowers", "right": "పూలు"},
            ],
        },
        {
            "id": "test_lg19",
            "node_id": "LG-19",
            "title_te": "సంధులు & సమాసాలు — చతుర్విధ పరీక్ష",
            "title_en": "LG-19 Sandhi Mastery Test (4 Skills)",
            "pass_overall": 80,
            "min_skill": 65,
            "pronunciation": [
                {"prompt_te": "రాజేంద్రుడు", "translit": "rājēndruḍu", "meaning": "King of kings", "focus": "Clear long ఏ and cluster ంద్రు"},
                {"prompt_te": "మహర్షి", "translit": "maharṣi", "meaning": "Great sage", "focus": "Aspirated హ + retroflex ర్షి"},
            ],
            "reading": [
                {"prompt_te": "పరమ + ఆత్మ", "question": "Combine using సవర్ణదీర్ఘ సంధి:", "options": ["పరమాత్మ", "పరమేత్మ", "పరమత్మ", "పరమోత్మ"], "answer": "పరమాత్మ"},
                {"prompt_te": "మహా + ఋషి", "question": "Which Sandhi forms మహర్షి?", "options": ["గుణ సంధి", "సవర్ణదీర్ఘ సంధి", "ఉత్వ సంధి", "ఇత్వ సంధి"], "answer": "గుణ సంధి"},
            ],
            "listening": [
                {"audio_text": "పరమాత్మ", "translit": "paramātma", "question": "Identify the Sandhi type of the word you hear:", "options": ["సవర్ణదీర్ఘ సంధి", "గుణ సంధి", "అత్వ సంధి", "ఉత్వ సంధి"], "answer": "సవర్ణదీర్ఘ సంధి"},
            ],
            "matching": [
                {"left": "పరమ + ఆత్మ", "right": "పరమాత్మ"},
                {"left": "రాజ + ఇంద్రుడు", "right": "రాజేంద్రుడు"},
                {"left": "మహా + ఋషి", "right": "మహర్షి"},
                {"left": "మేన + అత్త", "right": "మేనత్త"},
            ],
        },
    ]


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    datasets: Dict[str, object] = {
        "learning_graph.json": build_learning_graph(),
        "varnamala_and_gunintalu.json": build_varnamala_and_gunintalu(),
        "crosswords.json": build_crosswords(),
        "picture_words.json": build_picture_words(),
        "assessments.json": build_assessments(),
        "grammar_labs.json": build_grammar_labs(),
    }

    for filename, payload in datasets.items():
        path = OUTPUT_DIR / filename
        path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"Wrote {path} ({path.stat().st_size:,} bytes)")


if __name__ == "__main__":
    main()
