"""Extract all 162 illustrated picture-word cards from Class 1 Telugu Textbook (pp. 10–92).

Covers the entire AP SCERT Class 1 Telugu Thota textbook:
  - Pages 10–19: 95 Varnamala picture-word cards (అ–క్ష)
  - Pages 24–80: 34 Lesson vocabulary picture-word cards (పడవ, పరుపు, పటం, నక్క, సపోట, గంప, ...)
  - Pages 91–92: 17 Gunintalu picture-word cards (కడవ, కాకర, విమానం, చీమ, నెమలి, ...)
  - Pages 25–85: 16 Wordless "పేరు రాయండి" (Name the Picture) illustrations

Every cropped illustration shows ONLY the artwork (never the Telugu label),
compressed as lightweight WebP assets for the offline Match Picture-to-Word quiz.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import pymupdf
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
IMG_OUT_DIR = ROOT / "app" / "assets" / "textbook_pictures"
JSON_OUT_PATH = ROOT / "app" / "assets" / "curriculum" / "textbook_picture_quiz.json"

DEFAULT_PDF = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
    "471c0d6a-c4d4-4a4b-be11-64c44b6524a3/scratch/1_Telugu_Textbook.pdf"
)

# ---------------------------------------------------------------------------
# 1. Pages 10–19: 95 Varnamala Picture-Word Cards (అ–క్ష)
# Each tuple: (tb_page, letter, section, word, translit, meaning)
# ---------------------------------------------------------------------------
VARNAMALA_CARDS: List[Tuple[int, str, str, str, str, str]] = [
    # Page 10 — అ, ఆ, ఇ, ఈ
    (10, "అ", "అచ్చులు (Vowels)", "అమ్మ", "amma", "Mother"),
    (10, "అ", "అచ్చులు (Vowels)", "అరటి", "araṭi", "Banana"),
    (10, "ఆ", "అచ్చులు (Vowels)", "ఆవు", "āvu", "Cow"),
    (10, "ఆ", "అచ్చులు (Vowels)", "ఆకు", "āku", "Leaf"),
    (10, "ఇ", "అచ్చులు (Vowels)", "ఇల్లు", "illu", "House"),
    (10, "ఇ", "అచ్చులు (Vowels)", "ఇటుక", "iṭuka", "Brick"),
    (10, "ఈ", "అచ్చులు (Vowels)", "ఈల", "īla", "Whistle"),
    (10, "ఈ", "అచ్చులు (Vowels)", "ఈగ", "īga", "Housefly"),
    # Page 11 — ఉ, ఊ, ఋ, ఎ, ఏ
    (11, "ఉ", "అచ్చులు (Vowels)", "ఉడత", "uḍata", "Squirrel"),
    (11, "ఉ", "అచ్చులు (Vowels)", "ఉట్టి", "uṭṭi", "Hanging pot sling"),
    (11, "ఊ", "అచ్చులు (Vowels)", "ఊయల", "ūyala", "Cradle / Swing"),
    (11, "ఊ", "అచ్చులు (Vowels)", "ఊడ", "ūḍa", "Banyan aerial root"),
    (11, "ఋ", "అచ్చులు (Vowels)", "ఋషి", "ṛṣi", "Sage"),
    (11, "ఋ", "అచ్చులు (Vowels)", "ఋక్షం", "ṛkṣaṁ", "Bear"),
    (11, "ఎ", "అచ్చులు (Vowels)", "ఎలుక", "eluka", "Mouse"),
    (11, "ఎ", "అచ్చులు (Vowels)", "ఎద్దు", "eddu", "Ox / Bull"),
    (11, "ఏ", "అచ్చులు (Vowels)", "ఏనుగు", "ēnugu", "Elephant"),
    (11, "ఏ", "అచ్చులు (Vowels)", "ఏతం", "ētaṁ", "Water-lifting lever"),
    # Page 12 — ఐ, ఒ, ఓ, ఔ, అం, అః
    (12, "ఐ", "అచ్చులు (Vowels)", "ఐరావతం", "airāvataṁ", "Royal white elephant"),
    (12, "ఐ", "అచ్చులు (Vowels)", "ఐరేని", "airēni", "Ceremonial painted pot"),
    (12, "ఒ", "అచ్చులు (Vowels)", "ఒంటె", "oṇṭe", "Camel"),
    (12, "ఒ", "అచ్చులు (Vowels)", "ఒడ్డాణం", "oḍḍāṇaṁ", "Waist belt ornament"),
    (12, "ఓ", "అచ్చులు (Vowels)", "ఓడ", "ōḍa", "Ship"),
    (12, "ఓ", "అచ్చులు (Vowels)", "ఓదనం", "ōdanaṁ", "Cooked rice"),
    (12, "ఔ", "అచ్చులు (Vowels)", "ఔషధం", "auṣadhaṁ", "Medicine"),
    (12, "ఔ", "అచ్చులు (Vowels)", "ఔటు", "auṭu", "Firecracker"),
    (12, "అం", "అచ్చులు (Vowels)", "అంగడి", "aṅgaḍi", "Market / Shop"),
    (12, "అం", "అచ్చులు (Vowels)", "అందెలు", "andelu", "Anklets"),
    (12, "అః", "అచ్చులు (Vowels)", "అంతఃపురం", "antaḥpuraṁ", "Royal palace"),
    # Page 13 — క, ఖ, గ, ఘ
    (13, "క", "క–ఝ (Velar & Palatal)", "కన్ను", "kannu", "Eye"),
    (13, "క", "క–ఝ (Velar & Palatal)", "కప్ప", "kappa", "Frog"),
    (13, "ఖ", "క–ఝ (Velar & Palatal)", "ఖర్జూరం", "kharjūraṁ", "Dates"),
    (13, "ఖ", "క–ఝ (Velar & Palatal)", "ఖరం", "kharaṁ", "Donkey"),
    (13, "గ", "క–ఝ (Velar & Palatal)", "గరిటె", "gariṭe", "Ladle"),
    (13, "గ", "క–ఝ (Velar & Palatal)", "గడియారం", "gaḍiyāraṁ", "Clock"),
    (13, "ఘ", "క–ఝ (Velar & Palatal)", "ఘంటిక", "ghaṇṭika", "Bell"),
    (13, "ఘ", "క–ఝ (Velar & Palatal)", "ఘటం", "ghaṭaṁ", "Clay pot"),
    # Page 14 — చ, ఛ, జ, ఝ
    (14, "చ", "క–ఝ (Velar & Palatal)", "చక్రం", "cakraṁ", "Wheel"),
    (14, "చ", "క–ఝ (Velar & Palatal)", "చందమామ", "candamāma", "Moon"),
    (14, "ఛ", "క–ఝ (Velar & Palatal)", "ఛత్రం", "chatraṁ", "Umbrella"),
    (14, "ఛ", "క–ఝ (Velar & Palatal)", "పింఛం", "piñchaṁ", "Peacock feather"),
    (14, "జ", "క–ఝ (Velar & Palatal)", "జడ", "jaḍa", "Hair braid"),
    (14, "జ", "క–ఝ (Velar & Palatal)", "జల్లెడ", "jalleḍa", "Sieve"),
    (14, "ఝ", "క–ఝ (Velar & Palatal)", "ఝరి", "jhari", "Stream / River"),
    (14, "ఝ", "క–ఝ (Velar & Palatal)", "ఝషం", "jhaṣaṁ", "Fish"),
    # Page 15 — ట, ఠ, డ, ఢ, ణ
    (15, "ట", "ట–న (Retroflex & Dental)", "టమాట", "ṭamāṭa", "Tomato"),
    (15, "ట", "ట–న (Retroflex & Dental)", "పీట", "pīṭa", "Wooden plank seat"),
    (15, "ఠ", "ట–న (Retroflex & Dental)", "పాఠశాల", "pāṭhaśāla", "School"),
    (15, "ఠ", "ట–న (Retroflex & Dental)", "కంఠం", "kaṇṭhaṁ", "Neck / Throat"),
    (15, "డ", "ట–న (Retroflex & Dental)", "డబ్బా", "ḍabbā", "Tin / Box"),
    (15, "డ", "ట–న (Retroflex & Dental)", "డప్పు", "ḍappu", "Folk frame drum"),
    (15, "ఢ", "ట–న (Retroflex & Dental)", "ఢంక", "ḍhaṅka", "Kettle drum"),
    (15, "ఢ", "ట–న (Retroflex & Dental)", "ఢమరుకం", "ḍhamarukaṁ", "Hourglass drum"),
    (15, "ణ", "ట–న (Retroflex & Dental)", "బాణం", "bāṇaṁ", "Arrow"),
    (15, "ణ", "ట–న (Retroflex & Dental)", "వీణ", "vīṇa", "Veena"),
    # Page 16 — త, థ, ద, ధ, న
    (16, "త", "ట–న (Retroflex & Dental)", "తలుపు", "talupu", "Door"),
    (16, "త", "ట–న (Retroflex & Dental)", "తబల", "tabala", "Tabla drum"),
    (16, "థ", "ట–న (Retroflex & Dental)", "గ్రంథం", "granthaṁ", "Book / Scripture"),
    (16, "థ", "ట–న (Retroflex & Dental)", "రథం", "rathaṁ", "Chariot"),
    (16, "ద", "ట–న (Retroflex & Dental)", "దండ", "daṇḍa", "Flower garland"),
    (16, "ద", "ట–న (Retroflex & Dental)", "దంతం", "dantaṁ", "Tusk / Tooth"),
    (16, "ధ", "ట–న (Retroflex & Dental)", "ధనం", "dhanaṁ", "Money / Wealth"),
    (16, "ధ", "ట–న (Retroflex & Dental)", "ధనియాలు", "dhaniyālu", "Coriander seeds"),
    (16, "న", "ట–న (Retroflex & Dental)", "నత్త", "natta", "Snail"),
    (16, "న", "ట–న (Retroflex & Dental)", "నంది", "nandi", "Sacred bull (Nandi)"),
    # Page 17 — ప, ఫ, బ, భ, మ
    (17, "ప", "ప–క్ష (Labial & Final)", "పలక", "palaka", "Writing slate"),
    (17, "ప", "ప–క్ష (Labial & Final)", "పనస", "panasa", "Jackfruit"),
    (17, "ఫ", "ప–క్ష (Labial & Final)", "ఫలం", "phalaṁ", "Custard apple / Fruit"),
    (17, "ఫ", "ప–క్ష (Labial & Final)", "ఫలకం", "phalakaṁ", "Signboard / Plaque"),
    (17, "బ", "ప–క్ష (Labial & Final)", "బంతి", "banti", "Ball"),
    (17, "బ", "ప–క్ష (Labial & Final)", "బండి", "baṇḍi", "Bullock cart"),
    (17, "భ", "ప–క్ష (Labial & Final)", "భజన", "bhajana", "Devotional singing"),
    (17, "భ", "ప–క్ష (Labial & Final)", "భరిణె", "bhariṇe", "Ornamental casket"),
    (17, "మ", "ప–క్ష (Labial & Final)", "మంచం", "mañcaṁ", "Cot / Bed"),
    (17, "మ", "ప–క్ష (Labial & Final)", "మందారం", "mandāraṁ", "Hibiscus flower"),
    # Page 18 — య, ర, ల, వ, శ
    (18, "య", "ప–క్ష (Labial & Final)", "యతి", "yati", "Ascetic / Monk"),
    (18, "య", "ప–క్ష (Labial & Final)", "యంత్రం", "yantraṁ", "Machine"),
    (18, "ర", "ప–క్ష (Labial & Final)", "రంపం", "rampaṁ", "Hand saw"),
    (18, "ర", "ప–క్ష (Labial & Final)", "పార", "pāra", "Spade / Hoe"),
    (18, "ల", "ప–క్ష (Labial & Final)", "లడ్డు", "laḍḍu", "Laddu sweet"),
    (18, "ల", "ప–క్ష (Labial & Final)", "తల", "tala", "Head"),
    (18, "వ", "ప–క్ష (Labial & Final)", "వల", "vala", "Fishing net"),
    (18, "వ", "ప–క్ష (Labial & Final)", "వంకాయ", "vaṅkāya", "Brinjal / Eggplant"),
    (18, "శ", "ప–క్ష (Labial & Final)", "శంఖం", "śaṅkhaṁ", "Conch shell"),
    (18, "శ", "ప–క్ష (Labial & Final)", "కలశం", "kalaśaṁ", "Sacred Kalash pot"),
    # Page 19 — ష, స, హ, ళ, క్ష
    (19, "ష", "ప–క్ష (Labial & Final)", "వేషం", "vēṣaṁ", "Costume / Disguise"),
    (19, "ష", "ప–క్ష (Labial & Final)", "మేషం", "mēṣaṁ", "Ram / Goat"),
    (19, "స", "ప–క్ష (Labial & Final)", "సంచి", "sañci", "Cloth bag"),
    (19, "స", "ప–క్ష (Labial & Final)", "సజ్జ", "sajja", "Pearl millet"),
    (19, "హ", "ప–క్ష (Labial & Final)", "హంస", "haṁsa", "Swan"),
    (19, "హ", "ప–క్ష (Labial & Final)", "సింహం", "siṁhaṁ", "Lion"),
    (19, "ళ", "ప–క్ష (Labial & Final)", "తాళం", "tāḷaṁ", "Padlock"),
    (19, "ళ", "ప–క్ష (Labial & Final)", "గంగాళం", "gaṅgāḷaṁ", "Copper water vessel"),
    (19, "క్ష", "ప–క్ష (Labial & Final)", "ద్రాక్ష", "drākṣa", "Grapes"),
    (19, "క్ష", "ప–క్ష (Labial & Final)", "నక్షత్రం", "nakṣatraṁ", "Star"),
]

# ---------------------------------------------------------------------------
# 2. Pages 24–80: 34 Brand-New Lesson Vocabulary Picture Cards
# (tb_page, box_idx_or_neg1_for_top_boat, letter, word, translit, meaning)
# box_idx is 0-based index into row-major sorted blue boxes on that page.
# ---------------------------------------------------------------------------
LESSON_BOX_CARDS: List[Tuple[int, int, str, str, str, str]] = [
    # Page 24 — పడవ (top unboxed boat image)
    (24, -1, "ప", "పడవ", "paḍava", "Boat"),
    # Page 28 — పనస lesson (boxes: 0=పనస, 1=పరుపు, 2=పటం, 3=నంది, 4=నక్క, 5=సంచి, 6=సపోట)
    (28, 1, "ప", "పరుపు", "parupu", "Mattress / Bedding"),
    (28, 2, "ప", "పటం", "paṭaṁ", "Map of India"),
    (28, 4, "న", "నక్క", "nakka", "Fox"),
    (28, 6, "స", "సపోట", "sapōṭa", "Sapota / Chikoo fruit"),
    # Page 32 — గంప lesson (boxes: 0=గంప, 1=గంట, 2=గంగాళం, 3=పంజరం, 4=పందిరి)
    (32, 0, "గ", "గంప", "gampa", "Woven basket"),
    (32, 1, "గ", "గంట", "gaṇṭa", "Bell"),
    (32, 3, "ప", "పంజరం", "pañjaraṁ", "Bird cage"),
    (32, 4, "ప", "పందిరి", "pandiri", "Festive canopy / Pandal"),
    # Page 36 — ఉడత lesson (boxes: 0=ఉడత, 1=ఉల్లి, 2=ఉంగరం, 3=తల, 4=తలుపు)
    (36, 1, "ఉ", "ఉల్లి", "ulli", "Onion"),
    (36, 2, "ఉ", "ఉంగరం", "uṅgaraṁ", "Finger ring"),
    # Page 40 — తబల lesson (boxes: 0=తబల, 1=బడి, 2=బంతి, 3=లడ్డు, 4=లవంగం)
    (40, 1, "బ", "బడి", "baḍi", "School"),
    (40, 4, "ల", "లవంగం", "lavaṅgaṁ", "Clove spice"),
    # Page 44 — అరక lesson (boxes: 0=అరక, 1=అద్దం, 2=అరటి, 3=రంపం, 4=రథం, 5=కప్ప, 6=కవ్వం)
    (44, 0, "అ", "అరక", "araka", "Farmer's plough"),
    (44, 1, "అ", "అద్దం", "addaṁ", "Mirror"),
    (44, 6, "క", "కవ్వం", "kavvaṁ", "Churning stick"),
    # Page 48 — ఊయల lesson (boxes: 0=ఊయల, 1=ఊడ, 2=ఊరు, 3=యముడు, 4=యంత్రం)
    (48, 2, "ఊ", "ఊరు", "ūru", "Village"),
    (48, 3, "య", "యముడు", "yamuḍu", "Yama (mythology)"),
    # Page 52 — మంచం lesson (boxes: 0=మంచం, 1=మందారం, 2=మంట, 3=చక్రం, 4=చదరం)
    (52, 2, "మ", "మంట", "maṇṭa", "Fire / Bonfire"),
    (52, 4, "చ", "చదరం", "cadaraṁ", "Square / Checkerboard"),
    # Page 56 — ఆట lesson (boxes: 0=ఆట, 1=ఆవు, 2=ఆకు, 3=టమాట, 4=టపాకాయ)
    (56, 0, "ఆ", "ఆట", "āṭa", "Playground / Game"),
    (56, 4, "ట", "టపాకాయ", "ṭapākāya", "Firecracker"),
    # Page 60 — జడ–దండ lesson (boxes: 0=జడ, 1=దండ, 2=జనం, 3=జల్లెడ, 4=దండం, 5=దంతం)
    (60, 2, "జ", "జనం", "janaṁ", "People / Crowd"),
    (60, 4, "ద", "దండం", "daṇḍaṁ", "Namaskaram / Salute"),
    # Page 64 — ఇటుక–ఈల lesson (boxes: 0=ఇటుక, 1=ఈల, 2=ఇసుక, 3=ఇడ్లీ, 4=ఈగ, 5=ఈటె)
    (64, 2, "ఇ", "ఇసుక", "isuka", "Sand"),
    (64, 3, "ఇ", "ఇడ్లీ", "iḍlī", "Idli"),
    (64, 5, "ఈ", "ఈటె", "īṭe", "Spear"),
    # Page 68 — ఎలుక–ఏనుగు–ఐదు lesson (boxes: 0=ఎలుక, 1=ఏనుగు, 2=ఐదు, 3=ఎద్దు, 4=ఎలుగుబంటు, 5=ఏనుగు, 6=ఏరు, 7=ఐరేని, 8=ఐదు)
    (68, 2, "ఐ", "ఐదు", "aidu", "Number five (5)"),
    (68, 4, "ఎ", "ఎలుగుబంటు", "elugubaṇṭu", "Bear"),
    (68, 6, "ఏ", "ఏరు", "ēru", "River / Stream"),
    # Page 72 — ఒర–ఓడ–ఔషధం lesson (boxes: 0=ఒర, 1=ఓడ, 2=ఔషధం, 3=ఒంటె, 4=ఒకటి, 5=ఓటు, 6=ఓదనం, 7=ఔటు, 8=ఔషధం)
    (72, 0, "ఒ", "ఒర", "ora", "Sword sheath / Scabbard"),
    (72, 4, "ఒ", "ఒకటి", "okaṭi", "Number one (1)"),
    (72, 5, "ఓ", "ఓటు", "ōṭu", "Vote / Ballot box"),
    # Page 80 — కంఠం–ఢంకా–పథం–ధనం (boxes: 0=కంఠం, 1=ఢంకా, 2=పథం, 3=ధనం)
    (80, 2, "థ", "పథం", "pathaṁ", "Path / Winding road"),
]

# ---------------------------------------------------------------------------
# 3. Pages 91–92: 17 Gunintalu Picture Cards
# ---------------------------------------------------------------------------
PAGE91_GUNINTALU_CARDS: List[Tuple[str, str, str, str]] = [
    # (gunintam_sign_label, word, translit, meaning) in exact 13-box order on p.91
    ("తలకట్టు", "కడవ", "kaḍava", "Clay water pot"),
    ("దీర్ఘం (ా)", "కాకర", "kākara", "Bitter gourd"),
    ("గుడి (ి)", "విమానం", "vimānaṁ", "Airplane"),
    ("గుడి దీర్ఘం (ీ)", "చీమ", "cīma", "Ant"),
    ("కొమ్ము (ు)", "తుపాకి", "tupāki", "Rifle / Gun"),
    ("కొమ్ము దీర్ఘం (ూ)", "తూనీగ", "tūnīga", "Dragonfly"),
    ("వట్రుసుడి (ృ)", "కృష్ణుడు", "kṛṣṇuḍu", "Lord Krishna"),
    ("ఎత్వం (ె)", "నెమలి", "nemali", "Peacock"),
    ("ఏత్వం (ే)", "గేదె", "gēde", "Buffalo"),
    ("ఐత్వం (ై)", "పైరు", "pairu", "Green farm crops"),
    ("ఒత్వం (ొ)", "కొడవలి", "koḍavali", "Sickle"),
    ("ఓత్వం (ో)", "కోతి", "kōti", "Monkey"),
    ("ఔత్వం (ౌ)", "నౌక", "nauka", "Cruise ship / Vessel"),
]

# Page 92 boxes (sorted top-to-bottom, left-to-right):
# 0=తాత, 1=కాకర, 2=మిరప, 3=జింక, 4=చీమ, 5=పీత
PAGE92_EXTRA_CARDS: List[Tuple[int, str, str, str, str]] = [
    (0, "దీర్ఘం (ా)", "తాత", "tāta", "Grandfather"),
    (2, "గుడి (ి)", "మిరప", "mirapa", "Chili pepper"),
    (3, "గుడి (ి)", "జింక", "jiṅka", "Deer"),
    (5, "గుడి దీర్ఘం (ీ)", "పీత", "pīta", "Crab"),
]

# ---------------------------------------------------------------------------
# 4. Pages 25–85: 16 Wordless "పేరు రాయండి" (Name the Picture) Challenges
# (tb_page, letter, word, translit, meaning)
# ---------------------------------------------------------------------------
WORDLESS_CHALLENGE_CARDS: List[Tuple[int, str, str, str, str]] = [
    (25, "ప", "పడవ", "paḍava", "Paper boat"),
    (29, "ప", "పనస", "panasa", "Jackfruit"),
    (33, "గ", "గంప", "gampa", "Woven basket"),
    (37, "ఉ", "ఉడత", "uḍata", "Squirrel"),
    (41, "త", "తబల", "tabala", "Tabla drum"),
    (45, "అ", "అరక", "araka", "Plough"),
    (49, "ఊ", "ఊయల", "ūyala", "Cradle / Swing"),
    (53, "మ", "మంచం", "mañcaṁ", "Bed / Cot"),
    (57, "ఆ", "ఆట", "āṭa", "Playing football"),
    (61, "ద", "దండ", "daṇḍa", "Flower garland"),
    (65, "ఇ", "ఇల్లు", "illu", "House"),
    (69, "ఏ", "ఏనుగు", "ēnugu", "Elephant"),
    (73, "ఔ", "ఔటు", "auṭu", "Firecracker"),
    (77, "ఛ", "ఛత్రం", "chatraṁ", "Umbrella"),
    (81, "ఢ", "ఢంక", "ḍhaṅka", "Kettle drum"),
    (85, "ఫ", "ఫలం", "phalaṁ", "Custard apple / Fruit"),
]


def _trim_and_save_webp(pix: pymupdf.Pixmap, out_path: Path) -> Image.Image:
    im = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
    gray = im.convert("L")
    mask = gray.point(lambda p: 255 if p < 245 else 0)
    bbox = mask.getbbox()
    if bbox:
        pad = 10
        x0 = max(0, bbox[0] - pad)
        y0 = max(0, bbox[1] - pad)
        x1 = min(im.width, bbox[2] + pad)
        y1 = min(im.height, bbox[3] + pad)
        im = im.crop((x0, y0, x1, y1))
    im.thumbnail((260, 200), Image.Resampling.LANCZOS)
    im.save(out_path, format="WEBP", quality=82, method=6)
    return im


def _extract_varnamala_rects(page: pymupdf.Page) -> List[pymupdf.Rect]:
    """Detect blue Varnamala card frames (pp. 10–19) and return artwork sub-rects."""
    drawings = page.get_drawings()
    cards: List[pymupdf.Rect] = []
    hlines: List[pymupdf.Rect] = []

    for d in drawings:
        r = d["rect"]
        w, h = r.width, r.height
        if 110 <= w <= 340 and 75 <= h <= 145 and r.x0 > 180:
            cards.append(r)
        elif 110 <= w <= 340 and h <= 3 and r.x0 > 180:
            hlines.append(r)

    uniq_cards: List[pymupdf.Rect] = []
    for c in sorted(cards, key=lambda r: (round(r.y0 / 25), round(r.x0 / 25))):
        if not any(abs(c.x0 - u.x0) < 8 and abs(c.y0 - u.y0) < 8 for u in uniq_cards):
            uniq_cards.append(c)

    art_rects: List[pymupdf.Rect] = []
    for c in uniq_cards:
        div_y = c.y0 + c.height * 0.72
        for hl in hlines:
            if (
                abs(hl.x0 - c.x0) < 10
                and abs(hl.x1 - c.x1) < 10
                and c.y0 + c.height * 0.50 <= hl.y0 <= c.y1 - 12
            ):
                div_y = hl.y0
                break
        art_rects.append(
            pymupdf.Rect(c.x0 + 3.0, c.y0 + 3.0, c.x1 - 3.0, div_y - 2.5)
        )
    return art_rects


def _extract_lesson_boxes(page: pymupdf.Page, has_internal_word_bar: bool = False) -> List[pymupdf.Rect]:
    """Detect rounded blue picture boxes on lesson pages (pp. 24–92)."""
    ph = page.rect.height
    drawings = page.get_drawings()
    boxes: List[pymupdf.Rect] = []
    hlines: List[pymupdf.Rect] = []

    for d in drawings:
        r = d["rect"]
        if 45 <= r.width <= 220 and 45 <= r.height <= 140 and r.y0 > 40 and r.y1 < ph - 45:
            if r.width < 55 and r.height < 55:
                continue
            boxes.append(r)
        elif 80 <= r.width <= 220 and r.height <= 3 and r.y0 > 40 and r.y1 < ph - 45:
            hlines.append(r)

    uniq: List[pymupdf.Rect] = []
    for b in sorted(boxes, key=lambda r: (round(r.y0 / 40), round(r.x0 / 25))):
        if not any(abs(b.x0 - u.x0) < 10 and abs(b.y0 - u.y0) < 10 for u in uniq):
            uniq.append(b)

    result: List[pymupdf.Rect] = []
    for c in uniq:
        if has_internal_word_bar:
            div_y = c.y0 + c.height * 0.72
            for hl in hlines:
                if (
                    abs(hl.x0 - c.x0) < 10
                    and abs(hl.x1 - c.x1) < 10
                    and c.y0 + c.height * 0.55 <= hl.y0 <= c.y1 - 10
                ):
                    div_y = hl.y0
                    break
            # Also exclude tiny gunintam badge in top-right corner of p.91 by trimming nicely
            result.append(pymupdf.Rect(c.x0 + 3.0, c.y0 + 3.0, c.x1 - 3.0, div_y - 2.5))
        else:
            result.append(pymupdf.Rect(c.x0 + 3.0, c.y0 + 3.0, c.x1 - 3.0, c.y1 - 3.0))
    return result


def _extract_wordless_creativity_rect(page: pymupdf.Page) -> pymupdf.Rect:
    """Locate the bottom-left colorful wordless artwork on creativity pages (pp. 25–85)."""
    candidates: List[pymupdf.Rect] = []
    for info in page.get_image_info(xrefs=True):
        r = pymupdf.Rect(info["bbox"])
        if r.y0 > 495 and r.y1 < 700 and r.x0 < 200 and r.x1 < 250 and r.width > 25 and r.height > 25:
            candidates.append(r)
    if candidates:
        # Pick the leftmost colorful artwork (skip the right-side dot-to-dot outline)
        candidates.sort(key=lambda r: (r.x0, -r.width * r.height))
        r = candidates[0]
        return pymupdf.Rect(max(20, r.x0 - 2), max(495, r.y0 - 2), min(240, r.x1 + 2), min(680, r.y1 + 2))
    # Fallback for vector artwork (e.g. p.57 boy playing football, p.61 garland)
    return pymupdf.Rect(50, 505, 215, 675)


def _pick_traps(idx: int, items: List[dict]) -> List[str]:
    """Select 3 smart distractors from same section/page without leaking answer."""
    cur = items[idx]
    word = cur["word"]
    letter = cur["letter"]
    section = cur["section"]
    page = cur["page"]
    traps: List[str] = []

    # 1. Sibling word with same letter in same section
    for j, it in enumerate(items):
        if j != idx and it["letter"] == letter and it["word"] != word and it["word"] not in traps:
            traps.append(it["word"])
            if len(traps) >= 1:
                break

    # 2. Same page
    for j, it in enumerate(items):
        if j != idx and it["page"] == page and it["word"] != word and it["word"] not in traps:
            traps.append(it["word"])
            if len(traps) >= 3:
                return traps[:3]

    # 3. Same section neighbors
    same_sec = [it["word"] for j, it in enumerate(items) if j != idx and it["section"] == section and it["word"] != word]
    for offset in range(1, len(same_sec) + 1):
        w = same_sec[(idx + offset) % len(same_sec)]
        if w not in traps:
            traps.append(w)
            if len(traps) >= 3:
                return traps[:3]

    # 4. Global fallback
    for offset in range(1, len(items)):
        w = items[(idx + offset) % len(items)]["word"]
        if w != word and w not in traps:
            traps.append(w)
            if len(traps) >= 3:
                break

    return traps[:3]


def main(pdf_path: Path = DEFAULT_PDF) -> None:
    if not pdf_path.exists():
        raise FileNotFoundError(f"PDF not found: {pdf_path}")

    IMG_OUT_DIR.mkdir(parents=True, exist_ok=True)
    for old in IMG_OUT_DIR.glob("*"):
        old.unlink()

    doc = pymupdf.open(pdf_path)
    items: List[dict] = []
    new_thumbs: List[Tuple[str, Image.Image]] = []

    # 1) Varnamala cards (pp. 10–19)
    by_page: Dict[int, List[Tuple[int, str, str, str, str, str]]] = {}
    for card in VARNAMALA_CARDS:
        by_page.setdefault(card[0], []).append(card)

    for tb_page in range(10, 20):
        page = doc[tb_page + 9]
        rects = _extract_varnamala_rects(page)
        expected = by_page[tb_page]
        if len(rects) != len(expected):
            raise RuntimeError(f"Varnamala p.{tb_page}: got {len(rects)} rects, expected {len(expected)}")
        for local_i, (rect, card) in enumerate(zip(rects, expected), start=1):
            _, letter, section, word, translit, meaning = card
            fname = f"tb_p{tb_page:02d}_{local_i:02d}.webp"
            pix = page.get_pixmap(clip=rect, dpi=220, alpha=False)
            _trim_and_save_webp(pix, IMG_OUT_DIR / fname)
            items.append(
                {
                    "id": f"tb1_{len(items) + 1:03d}",
                    "page": tb_page,
                    "letter": letter,
                    "section": section,
                    "word": word,
                    "translit": translit,
                    "meaning": meaning,
                    "image_asset": f"assets/textbook_pictures/{fname}",
                }
            )

    # 2) Lesson Vocabulary cards (pp. 24–80)
    lesson_boxes_cache: Dict[int, List[pymupdf.Rect]] = {}
    lesson_counter: Dict[int, int] = {}
    for tb_page, box_idx, letter, word, translit, meaning in LESSON_BOX_CARDS:
        page = doc[tb_page + 9]
        if box_idx == -1:
            # Top boat image on p.24
            rect = pymupdf.Rect(86.0, 95.0, 236.0, 177.0)
        else:
            if tb_page not in lesson_boxes_cache:
                lesson_boxes_cache[tb_page] = _extract_lesson_boxes(page, has_internal_word_bar=False)
            boxes = lesson_boxes_cache[tb_page]
            if box_idx >= len(boxes):
                raise RuntimeError(f"Lesson p.{tb_page}: box_idx {box_idx} out of {len(boxes)}")
            rect = boxes[box_idx]

        lesson_counter[tb_page] = lesson_counter.get(tb_page, 0) + 1
        fname = f"tb_p{tb_page:02d}_{lesson_counter[tb_page]:02d}.webp"
        pix = page.get_pixmap(clip=rect, dpi=220, alpha=False)
        im = _trim_and_save_webp(pix, IMG_OUT_DIR / fname)
        new_thumbs.append((f"p{tb_page} {word}", im))
        items.append(
            {
                "id": f"tb1_{len(items) + 1:03d}",
                "page": tb_page,
                "letter": letter,
                "section": "పాఠాలు (Lessons pp.24–80)",
                "word": word,
                "translit": translit,
                "meaning": meaning,
                "image_asset": f"assets/textbook_pictures/{fname}",
            }
        )

    # 3) Gunintalu cards (pp. 91–92)
    p91 = doc[91 + 9]
    p91_rects = _extract_lesson_boxes(p91, has_internal_word_bar=True)
    if len(p91_rects) != len(PAGE91_GUNINTALU_CARDS):
        raise RuntimeError(f"Gunintalu p.91: got {len(p91_rects)} rects, expected {len(PAGE91_GUNINTALU_CARDS)}")
    for local_i, (rect, (sign_lbl, word, translit, meaning)) in enumerate(
        zip(p91_rects, PAGE91_GUNINTALU_CARDS), start=1
    ):
        fname = f"tb_p91_{local_i:02d}.webp"
        pix = p91.get_pixmap(clip=rect, dpi=220, alpha=False)
        im = _trim_and_save_webp(pix, IMG_OUT_DIR / fname)
        new_thumbs.append((f"p91 {word}", im))
        items.append(
            {
                "id": f"tb1_{len(items) + 1:03d}",
                "page": 91,
                "letter": sign_lbl,
                "section": "గుణింతాలు (Gunintalu pp.91–92)",
                "word": word,
                "translit": translit,
                "meaning": meaning,
                "image_asset": f"assets/textbook_pictures/{fname}",
            }
        )

    p92 = doc[92 + 9]
    p92_rects = _extract_lesson_boxes(p92, has_internal_word_bar=False)
    for local_i, (box_idx, sign_lbl, word, translit, meaning) in enumerate(PAGE92_EXTRA_CARDS, start=1):
        rect = p92_rects[box_idx]
        fname = f"tb_p92_{local_i:02d}.webp"
        pix = p92.get_pixmap(clip=rect, dpi=220, alpha=False)
        im = _trim_and_save_webp(pix, IMG_OUT_DIR / fname)
        new_thumbs.append((f"p92 {word}", im))
        items.append(
            {
                "id": f"tb1_{len(items) + 1:03d}",
                "page": 92,
                "letter": sign_lbl,
                "section": "గుణింతాలు (Gunintalu pp.91–92)",
                "word": word,
                "translit": translit,
                "meaning": meaning,
                "image_asset": f"assets/textbook_pictures/{fname}",
            }
        )

    # 4) Wordless "పేరు రాయండి" Picture Challenge cards (pp. 25–85)
    for tb_page, letter, word, translit, meaning in WORDLESS_CHALLENGE_CARDS:
        page = doc[tb_page + 9]
        rect = _extract_wordless_creativity_rect(page)
        fname = f"tb_p{tb_page:02d}_wordless.webp"
        pix = page.get_pixmap(clip=rect, dpi=220, alpha=False)
        im = _trim_and_save_webp(pix, IMG_OUT_DIR / fname)
        new_thumbs.append((f"p{tb_page} {word}", im))
        items.append(
            {
                "id": f"tb1_{len(items) + 1:03d}",
                "page": tb_page,
                "letter": letter,
                "section": "బొమ్మ పేరు (Wordless pp.25–85)",
                "word": word,
                "translit": translit,
                "meaning": meaning,
                "image_asset": f"assets/textbook_pictures/{fname}",
            }
        )

    # Assign 3 smart distractors to each card
    for idx in range(len(items)):
        items[idx]["trap_words"] = _pick_traps(idx, items)

    JSON_OUT_PATH.write_text(
        json.dumps(items, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    total_kb = sum(f.stat().st_size for f in IMG_OUT_DIR.glob("*.webp")) / 1024
    print(f"Extracted {len(items)} textbook pictures to {IMG_OUT_DIR} ({total_kb:.1f} KB total)")
    print(f"Wrote {JSON_OUT_PATH} ({JSON_OUT_PATH.stat().st_size:,} bytes)")

    # Write verification contact sheet for the 67 newly added crops
    contact_path = pdf_path.parent / "contact_sheet_new67.png"
    cols = 10
    rows = (len(new_thumbs) + cols - 1) // cols
    cell_w, cell_h = 140, 106
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (245, 245, 245))
    for i, (_, thumb) in enumerate(new_thumbs):
        r, c = divmod(i, cols)
        t = thumb.copy()
        t.thumbnail((cell_w - 8, cell_h - 8), Image.Resampling.LANCZOS)
        x = c * cell_w + (cell_w - t.width) // 2
        y = r * cell_h + (cell_h - t.height) // 2
        sheet.paste(t, (x, y))
    sheet.save(contact_path)
    print(f"Wrote verification contact sheet for {len(new_thumbs)} new crops: {contact_path}")


if __name__ == "__main__":
    pdf = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_PDF
    main(pdf)
