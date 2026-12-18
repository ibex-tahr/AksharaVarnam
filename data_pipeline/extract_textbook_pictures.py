"""Extract all 95 Varnamala picture-word cards from Class 1 Telugu Textbook (pages 10–19).

Uses the exact vector card rectangles and horizontal divider lines from the PDF
so every cropped illustration shows ONLY the artwork (never the Telugu label
underneath), ready for the Match Picture-to-Word quiz in AksharaVarnam.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import List, Tuple

import pymupdf
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
IMG_OUT_DIR = ROOT / "app" / "assets" / "textbook_pictures"
JSON_OUT_PATH = ROOT / "app" / "assets" / "curriculum" / "textbook_picture_quiz.json"

DEFAULT_PDF = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
    "471c0d6a-c4d4-4a4b-be11-64c44b6524a3/scratch/1_Telugu_Textbook.pdf"
)

# Verified visually from 1_Telugu_Textbook.pdf printed pages 10–19 (PDF pages 20–29)
# Each tuple: (tb_page, letter, section, word, translit, meaning)
TEXTBOOK_CARDS: List[Tuple[int, str, str, str, str, str]] = [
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


def _extract_card_picture_rects(page: pymupdf.Page) -> List[pymupdf.Rect]:
    """Detect each blue card frame and return ONLY its upper artwork sub-rectangle."""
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

    # Deduplicate and sort top-to-bottom, left-to-right
    uniq_cards: List[pymupdf.Rect] = []
    for c in sorted(cards, key=lambda r: (round(r.y0 / 25), round(r.x0 / 25))):
        if not any(abs(c.x0 - u.x0) < 8 and abs(c.y0 - u.y0) < 8 for u in uniq_cards):
            uniq_cards.append(c)

    art_rects: List[pymupdf.Rect] = []
    for c in uniq_cards:
        # Match horizontal divider line inside this card (in lower half of card)
        div_y = c.y0 + c.height * 0.72
        for hl in hlines:
            if (
                abs(hl.x0 - c.x0) < 10
                and abs(hl.x1 - c.x1) < 10
                and c.y0 + c.height * 0.50 <= hl.y0 <= c.y1 - 12
            ):
                div_y = hl.y0
                break
        # Inset slightly so blue borders & divider line are completely excluded
        art_rects.append(
            pymupdf.Rect(c.x0 + 3.0, c.y0 + 3.0, c.x1 - 3.0, div_y - 2.5)
        )
    return art_rects


def _pick_traps(idx: int, all_cards: List[Tuple[int, str, str, str, str, str]]) -> List[str]:
    """Select 3 smart distractor words from the same letter/page neighborhood."""
    page, letter, section, word, _, _ = all_cards[idx]
    traps: List[str] = []

    # 1. Prefer the sibling card for the same letter (great beginner discrimination!)
    for j, c in enumerate(all_cards):
        if j != idx and c[1] == letter and c[3] != word and c[3] not in traps:
            traps.append(c[3])

    # 2. Next prefer cards on the same page
    for j, c in enumerate(all_cards):
        if j != idx and c[0] == page and c[3] != word and c[3] not in traps:
            traps.append(c[3])
            if len(traps) >= 3:
                return traps[:3]

    # 3. Fill from neighboring cards in the same section
    for offset in (1, -1, 2, -2, 3, -3, 4, -4):
        j = (idx + offset) % len(all_cards)
        w = all_cards[j][3]
        if w != word and w not in traps:
            traps.append(w)
            if len(traps) >= 3:
                break

    return traps[:3]


def main(pdf_path: Path = DEFAULT_PDF) -> None:
    if not pdf_path.exists():
        raise FileNotFoundError(f"PDF not found: {pdf_path}")

    IMG_OUT_DIR.mkdir(parents=True, exist_ok=True)
    # Remove any stale files
    for old in IMG_OUT_DIR.glob("*"):
        old.unlink()

    doc = pymupdf.open(pdf_path)

    # Group cards by textbook page
    by_page: dict[int, List[Tuple[int, Tuple[int, str, str, str, str, str]]]] = {}
    for global_idx, card in enumerate(TEXTBOOK_CARDS):
        by_page.setdefault(card[0], []).append((global_idx, card))

    items = []
    thumbnails: List[Tuple[str, Image.Image]] = []

    for tb_page in range(10, 20):
        pdf_idx = tb_page + 9  # TB p10 -> PDF index 19 (page 20)
        page = doc[pdf_idx]
        art_rects = _extract_card_picture_rects(page)
        expected = by_page[tb_page]
        if len(art_rects) != len(expected):
            raise RuntimeError(
                f"Page {tb_page}: detected {len(art_rects)} boxes, expected {len(expected)}"
            )

        for local_i, (rect, (global_idx, card)) in enumerate(zip(art_rects, expected), start=1):
            _, letter, section, word, translit, meaning = card
            pix = page.get_pixmap(clip=rect, dpi=220, alpha=False)
            im = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)

            # Trim excessive outer white padding (e.g. wide 2-column cards like అంతఃపురం)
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

            # Resize nicely to max 260x200 while preserving aspect ratio
            im.thumbnail((260, 200), Image.Resampling.LANCZOS)

            fname = f"tb_p{tb_page:02d}_{local_i:02d}.webp"
            out_path = IMG_OUT_DIR / fname
            im.save(out_path, format="WEBP", quality=82, method=6)

            thumbnails.append((f"p{tb_page} {word}", im.copy()))
            items.append(
                {
                    "id": f"tb1_{global_idx + 1:02d}",
                    "page": tb_page,
                    "letter": letter,
                    "section": section,
                    "word": word,
                    "translit": translit,
                    "meaning": meaning,
                    "image_asset": f"assets/textbook_pictures/{fname}",
                    "trap_words": _pick_traps(global_idx, TEXTBOOK_CARDS),
                }
            )

    JSON_OUT_PATH.write_text(
        json.dumps(items, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    total_kb = sum(f.stat().st_size for f in IMG_OUT_DIR.glob("*.webp")) / 1024
    print(f"Extracted {len(items)} textbook pictures to {IMG_OUT_DIR} ({total_kb:.1f} KB total)")
    print(f"Wrote {JSON_OUT_PATH} ({JSON_OUT_PATH.stat().st_size:,} bytes)")

    # Build a verification contact sheet in scratch dir so we can visually QA all crops
    contact_path = pdf_path.parent / "contact_sheet_verify.png"
    cols = 10
    rows = (len(thumbnails) + cols - 1) // cols
    cell_w, cell_h = 130, 96
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (245, 245, 245))
    for i, (_, thumb) in enumerate(thumbnails):
        r, c = divmod(i, cols)
        t = thumb.copy()
        t.thumbnail((cell_w - 6, cell_h - 6), Image.Resampling.LANCZOS)
        x = c * cell_w + (cell_w - t.width) // 2
        y = r * cell_h + (cell_h - t.height) // 2
        sheet.paste(t, (x, y))
    sheet.save(contact_path)
    print(f"Wrote verification contact sheet: {contact_path}")


if __name__ == "__main__":
    pdf = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_PDF
    main(pdf)
