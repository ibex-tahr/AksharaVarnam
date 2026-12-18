# AksharaVarnam (అక్షరవర్ణం) — Grade 1–10 Telugu Self-Learning App

An offline-first, cross-device **Flutter** application (Android, iOS, Web, Desktop) for self-learning Telugu reading, writing, and grammar across **Grades 1–10** (aligned with AP SCERT *Telugu Thota* & *Sadhana* progression).

## Project Structure
- `docs/` — Product plan, technical architecture, and Grade 1–10 Learning Graph / Games / 4-Skill Test specs.
- `data_pipeline/` — Python Telugu Akshara syllable tokenizer, procedural 5-level Akshara Crossword generator, curriculum seed builder, and unit tests.
- `app/` — Multi-platform Flutter app (`Android`, `iOS`, `Web`, `Linux`):
  - **Learning Graph (`LG-01`–`LG-30`):** Interactive 30-node Grade 1–10 skill tree + adaptive tracks (*Beginner*, *Heritage*, *Intermediate*).
  - **Script & Write Lab:** Varnamala explorer with Telugu TTS (`te-IN`), 15-form Gunintalu Matrix, AP SCERT *Padabandham* box combinatorics, and 4-line guided Handwriting Canvas.
  - **Games Hub:** 5-level Telugu Akshara Crosswords (`పదకేళి`) and 4-mode Match Picture-to-Word (`చిత్రం–పదం`, including minimal-pair traps).
  - **4-Skill Assessment Engine:** Pronunciation, Reading, Listening, and Matching gate tests integrated with **FSRS** spaced repetition.

## Quick Commands

### Regenerate & Verify Curriculum Seed Data
```bash
cd data_pipeline
python3 build_seed_data.py
```

### Run Flutter Analysis & Tests
```bash
cd app
flutter pub get
flutter analyze
flutter test
```
