# AksharaVarnam (అక్షరవర్ణం) — Grade 1–10 Telugu Self-Learning App

An offline-first, cross-device **Flutter** app & **iPadOS/macOS Safari PWA** for self-learning Telugu reading, writing, and grammar across **Grades 1–10** (aligned with AP SCERT *Telugu Thota* & *Sadhana* progression).

## Install as an App on iPad or Mac (PWA — Option 3)
1. Open **https://ibex-tahr.github.io/AksharaVarnam/** in **Safari**.
2. On **iPad:** tap **Share → Add to Home Screen** (runs full-screen with Apple Pencil support and persistent local progress).
3. On **Mac:** in Safari choose **File → Add to Dock** (or Chrome → **Install App**).

## Features Implemented Across All Phases
- **Persistent Progress & Resume (`Continue Where You Left Off`):** Automatically saves your active tab, Grade 1–10 mastered nodes, partially solved Crossword Akshara cells, 4-skill scores, daily streak, XP, FSRS memory cards, Teacher assignments, and custom published content locally on-device—plus 1-tap JSON Backup/Restore across devices.
- **30-Node Grade 1–10 Learning Graph (`LG-01`–`LG-30`):** Interactive skill tree (`తెలుగు తోట`) with adaptive tracks (*Beginner*, *Heritage*, *Intermediate*).
- **Script & 4-Line Handwriting Lab:** Tap-to-speak Varnamala (`te-IN` TTS), 15-form Gunintalu Matrix, AP SCERT numbered-box *Padabandham* word builder, and guided 4-line Handwriting Canvas with local stroke scoring.
- **Fun Games & Grade 3–10 Grammar Labs:**
  - **5-Level Telugu Akshara Crosswords (`పదకేళి`)** with tap-friendly Akshara Tile Bank (no Telugu OS keyboard needed).
  - **4-Mode Match Picture to Word (`చిత్రం–పదం`)** including minimal-pair traps (`కల/కాలం`, `కప్ప/కప్పు`), action/tense scenes, idioms, and live Publisher-released cards.
  - **Akshara Rain (`అక్షర వర్షం`)** audio-catch arcade.
  - **Sentence Train (`వాక్య రైలు` — SOV & Vibhakti)**, **Sandhi Ninja (`సంధి నింజా`)**, **Spoken vs. Formal Verb Conjugations**, and **Chandassu & Alankaram** labs.
- **4-Skill Mastery Gate Tests (`చతుర్విధ పరీక్షలు`):** Pronunciation, Reading, Listening, and Matching with Akshara syllable breakdown and weighted rubric unlocking.
- **6-Role Platform & Content Publishing Workflow (`AI & Roles` tab):**
  - **Student (`విద్యార్థి`), Parent (`తల్లిదండ్రులు`), Teacher (`ఉపాధ్యాయుడు`), Content Creator (`రచయిత`), Validator (`పరిశీలకుడు`), Publisher (`ప్రచురణకర్త`)**.
  - Full **Create → Validate → Publish Live** governance pipeline with live Akshara validation.
- **AI Co-Pilot, Telugu Lens & FastAPI Backend (`backend/`):** Offline morphological/Sandhi/Vibhakti analyzer in-app + containerized FastAPI backend (`backend/main.py`) with Gemini multimodal endpoints, SQLite progress sync, and server-side RBAC.

## Local Development & Verification
```bash
# 1. Regenerate & verify Grade 1–10 curriculum & 5-level crosswords
python3 data_pipeline/build_seed_data.py
python3 backend/test_backend.py

# 2. Analyze, test, and build the iPad/Web PWA
cd app
flutter pub get
flutter analyze
flutter test
flutter build web --release --base-href "/AksharaVarnam/"
```
