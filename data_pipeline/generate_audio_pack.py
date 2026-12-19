"""Generate bundled offline Telugu MP3 audio clips for AksharaVarnam.

Ensures 100% reliable Telugu pronunciation on iPadOS/macOS Safari PWA, Chrome,
Android, and iOS—even on devices without a Telugu OS TTS voice installed.
"""

from __future__ import annotations

import hashlib
import json
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Dict, Set

ROOT = Path(__file__).resolve().parent.parent
CURR_DIR = ROOT / "app" / "assets" / "curriculum"
AUDIO_DIR = ROOT / "app" / "assets" / "audio"


def collect_telugu_phrases() -> Set[str]:
    phrases: Set[str] = set()

    varna = json.loads((CURR_DIR / "varnamala_and_gunintalu.json").read_text(encoding="utf-8"))
    for a in varna["achulu"]:
        phrases.add(a["char"])
    for h in varna["hallulu"]:
        phrases.add(h["char"])
    for pb in varna["padabandham_lessons"]:
        for b in pb["boxes"]:
            phrases.add(b)
        for c in pb["combos"]:
            phrases.add(c["word"])

    pws = json.loads((CURR_DIR / "picture_words.json").read_text(encoding="utf-8"))
    for pw in pws:
        phrases.add(pw["word"])

    tb_pw_path = CURR_DIR / "textbook_picture_quiz.json"
    if tb_pw_path.exists():
        tb_pws = json.loads(tb_pw_path.read_text(encoding="utf-8"))
        for item in tb_pws:
            phrases.add(item["word"])

    padya_path = CURR_DIR / "padya_ratnalu.json"
    if padya_path.exists():
        padyas = json.loads(padya_path.read_text(encoding="utf-8"))
        for p in padyas:
            for line in p["lines"]:
                phrases.add(line["text"].strip())
                for w in line["words"]:
                    if w.get("spoken"):
                        phrases.add(w["spoken"])

    cws = json.loads((CURR_DIR / "crosswords.json").read_text(encoding="utf-8"))
    for cw in cws:
        for cl in cw["clues"]:
            phrases.add(cl["word"])
        for tile in cw["tile_bank"]:
            phrases.add(tile)

    tests = json.loads((CURR_DIR / "assessments.json").read_text(encoding="utf-8"))
    for t in tests:
        for p in t["pronunciation"]:
            phrases.add(p["prompt_te"])
        for l in t["listening"]:
            phrases.add(l["audio_text"])
        for m in t["matching"]:
            phrases.add(m["right"])

    labs = json.loads((CURR_DIR / "grammar_labs.json").read_text(encoding="utf-8"))
    for st in labs["sentence_train"]:
        phrases.add(st["spoken"])
        for tok in st["tokens_correct"]:
            phrases.add(tok)
    for sn in labs["sandhi_ninja"]:
        phrases.add(sn["compound"])
    for vg in labs["verb_conjugations"]:
        for f in vg["forms"]:
            phrases.add(f["past"])
            phrases.add(f["present"])
            phrases.add(f["future"])
    for ch in labs["chandassu_and_alankaram"]:
        phrases.add(ch["sample_te"])

    dict_path = CURR_DIR / "dictionary_en_te.json"
    if dict_path.exists():
        from extract_epub_dictionary import CORE_EVERYDAY_WORDS

        for _, te_word, _ in CORE_EVERYDAY_WORDS:
            phrases.add(te_word)

    return {p.strip() for p in phrases if p and p.strip()}


def _synth_one(text: str) -> tuple[str, str]:
    from gtts import gTTS

    digest = hashlib.sha1(text.encode("utf-8")).hexdigest()[:10]
    filename = f"te_{digest}.mp3"
    out_path = AUDIO_DIR / filename
    if not out_path.exists() or out_path.stat().st_size == 0:
        gTTS(text=text, lang="te").save(str(out_path))
    return text, f"assets/audio/{filename}"


def main() -> None:
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    phrases = sorted(collect_telugu_phrases())
    print(f"Synthesizing {len(phrases)} Telugu audio clips...")

    manifest: Dict[str, str] = {}
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures = {pool.submit(_synth_one, p): p for p in phrases}
        done = 0
        for fut in as_completed(futures):
            text, rel_path = fut.result()
            manifest[text] = rel_path
            done += 1
            if done % 40 == 0 or done == len(phrases):
                print(f"  Generated {done}/{len(phrases)} clips")

    manifest_path = CURR_DIR / "audio_manifest.json"
    manifest_path.write_text(
        json.dumps(dict(sorted(manifest.items())), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    total_kb = sum(f.stat().st_size for f in AUDIO_DIR.glob("*.mp3")) / 1024
    print(f"Wrote {manifest_path} ({len(manifest)} entries, {total_kb:.1f} KB total audio)")


if __name__ == "__main__":
    main()
