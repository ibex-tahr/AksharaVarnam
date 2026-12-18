"""Extract all 8 Padya Ratnalu (పద్య రత్నాలు — Yogi Vemana Satakam) from Class 1 Telugu Textbook pp. 94–95.

Outputs:
  - app/assets/textbook_pictures/padya_01.webp .. padya_08.webp  (circular verse artwork)
  - app/assets/curriculum/padya_ratnalu.json                     (verses, words, meanings, timings)
"""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Dict, List, Tuple

import pymupdf
from gtts import gTTS
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
IMG_OUT_DIR = ROOT / "app" / "assets" / "textbook_pictures"
AUDIO_DIR = ROOT / "app" / "assets" / "audio"
CURR_DIR = ROOT / "app" / "assets" / "curriculum"
PADYA_JSON_PATH = CURR_DIR / "padya_ratnalu.json"

DEFAULT_PDF = Path(
    "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
    "471c0d6a-c4d4-4a4b-be11-64c44b6524a3/scratch/1_Telugu_Textbook.pdf"
)

# All 8 Padya Ratnalu verses verified visually from 1_Telugu_Textbook.pdf printed pages 94–95
PADYA_RATNALU: List[dict] = [
    {
        "id": "padya_01",
        "number": 1,
        "page": 94,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "గంగిగోవుపాలు",
        "title_en": "Pure Cow's Milk & Devotion",
        "art_rect": (341.0, 168.0, 498.0, 325.0),
        "lines": [
            "గంగిగోవుపాలు గరిటెడైనను చాలు",
            "కడివెడైన నేమి ఖరము పాలు",
            "భక్తిగలుగు కూడు పట్టెడైనను చాలు",
            "విశ్వదాభిరామ వినురవేమ!",
        ],
        "translit_lines": [
            "gaṅgigōvupālu gariṭeḍainanu cālu",
            "kaḍiveḍaina nēmi kharamu pālu",
            "bhaktigalugu kūḍu paṭṭeḍainanu cālu",
            "viśvadābhirāma vinuravēma!",
        ],
        "meaning_te": "మంచి ఆవు పాలు ఒక్క గరిటెడు అయినా చాలు; గాడిద పాలు కడవెడు ఉన్నా ప్రయోజనం లేదు. అలాగే ప్రేమతో, భక్తితో పెట్టే అన్నం పట్టెడైనా సంతోషాన్ని ఇస్తుంది.",
        "meaning_en": "Even a single ladle of pure cow's milk is enough; of what use is a whole pot of donkey's milk? Likewise, even a handful of food offered with love and devotion is plenty.",
    },
    {
        "id": "padya_02",
        "number": 2,
        "page": 94,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "నిక్కమైన మంచి నీలమొక్కటి చాలు",
        "title_en": "One Genuine Sapphire",
        "art_rect": (72.0, 312.0, 222.0, 452.0),
        "lines": [
            "నిక్కమైన మంచి నీలమొక్కటి చాలు",
            "తళుకు బెళుకు రాళ్ళు తట్టెడేల?",
            "చదువ పద్యమరయ చాలదా యొక్కటి",
            "విశ్వదాభిరామ వినుర వేమ!",
        ],
        "translit_lines": [
            "nikkamaina mañci nīlamokkaṭi cālu",
            "taḷuku beḷuku rāḷḷu taṭṭeḍēla?",
            "caduva padyamaraya cāladā yokkaṭi",
            "viśvadābhirāma vinura vēma!",
        ],
        "meaning_te": "అసలైన మంచి నీలమణి ఒక్కటి చాలు; మెరిసే సాధారణ రాళ్ళు తట్టెడు ఎందుకు? అలాగే అర్థం గ్రహించి చదివే మంచి పద్యం ఒక్కటైనా చాలు.",
        "meaning_en": "One genuine sapphire is enough; why keep a whole basket of glittery pebbles? Similarly, truly understanding even one noble verse is enough.",
    },
    {
        "id": "padya_03",
        "number": 3,
        "page": 94,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "వాక్కు వలన గలుగు",
        "title_en": "The Power of Kind Speech",
        "art_rect": (341.0, 448.0, 492.0, 596.0),
        "lines": [
            "వాక్కు వలన గలుగు వరమగు మోక్షంబు",
            "వాక్కు వలన గలుగు వసుధ ఘనత",
            "వాక్కు వలన గలుగు నెక్కుడైశ్వర్యముల్",
            "విశ్వదాభిరామ వినురవేమ!",
        ],
        "translit_lines": [
            "vākku valana galugu varamagu mōkṣambu",
            "vākku valana galugu vasudha ghanata",
            "vākku valana galugu nekkuḍaiśvaryamul",
            "viśvadābhirāma vinuravēma!",
        ],
        "meaning_te": "మంచి మాట వల్లే మోక్షం లభిస్తుంది, భూమిపై గొప్ప గౌరవం కలుగుతుంది, సకల ఐశ్వర్యాలు సిద్ధిస్తాయి.",
        "meaning_en": "Through noble speech comes liberation, greatness on this earth, and abundant prosperity.",
    },
    {
        "id": "padya_04",
        "number": 4,
        "page": 94,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "అల్పు డెపుడు బల్కు",
        "title_en": "Gold vs. Clanging Bronze",
        "art_rect": (82.0, 584.0, 234.0, 732.0),
        "lines": [
            "అల్పు డెపుడు బల్కు నాడంబరముగాను",
            "సజ్జనుండు బల్కు చల్లగాను",
            "కంచు మ్రోగునట్లు కనకంబు మ్రోగునా",
            "విశ్వదాభిరామ వినురవేమ!",
        ],
        "translit_lines": [
            "alpu ḍepuḍu balku nāḍambaramugānu",
            "sajjanuṇḍu balku callagānu",
            "kañcu mrōgunaṭlu kanakambu mrōgunā",
            "viśvadābhirāma vinuravēma!",
        ],
        "meaning_te": "తెలివి తక్కువవాడు ఎప్పుడూ ఆర్భాటంగా గొప్పలు చెప్పుకుంటాడు; మంచివాడు ప్రశాంతంగా, మృదువుగా మాట్లాడతాడు. కంచు మోగినట్లు బంగారం గట్టిగా మోగదు కదా!",
        "meaning_en": "A shallow person always speaks boastfully, while a noble person speaks calmly and gently — does pure gold ever clang as loudly as bronze?",
    },
    {
        "id": "padya_05",
        "number": 5,
        "page": 95,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "నీళ్లలోన మొసలి",
        "title_en": "Strength of Place (The Crocodile)",
        "art_rect": (346.0, 48.0, 502.0, 204.0),
        "lines": [
            "నీళ్లలోన మొసలి నిగిడి ఏనుగుబట్టు",
            "బయట కుక్క చేత భంగపడును",
            "స్థానబలిమి కాని తన బల్మి గాదయా",
            "విశ్వదాభిరామ వినుర వేమ!",
        ],
        "translit_lines": [
            "nīḷḷalōna mosali nigiḍi ēnugubaṭṭu",
            "bayaṭa kukka cēta bhaṅgapaḍunu",
            "sthānabalimi kāni tana balmi gādayā",
            "viśvadābhirāma vinura vēma!",
        ],
        "meaning_te": "నీటిలో ఉన్నప్పుడు మొసలి ఏనుగునైనా పట్టుకోగలదు, కానీ బయటకు వస్తే కుక్క చేతిలో ఓడిపోతుంది. అది ఉన్న స్థానం ఇచ్చే బలం మాత్రమే, తన సొంత బలం కాదు.",
        "meaning_en": "In water a crocodile can overpower even an elephant, yet on land it is defeated by a dog — that strength belongs to its place, not to itself.",
    },
    {
        "id": "padya_06",
        "number": 6,
        "page": 95,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "కొండ అద్దమందు",
        "title_en": "Mountain in a Small Mirror",
        "art_rect": (106.0, 220.0, 267.0, 377.0),
        "lines": [
            "అనువుగాని చోట నధికులమనరాదు",
            "కొంచెముండుటెల్ల కొదువ కాదు",
            "కొండ అద్దమందు కొంచమై ఉండదా!",
            "విశ్వదాభిరామ వినురవేమ!",
        ],
        "translit_lines": [
            "anuvugāni cōṭa nadhikulamanarādu",
            "koñcemuṇḍuṭella koduva kādu",
            "koṇḍa addamandu koñcamai uṇḍadā!",
            "viśvadābhirāma vinuravēma!",
        ],
        "meaning_te": "తగని చోట మనమే గొప్పవారమని గర్వపడకూడదు; అణకువగా ఉండటం లోపం కాదు. పెద్ద కొండ కూడా చిన్న అద్దంలో చిన్నదిగానే కనిపిస్తుంది కదా!",
        "meaning_en": "Never boast of superiority in the wrong place; humility is never a shortcoming — does not a huge mountain look tiny inside a small mirror?",
    },
    {
        "id": "padya_07",
        "number": 7,
        "page": 95,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "అన్ని దానములను నన్నదానమె గొప్ప",
        "title_en": "Food, Parents & The Guru",
        "art_rect": (351.0, 390.0, 513.0, 549.0),
        "lines": [
            "అన్ని దానములను నన్నదానమె గొప్ప",
            "కన్నవారి కంటె ఘనులు లేరు",
            "ఎన్న గురుని కన్న ఎక్కువ లేరయా",
            "విశ్వదాభిరామ వినుర వేమ!",
        ],
        "translit_lines": [
            "anni dānamulanu nannadāname goppa",
            "kannavāri kaṇṭe ghanulu lēru",
            "enna guruni kanna ekkuva lērayā",
            "viśvadābhirāma vinura vēma!",
        ],
        "meaning_te": "అన్ని దానాలలో అన్నదానమే అత్యంత గొప్పది. కన్న తల్లిదండ్రుల కంటే గొప్పవారు లేరు. విద్య నేర్పే గురువు కంటే ఉన్నతులు ఎవరూ లేరు.",
        "meaning_en": "Among all forms of charity, giving food is the greatest; none are nobler than one's parents, and none stand higher than one's teacher.",
    },
    {
        "id": "padya_08",
        "number": 8,
        "page": 95,
        "poet_te": "యోగి వేమన",
        "poet_en": "Yogi Vemana",
        "title_te": "అంతరంగమందు నపరాధములు చేసి",
        "title_en": "Inner Truth & Integrity",
        "art_rect": (88.0, 553.0, 257.0, 718.0),
        "lines": [
            "అంతరంగమందు నపరాధములు చేసి",
            "మంచివాని వలెనె మనుజుడుండు",
            "నితరు లెరుగకున్న నీశ్వరుడెరుగడా",
            "విశ్వదాభిరామ వినురవేమ!",
        ],
        "translit_lines": [
            "antaraṅgamandu naparādhamulu cēsi",
            "mañcivāni valene manujuḍuṇḍu",
            "nitaru lerugakunna nīśvaruḍerugaḍā",
            "viśvadābhirāma vinuravēma!",
        ],
        "meaning_te": "మనసులో తప్పులు చేస్తూ బయటకు మంచివాడిలా నటించే మనిషిని ఇతరులు గుర్తించకపోయినా, అంతర్యామి అయిన దేవుడు మాత్రం తప్పక తెలుసుకుంటాడు.",
        "meaning_en": "A person who commits wrongs inwardly while pretending to be good may hide it from others, yet the all-knowing Divine surely sees the truth.",
    },
]


def _clean_word_for_tts(word: str) -> str:
    return re.sub(r"[!?.,;:—\"'()]+", "", word).strip()


def _mp3_duration_ms(mp3_path: Path) -> int:
    """Estimate MP3 duration accurately using ffprobe if available, else bitrate fallback."""
    try:
        out = subprocess.check_output(
            [
                "ffprobe",
                "-v",
                "error",
                "-show_entries",
                "format=duration",
                "-of",
                "default=noprint_wrappers=1:nokey=1",
                str(mp3_path),
            ],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        return max(400, int(round(float(out) * 1000)))
    except Exception:
        # gTTS outputs 32 kbps (4000 bytes/sec) MPEG-2 Layer 3 mono consistently
        size_bytes = mp3_path.stat().st_size
        return max(450, int(round((size_bytes / 4000.0) * 1000)))


def _synth_phrase(text: str) -> Tuple[str, Path]:
    digest = hashlib.sha1(text.encode("utf-8")).hexdigest()[:10]
    out_path = AUDIO_DIR / f"te_{digest}.mp3"
    if not out_path.exists() or out_path.stat().st_size == 0:
        gTTS(text=text, lang="te").save(str(out_path))
    return text, out_path


def _word_weights(words: List[str]) -> List[float]:
    # Weight each word by Telugu syllable/character length + slight natural cadence
    weights = []
    for w in words:
        clean = _clean_word_for_tts(w)
        weights.append(max(2.0, float(len(clean)) + 1.5))
    return weights


def main(pdf_path: Path = DEFAULT_PDF) -> None:
    if not pdf_path.exists():
        raise FileNotFoundError(f"PDF not found: {pdf_path}")

    IMG_OUT_DIR.mkdir(parents=True, exist_ok=True)
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    doc = pymupdf.open(pdf_path)

    # 1. Crop all 8 circular verse illustrations from pp. 94–95
    thumbs: List[Image.Image] = []
    for p in PADYA_RATNALU:
        page = doc[p["page"] + 9]
        rect = pymupdf.Rect(*p["art_rect"])
        pix = page.get_pixmap(clip=rect, dpi=220, alpha=False)
        im = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
        im.thumbnail((260, 260), Image.Resampling.LANCZOS)
        fname = f"{p['id']}.webp"
        im.save(IMG_OUT_DIR / fname, format="WEBP", quality=84, method=6)
        thumbs.append(im)

    # Write verification contact sheet for the 8 circular artworks
    sheet = Image.new("RGB", (4 * 200, 2 * 200), (245, 245, 245))
    for i, th in enumerate(thumbs):
        r, c = divmod(i, 4)
        t = th.copy()
        t.thumbnail((190, 190), Image.Resampling.LANCZOS)
        sheet.paste(t, (c * 200 + (200 - t.width) // 2, r * 200 + (200 - t.height) // 2))
    sheet_path = pdf_path.parent / "padya_art_verify.png"
    sheet.save(sheet_path)
    print(f"Cropped 8 Padya Ratnalu illustrations -> {sheet_path}")

    # 2. Collect all poetic lines & individual words to synthesize & time
    phrases_to_synth = set()
    for p in PADYA_RATNALU:
        for line in p["lines"]:
            phrases_to_synth.add(line.strip())
            for w in line.split():
                cw = _clean_word_for_tts(w)
                if cw:
                    phrases_to_synth.add(cw)

    print(f"Synthesizing {len(phrases_to_synth)} Padya Ratnalu line & word clips...")
    phrase_paths: Dict[str, Path] = {}
    with ThreadPoolExecutor(max_workers=8) as pool:
        futs = [pool.submit(_synth_phrase, t) for t in sorted(phrases_to_synth)]
        for fut in as_completed(futs):
            text, path = fut.result()
            phrase_paths[text] = path

    # 3. Build rich padya_ratnalu.json with exact line durations & word timing windows
    payload = []
    for p in PADYA_RATNALU:
        structured_lines = []
        for line_idx, line in enumerate(p["lines"]):
            words = line.split()
            line_path = phrase_paths[line.strip()]
            line_dur_ms = _mp3_duration_ms(line_path)

            # Reserve small lead-in (120ms) and tail (150ms) around spoken audio
            lead_ms = 100
            active_ms = max(400, line_dur_ms - 220)
            weights = _word_weights(words)
            total_w = sum(weights)

            cursor = lead_ms
            timed_words = []
            for w, wt in zip(words, weights):
                span = int(round(active_ms * (wt / total_w)))
                cw = _clean_word_for_tts(w)
                w_dur = _mp3_duration_ms(phrase_paths[cw]) if cw in phrase_paths else 650
                timed_words.append(
                    {
                        "text": w,
                        "spoken": cw,
                        "start_ms": cursor,
                        "end_ms": cursor + span,
                        "word_duration_ms": w_dur,
                    }
                )
                cursor += span

            structured_lines.append(
                {
                    "text": line,
                    "translit": p["translit_lines"][line_idx],
                    "duration_ms": line_dur_ms,
                    "words": timed_words,
                }
            )

        payload.append(
            {
                "id": p["id"],
                "number": p["number"],
                "page": p["page"],
                "poet_te": p["poet_te"],
                "poet_en": p["poet_en"],
                "title_te": p["title_te"],
                "title_en": p["title_en"],
                "image_asset": f"assets/textbook_pictures/{p['id']}.webp",
                "meaning_te": p["meaning_te"],
                "meaning_en": p["meaning_en"],
                "lines": structured_lines,
            }
        )

    PADYA_JSON_PATH.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"Wrote {PADYA_JSON_PATH} ({PADYA_JSON_PATH.stat().st_size:,} bytes)")


if __name__ == "__main__":
    pdf = Path(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_PDF
    main(pdf)
