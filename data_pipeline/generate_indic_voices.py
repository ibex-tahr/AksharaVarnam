"""Generate selectable multi-voice offline Telugu MP3 packs using AI4Bharat open-source TTS.

Supports two IIT Madras / AI4Bharat open-source engines:
  1. `parler`  — `ai4bharat/indic-parler-tts` (Apache 2.0, 0.9B params)
                 Official Telugu speakers: Prakash (Male), Lalitha (Female), Kiran (Youthful),
                 plus expressive storytelling styles controlled via natural-language captions.
  2. `indicf5` — `ai4bharat/IndicF5` (MIT, 0.4B params)
                 Reference-audio voice synthesis for creating custom teacher/parent voice packs
                 (with explicit speaker consent).

Usage examples:
  # Sync voice_catalog.json with whatever audio packs exist locally (no GPU/torch needed):
  python3 data_pipeline/generate_indic_voices.py --sync-catalog

  # Preview / dry-run phrase counts without loading models:
  python3 data_pipeline/generate_indic_voices.py --voices indic_lalitha,indic_prakash --include-dictionary 500 --dry-run

  # Generate Prakash + Lalitha on a GPU (e.g. free Google Colab T4):
  HF_TOKEN=hf_xxx python3 data_pipeline/generate_indic_voices.py --engine parler --voices indic_lalitha,indic_prakash

  # Generate all 4 curated Telugu voices + top 500 everyday dictionary words:
  HF_TOKEN=hf_xxx python3 data_pipeline/generate_indic_voices.py --engine parler --voices all --include-dictionary 500

  # Generate a custom teacher/parent voice pack via AI4Bharat IndicF5:
  HF_TOKEN=hf_xxx python3 data_pipeline/generate_indic_voices.py --engine indicf5 \
      --voice-id indicf5_teacher --voice-name "Teacher Voice" --voice-te "ఉపాధ్యాయురాలు" \
      --ref-audio ref_telugu.wav --ref-text "తెలుగు భాష ఎంతో మధురమైనది."
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import time
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict, List, Optional, Sequence

from generate_audio_pack import AUDIO_DIR, CURR_DIR, ROOT, collect_telugu_phrases

VOICE_CATALOG_PATH = CURR_DIR / "voice_catalog.json"
PUBSPEC_PATH = ROOT / "app" / "pubspec.yaml"

TELUGU_CHAR_RE = re.compile(r"[\u0C00-\u0C7F]")
ENGLISH_WORD_RE = re.compile(r"^[a-zA-Z]{2,12}$")


@dataclass(frozen=True)
class VoiceProfile:
    id: str
    name: str
    telugu_name: str
    gender: str  # female | male | neutral
    style_tag: str
    engine: str  # builtin | indic_parler_tts | indicf5 | device_tts
    model_id: str
    speaker: str
    caption: str
    description: str
    sample_text: str = "అక్షరవర్ణం"


CURATED_PARLER_PROFILES: List[VoiceProfile] = [
    VoiceProfile(
        id="indic_lalitha",
        name="Lalitha · Teacher",
        telugu_name="లలిత (ఉపాధ్యాయురాలు)",
        gender="female",
        style_tag="Clear & Warm",
        engine="indic_parler_tts",
        model_id="ai4bharat/indic-parler-tts",
        speaker="Lalitha",
        caption=(
            "Lalitha speaks clearly at a moderate pace with a warm, friendly Telugu "
            "teacher tone. The recording is very clear audio with no background noise, "
            "captured close up."
        ),
        description=(
            "AI4Bharat recommended native Telugu female voice — warm, crisp articulation "
            "ideal for Varnamala, Picture-Words, and everyday vocabulary."
        ),
    ),
    VoiceProfile(
        id="indic_prakash",
        name="Prakash · Clear",
        telugu_name="ప్రకాష్ (స్పష్టమైన స్వరం)",
        gender="male",
        style_tag="Calm & Articulate",
        engine="indic_parler_tts",
        model_id="ai4bharat/indic-parler-tts",
        speaker="Prakash",
        caption=(
            "Prakash speaks clearly at a moderate pace with a calm, articulate Telugu "
            "voice. The recording is very clear audio with no background noise, "
            "captured close up."
        ),
        description=(
            "AI4Bharat recommended native Telugu male voice — steady, balanced cadence "
            "for listening tests, grammar labs, and dictionary pronunciation."
        ),
    ),
    VoiceProfile(
        id="indic_kiran",
        name="Kiran · Youthful",
        telugu_name="కిరణ్ (యువ స్వరం)",
        gender="male",
        style_tag="Bright & Lively",
        engine="indic_parler_tts",
        model_id="ai4bharat/indic-parler-tts",
        speaker="Kiran",
        caption=(
            "Kiran speaks at a slightly lively pace with a bright, clear, youthful "
            "Telugu voice. The recording is very clear audio with no background noise, "
            "captured close up."
        ),
        description=(
            "Native Telugu speaker Kiran from AI4Bharat Indic Parler-TTS — energetic "
            "tone great for kids' games and crosswords."
        ),
    ),
    VoiceProfile(
        id="indic_lalitha_story",
        name="Lalitha · Padya & Story",
        telugu_name="లలిత (పద్యం & కథ)",
        gender="female",
        style_tag="Expressive & Slow",
        engine="indic_parler_tts",
        model_id="ai4bharat/indic-parler-tts",
        speaker="Lalitha",
        caption=(
            "Lalitha speaks slowly with an expressive, gentle storytelling tone and "
            "warm emotional depth. The recording is very clear audio with no background "
            "noise, captured close up."
        ),
        description=(
            "Slow, expressive AI4Bharat recitation style crafted for Yogi Vemana "
            "Padya Ratnalu verses and beginner reading-along."
        ),
    ),
]

BUILTIN_CLASSIC_PROFILE = VoiceProfile(
    id="classic",
    name="Classic Telugu (Offline)",
    telugu_name="సాధారణ తెలుగు",
    gender="female",
    style_tag="Built-in Offline",
    engine="builtin",
    model_id="bundled-offline-pack",
    speaker="Classic",
    caption="",
    description=(
        "Pre-bundled lightweight offline Telugu audio pack (534 clips) — works "
        "immediately on iPad, iPhone, Mac, and Android with zero downloads."
    ),
)

DEVICE_NATIVE_PROFILE = VoiceProfile(
    id="device_system",
    name="Device Native Voice",
    telugu_name="పరికర స్వరం (System TTS)",
    gender="neutral",
    style_tag="On-Device OS",
    engine="device_tts",
    model_id="os-speech-synthesis",
    speaker="System",
    caption="",
    description=(
        "Uses your iPad/Mac/Android built-in Telugu voice (e.g. Apple Telugu / "
        "Google TTS) — also speaks any of the 17,094 dictionary words live."
    ),
)

PROFILE_BY_ID: Dict[str, VoiceProfile] = {p.id: p for p in CURATED_PARLER_PROFILES}


def phrase_filename(text: str) -> str:
    digest = hashlib.sha1(text.strip().encode("utf-8")).hexdigest()[:10]
    return f"te_{digest}.mp3"


def collect_top_dictionary_words(limit: int, exclude: set[str]) -> List[str]:
    """Select clean, everyday quiz-ready Telugu words from `dictionary_en_te.json`."""
    if limit <= 0:
        return []
    dict_path = CURR_DIR / "dictionary_en_te.json"
    if not dict_path.exists():
        return []
    entries = json.loads(dict_path.read_text(encoding="utf-8"))
    candidates: List[tuple[int, int, str]] = []
    seen = set(exclude)

    for entry in entries:
        if not entry.get("q"):
            continue
        en = str(entry.get("en", "")).strip()
        te = str(entry.get("te", "")).strip()
        if not te or te in seen:
            continue
        if not TELUGU_CHAR_RE.search(te):
            continue
        # Prefer single clean Telugu words (no commas/slashes/parens) and short common English words
        if any(ch in te for ch in (",", ";", "/", "(", ")", ".", ":", "-")):
            continue
        if len(te) > 16 or " " in te:
            continue
        en_rank = 0 if ENGLISH_WORD_RE.match(en) and len(en) <= 6 else (1 if ENGLISH_WORD_RE.match(en) else 2)
        candidates.append((en_rank, len(en) + len(te), te))
        seen.add(te)

    candidates.sort(key=lambda item: (item[0], item[1], item[2]))
    return [te for _, _, te in candidates[:limit]]


def collect_phrases_for_scope(scope: str, include_dictionary: int = 0) -> List[str]:
    """Collect phrases for `padya`, `core` (534 curriculum clips), or `all` (+ dictionary)."""
    if scope == "padya":
        padya_path = CURR_DIR / "padya_ratnalu.json"
        phrases: set[str] = set()
        if padya_path.exists():
            for p in json.loads(padya_path.read_text(encoding="utf-8")):
                for line in p["lines"]:
                    phrases.add(line["text"].strip())
                    for w in line["words"]:
                        if w.get("spoken"):
                            phrases.add(w["spoken"].strip())
        return sorted(p for p in phrases if p)

    core = collect_telugu_phrases()
    if scope == "all" or include_dictionary > 0:
        extra = collect_top_dictionary_words(include_dictionary, exclude=core)
        return sorted(core | set(extra))
    return sorted(core)


def ensure_pubspec_audio_dir(voice_id: str) -> bool:
    """Ensure `assets/audio/<voice_id>/` is registered under `flutter.assets` in pubspec.yaml."""
    if not PUBSPEC_PATH.exists():
        return False
    entry = f"    - assets/audio/{voice_id}/"
    text = PUBSPEC_PATH.read_text(encoding="utf-8")
    if entry in text:
        return False
    anchor = "    - assets/audio/"
    if anchor not in text:
        return False
    updated = text.replace(anchor, f"{anchor}\n{entry}", 1)
    PUBSPEC_PATH.write_text(updated, encoding="utf-8")
    return True


def _load_existing_custom_profiles() -> List[Dict]:
    if not VOICE_CATALOG_PATH.exists():
        return []
    try:
        data = json.loads(VOICE_CATALOG_PATH.read_text(encoding="utf-8"))
        known = {BUILTIN_CLASSIC_PROFILE.id, DEVICE_NATIVE_PROFILE.id, *PROFILE_BY_ID.keys()}
        return [v for v in data.get("voices", []) if v.get("id") not in known]
    except Exception:
        return []


def sync_voice_catalog(extra_profiles: Optional[Sequence[VoiceProfile]] = None) -> Dict:
    """Scan local audio manifests & folders and write `app/assets/curriculum/voice_catalog.json`."""
    voices_out: List[Dict] = []

    # 1. Built-in classic offline pack
    classic_manifest_path = CURR_DIR / "audio_manifest.json"
    classic_clips = (
        json.loads(classic_manifest_path.read_text(encoding="utf-8"))
        if classic_manifest_path.exists()
        else {}
    )
    classic_size_kb = (
        sum(f.stat().st_size for f in AUDIO_DIR.glob("*.mp3")) / 1024.0
        if AUDIO_DIR.exists()
        else 0.0
    )
    voices_out.append(
        {
            **asdict(BUILTIN_CLASSIC_PROFILE),
            "manifest_asset": "assets/curriculum/audio_manifest.json",
            "audio_dir": "assets/audio",
            "clip_count": len(classic_clips),
            "size_kb": round(classic_size_kb, 1),
            "ready": len(classic_clips) > 0,
        }
    )

    # 2. Curated AI4Bharat Indic Parler-TTS profiles + any custom/IndicF5 profiles
    all_neural: List[VoiceProfile] = list(CURATED_PARLER_PROFILES)
    if extra_profiles:
        existing_ids = {p.id for p in all_neural}
        for ep in extra_profiles:
            if ep.id not in existing_ids:
                all_neural.append(ep)

    for profile in all_neural:
        manifest_file = CURR_DIR / f"audio_manifest_{profile.id}.json"
        voice_dir = AUDIO_DIR / profile.id
        clip_count = 0
        size_kb = 0.0
        if manifest_file.exists():
            try:
                clip_count = len(json.loads(manifest_file.read_text(encoding="utf-8")))
            except Exception:
                clip_count = 0
        if voice_dir.exists():
            size_kb = sum(f.stat().st_size for f in voice_dir.glob("*.mp3")) / 1024.0
        ready = clip_count > 0 and voice_dir.exists() and size_kb > 1.0
        if ready:
            ensure_pubspec_audio_dir(profile.id)
        voices_out.append(
            {
                **asdict(profile),
                "manifest_asset": f"assets/curriculum/audio_manifest_{profile.id}.json",
                "audio_dir": f"assets/audio/{profile.id}",
                "clip_count": clip_count,
                "size_kb": round(size_kb, 1),
                "ready": ready,
            }
        )

    # Preserve any previously generated custom IndicF5 voice entries not in `extra_profiles`
    seen_ids = {v["id"] for v in voices_out}
    for custom in _load_existing_custom_profiles():
        cid = custom.get("id")
        if cid and cid not in seen_ids:
            manifest_file = CURR_DIR / f"audio_manifest_{cid}.json"
            voice_dir = AUDIO_DIR / cid
            clip_count = (
                len(json.loads(manifest_file.read_text(encoding="utf-8")))
                if manifest_file.exists()
                else 0
            )
            size_kb = (
                sum(f.stat().st_size for f in voice_dir.glob("*.mp3")) / 1024.0
                if voice_dir.exists()
                else 0.0
            )
            custom["clip_count"] = clip_count
            custom["size_kb"] = round(size_kb, 1)
            custom["ready"] = clip_count > 0 and size_kb > 1.0
            voices_out.append(custom)
            seen_ids.add(cid)

    # 3. Device OS Native Telugu TTS option (always available for live speech / full dictionary)
    voices_out.append(
        {
            **asdict(DEVICE_NATIVE_PROFILE),
            "manifest_asset": "",
            "audio_dir": "",
            "clip_count": 0,
            "size_kb": 0.0,
            "ready": True,
        }
    )

    # Prefer Lalitha (AI4Bharat) as default once generated; otherwise Classic offline pack
    ready_neural = [v["id"] for v in voices_out if v["engine"] in ("indic_parler_tts", "indicf5") and v["ready"]]
    default_voice_id = ready_neural[0] if ready_neural else "classic"

    catalog = {
        "schema_version": 1,
        "provider": "AI4Bharat Open-Source Telugu TTS (Indic Parler-TTS / IndicF5)",
        "colab_notebook_url": (
            "https://colab.research.google.com/github/ibex-tahr/AksharaVarnam/"
            "blob/main/data_pipeline/Generate_Indic_Telugu_Voices_Colab.ipynb"
        ),
        "default_voice_id": default_voice_id,
        "updated_at": datetime.now(timezone.utc).isoformat(),
        "voices": voices_out,
    }
    VOICE_CATALOG_PATH.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    return catalog


def _save_waveform_as_mp3(
    waveform,
    sample_rate: int,
    out_mp3: Path,
    bitrate: str = "48k",
) -> None:
    """Peak-normalize, trim excess silence, and encode waveform to compact mono MP3."""
    import numpy as np
    import soundfile as sf

    audio = np.asarray(waveform, dtype=np.float32).squeeze()
    if audio.ndim > 1:
        audio = audio.mean(axis=-1)
    if audio.size == 0:
        raise ValueError("Empty audio waveform generated")

    # Gentle silence trim keeping ~80ms padding so Telugu consonants stay crisp
    peak = float(np.max(np.abs(audio)))
    if peak > 1e-6:
        audio = audio / peak * 0.92
        thresh = 0.015
        nonzero = np.where(np.abs(audio) > thresh)[0]
        if nonzero.size > 0:
            pad = int(sample_rate * 0.08)
            start = max(0, int(nonzero[0]) - pad)
            end = min(audio.size, int(nonzero[-1]) + pad)
            audio = audio[start:end]

    out_mp3.parent.mkdir(parents=True, exist_ok=True)
    ffmpeg_bin = shutil.which("ffmpeg")
    if not ffmpeg_bin:
        raise RuntimeError(
            "ffmpeg is required to encode compact MP3 files for iPad PWA. "
            "Install with: sudo apt-get install -y ffmpeg"
        )

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_wav = Path(tmp.name)
    try:
        sf.write(str(tmp_wav), audio, sample_rate)
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-i",
                str(tmp_wav),
                "-ac",
                "1",
                "-ar",
                "24000",
                "-b:a",
                bitrate,
                str(out_mp3),
            ],
            check=True,
        )
    finally:
        tmp_wav.unlink(missing_ok=True)


def generate_with_indic_parler(
    profiles: Sequence[VoiceProfile],
    phrases: Sequence[str],
    *,
    batch_size: int = 4,
    bitrate: str = "48k",
    hf_token: Optional[str] = None,
) -> None:
    """Synthesize Telugu MP3 packs using `ai4bharat/indic-parler-tts` (Apache 2.0)."""
    import torch
    from parler_tts import ParlerTTSForConditionalGeneration
    from transformers import AutoTokenizer

    token = hf_token or os.environ.get("HF_TOKEN") or os.environ.get("HUGGING_FACE_HUB_TOKEN")
    device = "cuda:0" if torch.cuda.is_available() else "cpu"
    dtype = (
        torch.bfloat16
        if device.startswith("cuda") and torch.cuda.is_bf16_supported()
        else (torch.float16 if device.startswith("cuda") else torch.float32)
    )
    print(f"Loading ai4bharat/indic-parler-tts on {device} ({dtype})...")

    model = ParlerTTSForConditionalGeneration.from_pretrained(
        "ai4bharat/indic-parler-tts",
        torch_dtype=dtype,
        token=token,
    ).to(device)
    model.eval()

    prompt_tokenizer = AutoTokenizer.from_pretrained("ai4bharat/indic-parler-tts", token=token)
    desc_tokenizer = AutoTokenizer.from_pretrained(
        model.config.text_encoder._name_or_path,
        token=token,
    )
    sample_rate = int(model.config.sampling_rate)

    for profile in profiles:
        voice_dir = AUDIO_DIR / profile.id
        voice_dir.mkdir(parents=True, exist_ok=True)
        manifest_path = CURR_DIR / f"audio_manifest_{profile.id}.json"

        manifest: Dict[str, str] = {}
        if manifest_path.exists():
            try:
                manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
            except Exception:
                manifest = {}

        pending: List[str] = []
        for phrase in phrases:
            fname = phrase_filename(phrase)
            rel_path = f"assets/audio/{profile.id}/{fname}"
            mp3_path = voice_dir / fname
            if mp3_path.exists() and mp3_path.stat().st_size > 500:
                manifest[phrase] = rel_path
            else:
                pending.append(phrase)

        print(
            f"\n[{profile.id}] {profile.name} ({profile.speaker}) — "
            f"{len(phrases) - len(pending)} cached, {len(pending)} to generate"
        )
        t0 = time.time()

        def _synth_single(text: str) -> None:
            desc_ids = desc_tokenizer(profile.caption, return_tensors="pt").to(device)
            # Single Aksharas pronounce even more clearly with a subtle period pause
            tts_text = f"{text}." if len(text) <= 3 else text
            prompt_ids = prompt_tokenizer(tts_text, return_tensors="pt").to(device)
            with torch.inference_mode():
                gen = model.generate(
                    input_ids=desc_ids.input_ids,
                    attention_mask=desc_ids.attention_mask,
                    prompt_input_ids=prompt_ids.input_ids,
                    prompt_attention_mask=prompt_ids.attention_mask,
                )
            wav = gen.float().cpu().numpy().squeeze()
            fname = phrase_filename(text)
            _save_waveform_as_mp3(wav, sample_rate, voice_dir / fname, bitrate=bitrate)
            manifest[text] = f"assets/audio/{profile.id}/{fname}"

        effective_batch = max(1, batch_size if device.startswith("cuda") else 1)
        completed = 0

        for idx in range(0, len(pending), effective_batch):
            chunk = pending[idx : idx + effective_batch]
            if len(chunk) == 1:
                _synth_single(chunk[0])
                completed += 1
            else:
                try:
                    captions = [profile.caption] * len(chunk)
                    tts_texts = [f"{t}." if len(t) <= 3 else t for t in chunk]
                    desc_inputs = desc_tokenizer(
                        captions, return_tensors="pt", padding=True
                    ).to(device)
                    prompt_inputs = prompt_tokenizer(
                        tts_texts, return_tensors="pt", padding=True
                    ).to(device)
                    with torch.inference_mode():
                        gen, audios_length = model.generate(
                            input_ids=desc_inputs.input_ids,
                            attention_mask=desc_inputs.attention_mask,
                            prompt_input_ids=prompt_inputs.input_ids,
                            prompt_attention_mask=prompt_inputs.attention_mask,
                            return_dict_in_generate=False,
                            output_scores=False,
                        ), None
                    # Slice each generated audio cleanly; fall back to single if ragged lengths
                    if gen.ndim == 2 and gen.shape[0] == len(chunk):
                        for b_idx, text in enumerate(chunk):
                            wav = gen[b_idx].float().cpu().numpy().squeeze()
                            fname = phrase_filename(text)
                            _save_waveform_as_mp3(
                                wav, sample_rate, voice_dir / fname, bitrate=bitrate
                            )
                            manifest[text] = f"assets/audio/{profile.id}/{fname}"
                            completed += 1
                    else:
                        for text in chunk:
                            _synth_single(text)
                            completed += 1
                except Exception as exc:
                    print(f"  Batch fallback ({exc}); synthesizing chunk item-by-item...")
                    for text in chunk:
                        _synth_single(text)
                        completed += 1

            if completed % 25 == 0 or completed == len(pending):
                manifest_path.write_text(
                    json.dumps(dict(sorted(manifest.items())), ensure_ascii=False, indent=2),
                    encoding="utf-8",
                )
                elapsed = max(0.1, time.time() - t0)
                rate = completed / elapsed
                eta = (len(pending) - completed) / max(rate, 0.01)
                print(
                    f"  [{profile.id}] {completed}/{len(pending)} clips "
                    f"({rate:.2f} clips/s, ETA ~{eta / 60:.1f} min)"
                )

        manifest_path.write_text(
            json.dumps(dict(sorted(manifest.items())), ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        ensure_pubspec_audio_dir(profile.id)

    sync_voice_catalog(profiles)


def generate_with_indicf5(
    profile: VoiceProfile,
    phrases: Sequence[str],
    *,
    ref_audio_path: Path,
    ref_text: str,
    bitrate: str = "48k",
    hf_token: Optional[str] = None,
) -> None:
    """Synthesize a custom reference voice pack via `ai4bharat/IndicF5` (MIT)."""
    import numpy as np
    from transformers import AutoModel

    if not ref_audio_path.exists():
        raise FileNotFoundError(f"Reference audio not found: {ref_audio_path}")

    token = hf_token or os.environ.get("HF_TOKEN") or os.environ.get("HUGGING_FACE_HUB_TOKEN")
    print("Loading ai4bharat/IndicF5...")
    model = AutoModel.from_pretrained("ai4bharat/IndicF5", trust_remote_code=True, token=token)

    voice_dir = AUDIO_DIR / profile.id
    voice_dir.mkdir(parents=True, exist_ok=True)
    manifest_path = CURR_DIR / f"audio_manifest_{profile.id}.json"
    manifest: Dict[str, str] = (
        json.loads(manifest_path.read_text(encoding="utf-8")) if manifest_path.exists() else {}
    )

    for idx, phrase in enumerate(phrases, 1):
        fname = phrase_filename(phrase)
        out_mp3 = voice_dir / fname
        rel_path = f"assets/audio/{profile.id}/{fname}"
        if out_mp3.exists() and out_mp3.stat().st_size > 500:
            manifest[phrase] = rel_path
            continue
        audio = model(phrase, ref_audio_path=str(ref_audio_path), ref_text=ref_text)
        if getattr(audio, "dtype", None) == np.int16:
            audio = audio.astype(np.float32) / 32768.0
        _save_waveform_as_mp3(audio, 24000, out_mp3, bitrate=bitrate)
        manifest[phrase] = rel_path
        if idx % 20 == 0 or idx == len(phrases):
            manifest_path.write_text(
                json.dumps(dict(sorted(manifest.items())), ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
            print(f"  [{profile.id}] {idx}/{len(phrases)} clips")

    ensure_pubspec_audio_dir(profile.id)
    sync_voice_catalog([profile])


def parse_args(argv: Optional[Sequence[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate AI4Bharat Indic Parler-TTS / IndicF5 Telugu voice packs for AksharaVarnam."
    )
    parser.add_argument(
        "--sync-catalog",
        action="store_true",
        help="Scan local audio assets and update app/assets/curriculum/voice_catalog.json without running TTS.",
    )
    parser.add_argument(
        "--engine",
        choices=("parler", "indicf5"),
        default="parler",
        help="AI4Bharat TTS model engine to use (default: parler).",
    )
    parser.add_argument(
        "--voices",
        default="indic_lalitha,indic_prakash",
        help=(
            "Comma-separated voice IDs for parler engine "
            f"({', '.join(PROFILE_BY_ID.keys())}, or 'all')."
        ),
    )
    parser.add_argument(
        "--scope",
        choices=("padya", "core", "all"),
        default="core",
        help="Phrase set to synthesize: padya (8 poems), core (534 curriculum clips), or all (+ dictionary).",
    )
    parser.add_argument(
        "--include-dictionary",
        type=int,
        default=0,
        help="Number of top everyday Telugu dictionary words to synthesize in addition to core curriculum.",
    )
    parser.add_argument("--batch-size", type=int, default=4, help="GPU batch size for Indic Parler-TTS.")
    parser.add_argument("--bitrate", default="48k", help="Output MP3 bitrate (default: 48k mono 24kHz).")
    parser.add_argument("--dry-run", action="store_true", help="Print planned voices & clip counts and exit.")
    # IndicF5 custom reference voice options
    parser.add_argument("--voice-id", default="indicf5_custom", help="Custom voice ID for indicf5.")
    parser.add_argument("--voice-name", default="Custom Telugu Voice", help="Display name for indicf5.")
    parser.add_argument("--voice-te", default="స్వంత తెలుగు స్వరం", help="Telugu display name for indicf5.")
    parser.add_argument("--ref-audio", type=Path, help="5-10s clean reference WAV path for indicf5.")
    parser.add_argument("--ref-text", default="", help="Exact transcript of --ref-audio for indicf5.")
    return parser.parse_args(argv)


def main(argv: Optional[Sequence[str]] = None) -> None:
    args = parse_args(argv)
    if args.sync_catalog:
        catalog = sync_voice_catalog()
        ready = [v["id"] for v in catalog["voices"] if v["ready"]]
        print(
            f"Synced {VOICE_CATALOG_PATH} ({len(catalog['voices'])} voices, "
            f"ready: {ready}, default: {catalog['default_voice_id']})"
        )
        return

    phrases = collect_phrases_for_scope(args.scope, include_dictionary=args.include_dictionary)
    total_chars = sum(len(p) for p in phrases)

    if args.engine == "parler":
        if args.voices.strip().lower() == "all":
            selected = list(CURATED_PARLER_PROFILES)
        else:
            ids = [v.strip() for v in args.voices.split(",") if v.strip()]
            unknown = [v for v in ids if v not in PROFILE_BY_ID]
            if unknown:
                raise SystemExit(
                    f"Unknown voice IDs: {unknown}. Valid: {', '.join(PROFILE_BY_ID.keys())}"
                )
            selected = [PROFILE_BY_ID[v] for v in ids]

        print(
            f"AI4Bharat Indic Parler-TTS plan: {len(selected)} voice(s) x {len(phrases)} phrases "
            f"({total_chars:,} Telugu chars/voice)"
        )
        for p in selected:
            print(f"  • {p.id:20s} | {p.name:24s} | Speaker={p.speaker}")
        if args.dry_run:
            return

        generate_with_indic_parler(
            selected,
            phrases,
            batch_size=args.batch_size,
            bitrate=args.bitrate,
        )
        return

    # IndicF5 custom voice synthesis
    if not args.ref_audio or not args.ref_text.strip():
        raise SystemExit("--engine indicf5 requires both --ref-audio <wav> and --ref-text '<transcript>'")

    custom_profile = VoiceProfile(
        id=args.voice_id,
        name=args.voice_name,
        telugu_name=args.voice_te,
        gender="neutral",
        style_tag="IndicF5 Reference",
        engine="indicf5",
        model_id="ai4bharat/IndicF5",
        speaker=args.voice_name,
        caption="",
        description="Custom native Telugu voice synthesized with AI4Bharat IndicF5 (MIT).",
    )
    print(f"AI4Bharat IndicF5 plan: {custom_profile.id} x {len(phrases)} phrases ({total_chars:,} chars)")
    if args.dry_run:
        return
    generate_with_indicf5(
        custom_profile,
        phrases,
        ref_audio_path=args.ref_audio,
        ref_text=args.ref_text.strip(),
        bitrate=args.bitrate,
    )


if __name__ == "__main__":
    main()
