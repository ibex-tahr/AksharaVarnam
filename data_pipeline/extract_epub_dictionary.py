"""Extract and clean English-to-Telugu dictionary entries from the uploaded EPUB.

Source: Patrika Padakosam English-Telugu Dictionary (EPUB pages 9..207).
Outputs compact offline JSON to `app/assets/curriculum/dictionary_en_te.json`.
"""

from __future__ import annotations

import json
import re
import zipfile
from pathlib import Path
from typing import Dict, List, Tuple

from telugu_akshara import TELUGU_CONSONANTS, TELUGU_VOWELS, tokenize_aksharas

DEFAULT_EPUB = Path(
    "/home/antigravity/upload/5b3d9777-baa3-44d3-88b6-9f3974e5de53/English-to-telugu-dictionary_pdf.epub"
)
OUT_JSON = (
    Path(__file__).resolve().parent.parent
    / "app"
    / "assets"
    / "curriculum"
    / "dictionary_en_te.json"
)

# Telugu digits & stray OCR punctuation to filter out
TELUGU_DIGITS = set("౦౧౨౩౪౫౬౭౮౯")
VALID_TELUGU_START = TELUGU_VOWELS | TELUGU_CONSONANTS

# Everyday foundational vocabulary to guarantee common beginner words exist
CORE_EVERYDAY_WORDS: List[Tuple[str, str, str]] = [
    ("mother", "అమ్మ", "అమ్మ, తల్లి"),
    ("father", "నాన్న", "నాన్న, తండ్రి"),
    ("boat", "పడవ", "పడవ, నావ"),
    ("jackfruit", "పనస", "పనస పండు"),
    ("water", "నీరు", "నీరు, జలం"),
    ("book", "పుస్తకం", "పుస్తకం, గ్రంథం"),
    ("school", "పాఠశాల", "పాఠశాల, బడి"),
    ("teacher", "గురువు", "గురువు, ఉపాధ్యాయుడు"),
    ("student", "విద్యార్థి", "విద్యార్థి, శిష్యుడు"),
    ("house", "ఇల్లు", "ఇల్లు, గృహం"),
    ("rain", "వాన", "వాన, వర్షం"),
    ("moon", "చందమామ", "చందమామ, చంద్రుడు"),
    ("sun", "సూర్యుడు", "సూర్యుడు, రవి"),
    ("flower", "పువ్వు", "పువ్వు, పుష్పం"),
    ("tree", "చెట్టు", "చెట్టు, వృక్షం"),
    ("parrot", "చిలక", "చిలక, శుకం"),
    ("monkey", "కోతి", "కోతి, వానరం"),
    ("squirrel", "ఉడత", "ఉడత"),
    ("song", "పాట", "పాట, గీతం"),
    ("game", "ఆట", "ఆట, క్రీడ"),
    ("garden", "తోట", "తోట, ఉద్యానవనం"),
    ("milk", "పాలు", "పాలు, క్షీరం"),
    ("dream", "కల", "కల, స్వప్నం"),
    ("time", "కాలం", "కాలం, సమయం"),
    ("friend", "మిత్రుడు", "మిత్రుడు, స్నేహితుడు"),
    ("language", "భాష", "భాష"),
    ("truth", "నిజం", "నిజం, సత్యం"),
    ("peace", "శాంతి", "శాంతి"),
    ("light", "వెలుగు", "వెలుగు, కాంతి"),
    ("night", "రాత్రి", "రాత్రి, నిశ"),
    ("day", "పగలు", "పగలు, దినం"),
    ("love", "ప్రేమ", "ప్రేమ, అభిమానం"),
    ("happiness", "సంతోషం", "సంతోషం, ఆనందం"),
    ("elephant", "ఏనుగు", "ఏనుగు, గజం"),
    ("bird", "పక్షి", "పక్షి, పిట్ట"),
    ("river", "నది", "నది, ఏరు"),
    ("mountain", "కొండ", "కొండ, పర్వతం"),
    ("star", "నక్షత్రం", "నక్షత్రం, తార"),
    ("sky", "ఆకాశం", "ఆకాశం, గగనం"),
    ("earth", "భూమి", "భూమి, ధరణి"),
]


def _clean_telugu_segment(raw: str) -> Tuple[str, str]:
    """Return (primary_telugu_word, full_cleaned_meaning) or ('', '') if noisy."""
    # Remove parenthetical notes for primary extraction, keep readable text
    text = re.sub(r"[~`|\\{}\[\]<>@#\$%\^&\*=_+]", " ", raw)
    # Remove stray ASCII digits/garbage inside Telugu text
    text = re.sub(r"[A-Za-z0-9]+", " ", text)
    text = re.sub(r"\s+", " ", text).strip(" .,;:/-–—()")

    if not text:
        return "", ""
    if any(ch in TELUGU_DIGITS for ch in text):
        return "", ""

    # Split into individual meaning alternatives
    parts = [p.strip(" .,;:/-–—()") for p in re.split(r"[,;/]", text)]
    clean_parts: List[str] = []
    for part in parts:
        # Remove inline parentheticals for crisp primary lookup
        no_paren = re.sub(r"\([^)]*\)", "", part).strip(" .,;:-")
        # Remove stray OCR fragments like ". ా" (where tilde '~' OCR'd as matra)
        tokens = [
            tok.strip(" .,;:-")
            for tok in no_paren.split()
            if tok.strip(" .,;:-") and tok.strip(" .,;:-")[0] in VALID_TELUGU_START
        ]
        no_paren = " ".join(tokens)
        if not no_paren:
            continue
        # Must start with valid Telugu vowel/consonant (not stray matra/virama)
        if no_paren[0] not in VALID_TELUGU_START:
            continue
        # Check Telugu character density
        te_chars = [c for c in no_paren if "\u0C00" <= c <= "\u0C7F"]
        if len(te_chars) < 2:
            continue
        if len(te_chars) / max(1, len(no_paren.replace(" ", ""))) < 0.85:
            continue
        clean_parts.append(no_paren)

    if not clean_parts:
        return "", ""

    primary = clean_parts[0]
    # Keep primary compact (max 3 words, max 24 chars)
    primary_words = primary.split()
    if len(primary_words) > 3 or len(primary) > 26:
        primary = " ".join(primary_words[:2])
    if len(primary) > 26:
        return "", ""

    full = ", ".join(clean_parts[:4])
    return primary, full


def _is_valid_english_headword(word: str) -> bool:
    w = word.strip()
    if len(w) < 2 or len(w) > 28:
        return False
    # Reject all-caps abbreviations or words with digits/weird symbols
    if not re.fullmatch(r"[a-z][a-z\s'-]*[a-z]", w):
        return False
    tokens = w.split()
    if len(tokens) > 3:
        return False
    # Reject OCR single-letter garbage tokens except 'a'
    if any(len(t) == 1 and t != "a" for t in tokens):
        return False
    return True


def extract_from_epub(epub_path: Path = DEFAULT_EPUB) -> List[dict]:
    entries_by_en: Dict[str, dict] = {}

    # Seed core everyday vocabulary first
    for en, primary, full in CORE_EVERYDAY_WORDS:
        aks = tokenize_aksharas(primary)
        entries_by_en[en] = {
            "en": en,
            "te": primary,
            "meanings": full,
            "aksharas": aks,
            "quiz": 2 <= len(aks) <= 6 and " " not in primary,
            "source": "core",
        }

    if epub_path.exists():
        # Match: lowercase English headword followed by Telugu definition block
        pair_pattern = re.compile(
            r"(?<![A-Za-z~-])([a-z][a-z'-]{1,24}(?:\s+[a-z][a-z'-]{1,18})?)\s+"
            r"([\u0C00-\u0C7F][\u0C00-\u0C7F\s,;:/().\-–—]{1,140})"
        )

        with zipfile.ZipFile(epub_path) as z:
            for page_idx in range(9, 208):
                name = f"EPUB/page_{page_idx}.html"
                if name not in z.namelist():
                    continue
                raw_html = z.read(name).decode("utf-8", errors="replace")
                text = re.sub(r"<[^>]+>", " ", raw_html)
                text = re.sub(r"\s+", " ", text).strip()
                # Strip leading "Page NNN <header1> <num> <header2>" noise
                text = re.sub(r"^Page\s+\d+\s+", "", text)
                # Strip running headers like "faulting 200 fender"
                text = re.sub(r"\b[a-zA-Z]+\s+\d{2,3}\s+[a-zA-Z]+\b", " ", text)

                for match in pair_pattern.finditer(text):
                    en = match.group(1).strip().lower()
                    te_raw = match.group(2).strip()
                    if not _is_valid_english_headword(en):
                        continue
                    primary, full = _clean_telugu_segment(te_raw)
                    if not primary:
                        continue
                    aks = tokenize_aksharas(primary)
                    if len(aks) < 2:
                        continue
                    # Don't overwrite curated core beginner entries
                    if en in entries_by_en and entries_by_en[en]["source"] == "core":
                        # Append EPUB meaning if helpful
                        if primary not in entries_by_en[en]["meanings"]:
                            entries_by_en[en]["meanings"] += f"; {full}"
                        continue
                    if en not in entries_by_en:
                        entries_by_en[en] = {
                            "en": en,
                            "te": primary,
                            "meanings": full,
                            "aksharas": aks,
                            "quiz": (
                                2 <= len(aks) <= 6
                                and " " not in primary
                                and " " not in en
                            ),
                            "source": "epub",
                        }

    result = sorted(entries_by_en.values(), key=lambda e: e["en"])
    return result


def main() -> None:
    entries = extract_from_epub()
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    # Compact JSON (no indentation) to keep PWA asset bundle lean & fast
    compact = [
        {
            "en": e["en"],
            "te": e["te"],
            "m": e["meanings"],
            "q": 1 if e["quiz"] else 0,
        }
        for e in entries
    ]
    OUT_JSON.write_text(
        json.dumps(compact, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    quiz_count = sum(1 for e in entries if e["quiz"])
    print(
        f"Extracted {len(entries)} English->Telugu dictionary entries "
        f"({quiz_count} quiz-ready) -> {OUT_JSON} ({OUT_JSON.stat().st_size / 1024:.1f} KB)"
    )
    print("Sample entries:")
    for sample in entries[:10] + entries[len(entries) // 2 : len(entries) // 2 + 10]:
        print(f"  {sample['en']} -> {sample['te']} ({sample['meanings'][:50]})")


if __name__ == "__main__":
    main()
