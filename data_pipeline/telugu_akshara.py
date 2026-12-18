"""Telugu Orthographic Syllable (Akshara) tokenizer & linguistic primitives.

Telugu is an abugida where one visual syllable cell (Akshara / అక్షరం) can span
multiple Unicode codepoints:
  - Base consonant(s) joined by Virama / Halant (్, U+0C4D)
  - Optional dependent vowel sign (Gunintam / గుణింతపు గుర్తు, U+0C3E..U+0C4C)
  - Optional modifier: Chandrabindu (ఁ), Anusvara/Sunna (ం), Visarga (ః)

Crosswords, syllable pronunciation highlights, and handwriting prompts MUST
operate on Akshara clusters rather than raw UTF-16/UTF-32 codepoints.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import List, Tuple

VIRAMA = "\u0C4D"  # ్ (pollu / halant)
ZWJ = "\u200D"
ZWNJ = "\u200C"

TELUGU_VOWELS = set("అఆఇఈఉఊఋౠఎఏఐఒఓఔ")
TELUGU_CONSONANTS = set(
    "కఖగఘఙచఛజఝఞటఠడఢణతథదధనపఫబభమయరఱలళవశషసహ"
)
TELUGU_MATRAS = {
    "\u0C3E",  # ా (దీర్ఘం)
    "\u0C3F",  # ి (గుడి)
    "\u0C40",  # ీ (గుడి దీర్ఘం)
    "\u0C41",  # ు (కొమ్ము)
    "\u0C42",  # ూ (కొమ్ము దీర్ఘం)
    "\u0C43",  # ృ (వట్రుసుడి)
    "\u0C44",  # ౄ (వట్రుసుడి దీర్ఘం)
    "\u0C46",  # ె (ఎత్వం)
    "\u0C47",  # ే (ఏత్వం)
    "\u0C48",  # ై (ఐత్వం)
    "\u0C4A",  # ొ (ఒత్వం)
    "\u0C4B",  # ో (ఓత్వం)
    "\u0C4C",  # ౌ (ఔత్వం)
}
TELUGU_MODIFIERS = {
    "\u0C00",  # ఀ
    "\u0C01",  # ఁ (అరసున్న)
    "\u0C02",  # ం (సున్న)
    "\u0C03",  # ః (విసర్గ)
    "\u0C04",  # ఄ
}


def tokenize_aksharas(text: str) -> List[str]:
    """Split a Telugu word into orthographic syllable (Akshara) clusters.

    Examples:
        "పడవ"      -> ["ప", "డ", "వ"]
        "తెలుగు"   -> ["తె", "లు", "గు"]
        "అమ్మ"     -> ["అ", "మ్మ"]
        "విద్యార్థి" -> ["వి", "ద్యా", "ర్థి"]
        "దండ"      -> ["దం", "డ"]
    """
    clusters: List[str] = []
    i = 0
    n = len(text)

    while i < n:
        ch = text[i]

        if ch in TELUGU_CONSONANTS:
            buf = [ch]
            i += 1
            # Consume consonant conjunct chain: (్ + [ZWJ/ZWNJ] + Consonant)*
            while i < n and text[i] == VIRAMA:
                if i + 1 < n and text[i + 1] in TELUGU_CONSONANTS:
                    buf.append(text[i])
                    buf.append(text[i + 1])
                    i += 2
                elif (
                    i + 2 < n
                    and text[i + 1] in (ZWJ, ZWNJ)
                    and text[i + 2] in TELUGU_CONSONANTS
                ):
                    buf.append(text[i])
                    buf.append(text[i + 1])
                    buf.append(text[i + 2])
                    i += 3
                else:
                    # Pure dead consonant (నకారం పొల్లు e.g. న్ at word end)
                    buf.append(text[i])
                    i += 1
                    break

            # Consume optional vowel sign (matra)
            while i < n and text[i] in TELUGU_MATRAS:
                buf.append(text[i])
                i += 1

            # Consume optional anusvara / visarga / chandrabindu
            while i < n and text[i] in TELUGU_MODIFIERS:
                buf.append(text[i])
                i += 1

            clusters.append("".join(buf))

        elif ch in TELUGU_VOWELS:
            buf = [ch]
            i += 1
            while i < n and text[i] in TELUGU_MODIFIERS:
                buf.append(text[i])
                i += 1
            clusters.append("".join(buf))

        elif ch.isspace():
            i += 1
        else:
            # Non-Telugu punctuation or character
            clusters.append(ch)
            i += 1

    return clusters


@dataclass(frozen=True)
class GunintamSign:
    id: str
    vowel: str
    sign: str
    name_te: str
    name_en: str
    translit: str


GUNINTAM_SIGNS: Tuple[GunintamSign, ...] = (
    GunintamSign("talakattu", "అ", "", "తలకట్టు", "Talakattu (a)", "a"),
    GunintamSign("dirgham", "ఆ", "\u0C3E", "దీర్ఘం", "Dirgham (ā)", "ā"),
    GunintamSign("gudi", "ఇ", "\u0C3F", "గుడి", "Gudi (i)", "i"),
    GunintamSign("gudi_dirgham", "ఈ", "\u0C40", "గుడి దీర్ఘం", "Gudi Dirgham (ī)", "ī"),
    GunintamSign("kommu", "ఉ", "\u0C41", "కొమ్ము", "Kommu (u)", "u"),
    GunintamSign("kommu_dirgham", "ఊ", "\u0C42", "కొమ్ము దీర్ఘం", "Kommu Dirgham (ū)", "ū"),
    GunintamSign("vatrusudi", "ఋ", "\u0C43", "వట్రుసుడి", "Vatrusudi (ṛ)", "ṛ"),
    GunintamSign("etvam", "ఎ", "\u0C46", "ఎత్వం", "Etvam (e)", "e"),
    GunintamSign("eetvam", "ఏ", "\u0C47", "ఏత్వం", "Ētvam (ē)", "ē"),
    GunintamSign("aitvam", "ఐ", "\u0C48", "ఐత్వం", "Aitvam (ai)", "ai"),
    GunintamSign("otvam", "ఒ", "\u0C4A", "ఒత్వం", "Otvam (o)", "o"),
    GunintamSign("ootvam", "ఓ", "\u0C4B", "ఓత్వం", "Ōtvam (ō)", "ō"),
    GunintamSign("autvam", "ఔ", "\u0C4C", "ఔత్వం", "Autvam (au)", "au"),
    GunintamSign("sunna", "అం", "\u0C02", "సున్న", "Sunna (ṁ)", "aṁ"),
    GunintamSign("visarga", "అః", "\u0C03", "విసర్గ", "Visarga (ḥ)", "aḥ"),
)


def build_gunintam_row(consonant: str, base_translit: str) -> List[dict]:
    """Generate the full 15-form Gunintam sequence for any Telugu consonant."""
    stem = base_translit[:-1] if base_translit.endswith("a") else base_translit
    row = []
    for g in GUNINTAM_SIGNS:
        row.append(
            {
                "sign_id": g.id,
                "vowel": g.vowel,
                "sign_name_te": g.name_te,
                "form": consonant + g.sign,
                "translit": stem + g.translit,
            }
        )
    return row


def has_gunintam_or_ottu(word: str) -> bool:
    """Return True if word contains any dependent vowel sign or halant conjunct."""
    return any(ch in TELUGU_MATRAS or ch == VIRAMA for ch in word)
