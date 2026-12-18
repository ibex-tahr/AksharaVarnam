# Telugu Self-Learning App — Product Plan, Curriculum Roadmap & Technical Architecture

> [!NOTE]
> **Working Name Ideas:** **Akshara (అక్షర)**, **Varnam (వర్ణం)**, or **TeluguSetu (తెలుగుసేతు)**. This blueprint defines the product vision, adaptive pedagogy, cross-device Flutter architecture, and phased roadmap before scaffolding the codebase.

---

## 1. Product Vision & Core Pillars

Build an **offline-first, cross-device Telugu learning app** in Flutter (iOS, Android, Web, Desktop) that takes a learner from zero knowledge—or spoken heritage fluency—to confidently **reading, writing, and understanding Telugu grammar**, enhanced by native device sensors and multimodal AI.

| Pillar | What It Solves | Key Differentiator |
| :--- | :--- | :--- |
| **1. Script & Handwriting Mastery** | Learning Telugu's curved abugida (అచ్చులు, హల్లులు, గుణింతాలు, ఒత్తులు) | Visual stroke-family grouping, animated stroke guides, stylus/touch canvas with instant geometric + AI feedback |
| **2. Structured Modern Grammar** | Understanding SOV order, విభక్తులు (cases), verb PNG agreement, and సంధులు | Teaches modern **వ్యావహారిక తెలుగు (everyday Telugu)** first with explicit toggles to **గ్రాంథిక/వార్తా (formal/news)** forms |
| **3. Adaptive Learning Paths** | Beginners and heritage speakers have opposite bottlenecks | Diagnostic placement routes beginners through phonics+script and heritage speakers through rapid decoding, spelling accuracy, and formal grammar |
| **4. Native + AI Co-Pilot** | Self-learners lack a live teacher to check handwriting, accent, or real-world signs | Hybrid on-device + cloud AI for handwriting critique, pronunciation coaching, interactive grammar explanations, and Camera OCR |
| **5. Offline-First Retention** | Consistent daily practice without requiring constant internet | Local SQLite curriculum + **FSRS (Free Spaced Repetition Scheduler)** + bundled phoneme audio |

---

## 2. Adaptive Learner Journeys

Upon first launch, a 3-minute diagnostic (or manual track selection) places the learner into an adaptive path while allowing free exploration of any module.

```mermaid
flowchart TD
    Start["Onboarding & Diagnostic"] --> Q1{"Can you understand spoken Telugu?"}
    Q1 -->|No| T1["Track A: Complete Beginner"]
    Q1 -->|Yes| Q2{"Can you read Telugu words with Gunintalu & Ottulu?"}
    Q2 -->|No / Slowly| T2["Track B: Heritage Reader-Writer"]
    Q2 -->|Yes| T3["Track C: Grammar & Fluency Builder"]

    T1 --> M1["Phonetics + Stroke Families + Transliteration"]
    M1 --> M2["Core Vocabulary + Basic SOV Sentences"]
    M2 --> M3["Gunintalu & Ottulu + Everyday Grammar"]

    T2 --> H1["Accelerated Script via Familiar Spoken Words"]
    H1 --> H2["Spelling Precision: Short/Long, Retroflex/Dental, Aspirates"]
    H2 --> H3["Ottulu Fluency + Written vs Spoken Grammar"]

    T3 --> G1["Deep Grammar: Vibhakti, Participles, Sandhi & Samasa"]
    G1 --> G2["Real-World Reading, Camera OCR & AI Free-Writing"]

    M3 --> Shared["Unified Mastery: FSRS Reviews + AI Tutor + Camera Lens"]
    H3 --> Shared
    G2 --> Shared
```

### Adaptive Controls Available Anytime
- **Transliteration Scaffolding (Fade-Out):** `Full (ISO / Phonetic)` → `On Tap` → `Hidden` (auto-fades as mastery rises).
- **Register Toggle:** Compare **Spoken (వ్యావహారికం)** (e.g., *వస్తున్నాను / వస్తాను*) vs **Formal/News (ప్రామాణికం)** side-by-side.
- **Script Font Switcher:** Toggle between **Print** (`Noto Sans Telugu`), **Book/Serif** (`Noto Serif Telugu`), and **Handwriting Style** so learners aren't tripped up by real-world font variations.

---

## 3. AP SCERT-Aligned Telugu Curriculum Roadmap (`తెలుగు తోట` & `సాధన`)

Our curriculum directly follows the proven **AP SCERT Telugu Thota (`తెలుగు తోట`) + Sadhana Workbook (`సాధన అభ్యాసిక`)** progression from **Class 1 through Class 5+**. Instead of dry rote alphabetical memorization (`అ ఆ ఇ ఈ...`) before reading a single word, AP SCERT introduces **2–3 target letters per lesson through rhythmic rhymes (`గేయాలు`) and anchor words**, immediately reinforcing them through cumulative **Padabandham (`పదబంధం`)** word-building drills.

### The AP SCERT 4-Step Interactive Lesson Loop (Mapped to App Widgets)
Every script & early-reading lesson mirrors the exact **Textbook + Sadhana Workbook** flow:
1. **వినండి – మాట్లాడండి (Listen & Speak):** Audio rhyme playback (`గేయం`) + interactive picture-talk prompt (`చిత్రం చూడండి – మాట్లాడండి`) evaluated by the **AI Speaking Coach**.
2. **చదవండి (Read & Decode):**
   - **Word Spotter:** Tap/circle the anchor word inside the rhyme and short sentences.
   - **Varnamala Locator:** Highlight the lesson's letters on the full alphabet map.
   - **Indexed Box Combinatorics (`గళ్ళలో అక్షరాలు`):** Combine numbered letter tiles (e.g., Box 1=`ప`, Box 2=`డ`, Box 3=`వ` → `1+2+3 = పడవ`, `3+2 = వడ`).
   - **Padabandham (`పదబంధం 1–9`):** Cumulative word-building sprints using *only* unlocked letters.
3. **రాయండి (Trace & Write — Handwriting Canvas):**
   - Directional dot-to-dot stroke tracing (`గుర్తుల ఆధారంగా చుక్కలను కలుపుతూ`).
   - Ruled-line writing (`గీతల్లో అందంగా రాయండి`) with offline geometric scoring + ML Kit Digital Ink + AI critique.
4. **సాధన & స్వీయ మూల్యాంకనం (Digital Sadhana Workbook & Self-Check):**
   - Picture ↔ Word matching, letter color-coding grids, word-maze pathfinding, and dictation self-assessment feeding directly into the **FSRS** review queue.

---

### Level 1 — AP SCERT Class 1 (`తెలుగు తోట - 1` & `సాధన - 1`: Varnamala & Gunintalu Intro)
Covers Semester 1 & Semester 2 (9 Chapters, 18 mini-units + `పదబంధం 1–9`):

| Chapter | Textbook Lessons (Semester 1 & 2) | Core Letters / Focus | Sample Anchor & Padabandham Words |
| :--- | :--- | :--- | :--- |
| **Ch. 1** | **పడవ**, **చందమామ రావె** | `ప, డ, వ` → `న, స` | పడవ, వడ, పనస, వస, నడక |
| **Ch. 2** | **మేలుకొలుపు**, **ఉడత ఉడత హూచ్** | `గ, ం` → `ఉ, త` | గంప, పగ, ఉడత, తల, గద |
| **Ch. 3** | **తకధిమితోం**, **అరక** | `బ, ల` → `అ, ర, క` | తబల, బలపం, అరక, అర, కరకర |
| **Ch. 4** | **ఊహల ఊయల**, **బావా బావా పన్నీరు** | `ఊ, య`, `చ, మ` & core vowels/consonants | ఊయల, కమలం, చదరం, మర |
| **Ch. 5** | **ఆట**, **జడ – దండ** | `ఆ, ట`, `జ, ద` | ఆట, పాట, జడ, దండ, దడ |
| **Ch. 6** | **ఇల్లు – ఈగ**, **ఎలుకమ్మ** | `ఇ, ఈ`, `ఎ, ఏ, ఐ` | ఇల్లు, ఈగ, ఎలుక, ఏడు, ఐదు |
| **Ch. 7** | **అమ్మ ఒడి**, **మేఘం – ఛత్రం** | `ఒ, ఓ, ఔ` + Aspirates (`మహాప్రాణాలు`: ఖ, ఘ, ఛ, ఝ...) | ఒడి, ఓడ, ఔషధం, మేఘం, ఛత్రం |
| **Ch. 8** | **పాఠశాల పండుగ**, **శుభదాయిని** | Remaining consonants (`ఠ, ఢ, ణ, థ, ధ, ఫ, భ, శ, ష, హ, ళ, క్ష, ఋ`) | పాఠశాల, ఫలం, శంఖం, హంస |
| **Ch. 9** | **గలగల మాటలు**, **గుణింతాలం** | Full **వర్ణమాల** order + reduplicatives + **గుణింత గుర్తులు** intro | గలగల, కిలకిల, చకచక + తలకట్టు to విసర్గ |

> [!TIP]
> **Adaptive Fast-Track for Heritage Speakers:** Heritage learners who already understand the spoken rhymes can toggle **"Rapid Script Mode"** to jump straight into `పదబంధం` decoding, minimal-pair listening drills (dental vs. retroflex `త/ట, ద/డ, న/ణ, ల/ళ`; aspirates `క/ఖ, గ/ఘ, ప/ఫ`), and dictation.

---

### Level 2 — AP SCERT Class 2 (`తెలుగు తోట - 2` & `సాధన - 2`: Gunintalu & Ottulu Mastery)
- **Bridge (`సంసిద్ధత పాఠాలు`):** 4-week readiness review of Class 1 Varnamala & Gunintapu Gurthulu.
- **Part A — Complete Gunintalu (`గుణింతాలు`) Fluency (Chapters 1–3):**
  - *Ch. 1:* **వాన, చిలకల్లారా చిలకల్లారా!** | *Ch. 2:* **పూచినపూలు, పరుగు పందెం** | *Ch. 3:* **కొంటెకోతి, ఏ ఊరెళదాం**
  - Interactive **Gunintalu Matrix** covering regular forms + irregular/shape-shifting letters (`క, మ, య, వ, జ, హ, స, ప`).
- **Part B — Complete Ottulu (`ఒత్తులు`: ద్విత్వాక్షరాలు & సంయుక్తాక్షరాలు) (Chapters 4–9):**
  - *Ch. 4:* **అప్పడాలు–బజ్జీలు, సబ్బుబిళ్ళ** | *Ch. 5:* **చిచ్చుబుడ్డి, అరటి చెట్టు** | *Ch. 6:* **అద్దాలబస్సు, కొయ్యగుర్రం**
  - *Ch. 7:* **మొక్కజొన్న, అమ్మమ్మగారిల్లు** | *Ch. 8:* **పాపనవ్వు, ఒత్తులబుట్ట** | *Ch. 9:* **మ్యావ్ మ్యావ్!, కాలచక్రం**
  - Grouped in the app's **Ottulu Trainer** into 3 cognitive tiers: (1) Miniature twins (`గ్గ, జ్జ, డ్డ`), (2) Headless forms dropping talakattu (`ప్ప, బ్బ, శ్శ`), and (3) Distinct shapes (`క్క, త్త, న్న, మ్మ, య్య, ర్ర, ల్ల, వ్వ`).

---

### Level 3–5 — AP SCERT Classes 3, 4 & 5 (`తెలుగు తోట - 3, 4, 5`: Grammar & Fluency)
Combines graded stories, cultural essays, classic moral verses (**పద్యరత్నాలు** — Sumati/Vemana), and official AP SCERT **భాషాంశాలు (Textual Grammar)** paired with modern spoken **వ్యావహారిక తెలుగు** explanations:

| Grade | Representative AP SCERT Chapters | Core Grammar (`వ్యాకరణం / భాషాంశాలు`) & App Labs |
| :--- | :--- | :--- |
| **Class 3** (`తెలుగు తోట - 3`) | తెలుగు తల్లి, మర్యాద చేద్దాం, మంచి బాలుడు, నా బాల్యం, పొడుపు–విడుపు, మేమే మేక పిల్ల, పద్యరత్నాలు, మా వూరి ఏరు, తొలిపండుగ | **భాషాభాగాలు** intro (నామవాచకం, సర్వనామం, విశేషణం, క్రియ), **వచనాలు** (ఏకవచనం/బహువచనం `-లు`), వ్యతిరేక పదాలు, **విరామ చిహ్నాలు** (`. , ? !`), **SOV Sentence Tile Builder**, politeness (`నువ్వు/మీరు`, `మనం vs. మేము`) |
| **Class 4** (`తెలుగు తోట - 4`) | గాంధీ మహాత్ముడు, గోపాల్ తెలివి, దేశమును ప్రేమించుమన్నా…, పరివర్తన, సత్యమహిమ, ముగ్గుల్లో సంక్రాంతి, పద్యరత్నాలు, బారిష్టర్ పార్వతీశం, రాజు–కవి | **కాలాలు** (భూత, వర్తమాన, భవిష్యత్ కాలాలు + PNG verb agreement), **లింగాలు** (పుంలింగం, స్త్రీలింగం, నపుంసకలింగం), అవ్యయాలు, పర్యాయపదాలు, negation (`కాదు vs. లేదు`), **Verb Conjugation Sandbox** |
| **Class 5+** (`తెలుగు తోట - 5` & Bridge) | ఏ దేశమేగినా, సాయం, కొండవాగు, జయగీతం, తోలుబొమ్మలాట, పెన్నేటి పాట, పద్యరత్నాలు, ఇటీజ్ పండుగ, తరిగొండ వెంగమాంబ, మంచి బహుమతి | **విభక్తి ప్రత్యయాలు** (all 8 cases + dative-subject *నాకు తెలుసు/ఇష్టం*), **తెలుగు & సంస్కృత సంధులు** (అత్వ, ఇత్వ, ఉత్వ, సవర్ణదీర్ఘ, గుణ), **సమాసాలు**, కర్త–కర్మ–క్రియ, సామాన్య/సంయుక్త/సంశ్లిష్ట వాక్యాలు, participles (`-ఇ, -తే, -ఇనా`), ప్రకృతి–వికృతి, జాతీయాలు & సామెతలు |

> [!NOTE]
> **Copyright & Textbook Companion Strategy:** To keep the app legally distributable on iOS/Android/Web stores, bundled lessons use **original open-licensed rhymes, vector illustrations, and audio** structured 1-to-1 with the AP SCERT chapter sequence and target letter sets. Additionally, **"Textbook Companion Mode"** lets learners import their own AP SCERT PDFs or scan physical textbook/workbook pages with **Telugu Lens (Camera OCR)** to study directly alongside school books. (Note: many AP SCERT PDFs use legacy non-Unicode **Anu Script** font encoding, so our `data_pipeline/` will include a Vision OCR / Anu-to-Unicode converter for local user-imported PDFs.)

---

## 4. Native & AI Capabilities Matrix

> [!IMPORTANT]
> **Critical Platform Engineering Finding (Telugu OCR):** Standard on-device **Google ML Kit Text Recognition v2** supports Latin, Devanagari, Chinese, Japanese, and Korean—it does **not** natively support Telugu script. Meanwhile, **ML Kit Digital Ink Recognition** *does* support Telugu (`te`) offline on iOS & Android. Our architecture handles this cleanly using a hybrid on-device + cloud multimodal strategy.

| Capability | iOS & Android (Native) | Web & Desktop (Flutter) | Offline Support |
| :--- | :--- | :--- | :--- |
| **Handwriting Canvas** | `CustomPainter` + Apple Pencil / S-Pen pressure, velocity & haptic feedback | Mouse, trackpad, touch & pen stylus input | 100% Offline |
| **Stroke Order & Shape Scoring** | Local SVG path reference + normalized stroke matching (DTW/Frechet) + **ML Kit Digital Ink (`te`)** | Local SVG path reference + normalized stroke matching | 100% Offline |
| **AI Handwriting Coach** | Sends canvas snapshot + target glyph to **Multimodal AI (Gemini)** for specific stroke/proportion critique | Same via Backend AI Gateway | Online |
| **Audio & Pronunciation Output** | Bundled native-speaker studio audio packs for all glyphs/core words + `flutter_tts` (`te-IN`) for dynamic sentences | Bundled audio packs + Web Speech API / Cloud TTS cached locally | Core 100% Offline |
| **Speech Recognition & Accent Coaching** | `speech_to_text` (`te-IN`) for instant check + raw audio clip to **Multimodal AI** for phonetic feedback (retroflex vs. dental, aspiration) | Browser Web Speech / `record` audio clip → Multimodal AI | Basic STT OS-dependent; AI coaching online |
| **AI Grammar & Sentence Tutor** | Streaming structured JSON via Backend AI Gateway (morphological word breakdown, custom drills, roleplay) | Same | Cached explanations offline; live chat online |
| **Camera OCR ("Telugu Lens")** | `camera` + cropper → **Gemini Vision / Cloud Vision API** (reads Telugu + segments words + explains grammar) + optional `tesseract` (`tel.traineddata`) offline fallback | Image upload / webcam capture → Backend Vision API | Online (optional offline print OCR on mobile) |
| **Spaced Repetition (SRS)** | Local SQLite via `drift` running **FSRS** algorithm | `drift` on SQLite WASM / IndexedDB (Web) & SQLite (Desktop) | 100% Offline |

---

## 5. Technical Architecture

### High-Level System Architecture

```mermaid
flowchart LR
    subgraph Client["Flutter Cross-Platform App (iOS / Android / Web / Desktop)"]
        UI["Presentation Layer (Riverpod + GoRouter + Telugu Typography)"]
        Domain["Domain Engines (Curriculum, FSRS Scheduler, Stroke Scorer, Adaptive Router)"]
        LocalDB["Local Data (Drift SQLite + Bundled Audio/SVG Assets)"]
        Native["Native Adapters (ML Kit Digital Ink, Camera, Audio/TTS, Mic, Haptics)"]
        UI --> Domain
        Domain --> LocalDB
        Domain --> Native
    end

    subgraph Cloud["Lightweight Backend Gateway (BFF)"]
        API["API Gateway (Auth, Rate Limits, Caching)"]
        AIOrch["AI Orchestrator (Structured Prompts + Curriculum Context)"]
        Sync["Optional Cloud Sync (Progress & FSRS State)"]
        API --> AIOrch
        API --> Sync
    end

    subgraph Providers["External AI Services"]
        Gemini["Gemini Multimodal API (Text, Vision OCR, Handwriting Critique, Audio Coaching)"]
        CloudTTS["Neural Telugu TTS (On-Demand Dynamic Sentences)"]
    end

    Domain <-->|HTTPS JSON / Audio / Image| API
    AIOrch --> Gemini
    AIOrch --> CloudTTS
```

> [!TIP]
> **Why a Lightweight Backend Gateway (BFF)?** Never embed AI API keys inside a distributed Flutter app binary. A thin gateway (e.g., Cloud Run or Firebase Functions) secures keys, caches common grammar explanations and TTS clips to slash costs, enforces per-user quotas, and keeps the client swappable across AI models.

### Recommended Flutter Stack
- **Architecture Pattern:** Feature-first Clean Architecture (`presentation` / `domain` / `data`)
- **State Management & DI:** `flutter_riverpod` + `riverpod_annotation`
- **Routing:** `go_router` (deep linking across web & mobile)
- **Local Database:** `drift` (`sqlite3_flutter_libs` on mobile/desktop, `drift/wasm` on Web)
- **Spaced Repetition:** Pure Dart implementation of **FSRS-5** (`fsrs` package or custom tested module)
- **Handwriting & Vector Strokes:** `CustomPainter` + `perfect_freehand` (natural calligraphy ink) + `path_parsing` (SVG stroke paths) + `google_mlkit_digital_ink_recognition` (guarded behind platform interface)
- **Audio & Speech:** `just_audio` (bundled studio clips), `flutter_tts`, `record` (cross-platform mic capture for AI pronunciation feedback), `speech_to_text`
- **Camera & Media:** `camera`, `image_picker`, `image_cropper`
- **Typography:** Bundled `Noto Sans Telugu` & `Noto Serif Telugu` with automated golden tests verifying complex Gunintalu + Ottulu ligature rendering (HarfBuzz shaping)

### Core Local Data Schema (Drift / SQLite)

```mermaid
erDiagram
    LEARNER_PROFILE ||--o{ REVIEW_CARD : tracks
    LEARNER_PROFILE ||--o{ LESSON_PROGRESS : completes
    TEXTBOOK_UNIT ||--|{ LESSON : contains
    LESSON ||--|{ SADHANA_ACTIVITY : has
    GLYPH ||--o{ REVIEW_CARD : schedules
    WORD ||--o{ REVIEW_CARD : schedules
    GRAMMAR_RULE ||--o{ REVIEW_CARD : schedules

    LEARNER_PROFILE {
        string id PK
        string track "beginner | heritage | intermediate"
        int current_grade "1..5"
        string transliteration_mode "full | tap | hidden"
        string register_pref "spoken | formal | both"
        int daily_goal_minutes
    }

    TEXTBOOK_UNIT {
        string id PK
        int grade_level "1..5 (AP SCERT Telugu Thota)"
        int semester "1 | 2"
        int chapter_num
        string title_te "e.g. పడవ, చందమామ రావె"
        string target_letters_json "e.g. [ప, డ, వ]"
        int padabandham_num "1..9"
    }

    SADHANA_ACTIVITY {
        string id PK
        string lesson_id FK
        string activity_type "rhyme | picture_talk | word_spot | box_combo | trace | maze | match | dictation"
        string payload_json
    }

    GLYPH {
        string id PK
        string char "e.g. అ, ప, పి, ప్ప"
        string category "achulu | hallulu | gunintam | ottu"
        int introduced_in_chapter
        string ipa
        string transliteration
        string svg_strokes_json
        string audio_asset_path
    }

    WORD {
        string id PK
        string telugu_script
        string spoken_variant
        string transliteration
        string english_meaning
        string morphemes_json "root + sandhi + vibhakti"
        string audio_asset_path
    }

    REVIEW_CARD {
        string id PK
        string item_type "glyph | word | grammar"
        string item_id FK
        float stability
        float difficulty
        datetime due_at
        int reps
        int lapses
        string state "new | learning | review | relearning"
    }
```

### Proposed Repository Layout

```text
telugu_app/
├── docs/                           # Curriculum specs, Grade 1–10 Learning Graph, ADRs
├── data_pipeline/                  # Python scripts: Akshara tokenizer, Crossword generator, Anu→Unicode helper, SQLite seeder
├── app/                            # Flutter application (iOS, Android, Web, Desktop)
│   ├── assets/
│   │   ├── fonts/                  # NotoSansTelugu, NotoSerifTelugu
│   │   ├── curriculum/             # Seed SQLite DB (Grades 1–10 Learning Graph + Crosswords + SVG strokes)
│   │   ├── images/                 # Vector illustrations for Picture–Word matching & Telugu Garden rewards
│   │   └── audio/                  # Compressed Opus/MP3 phoneme, rhyme & vocabulary recordings
│   └── lib/
│       ├── core/                   # Theme, typography, Akshara cluster utils, platform adapters, FSRS engine, Drift DB
│       ├── features/
│       │   ├── onboarding/         # Adaptive 4-skill placement quiz & grade/track selector
│       │   ├── learning_graph/     # Interactive 30-node Grade 1–10 DAG Skill Tree & Telugu Garden progress
│       │   ├── lessons/            # AP SCERT 4-step lesson runner (Listen → Read → Write → Sadhana)
│       │   ├── sadhana_workbook/   # Interactive box-combo, word spotter, word maze, dictation
│       │   ├── games/              # 5-level Telugu Akshara Crosswords, Picture–Word Match (4 modes), Rain, Wheel, Sandhi Ninja, Rhythm Tap
│       │   ├── assessments/        # 4-Skill Test Engine (Pronunciation, Reading, Listening, Matching) + Visual Syllable Report Card
│       │   ├── script_lab/         # Varnamala chart, Gunintalu matrix, 3-tier Ottulu trainer
│       │   ├── handwriting/        # Guided 4-line canvas, dot-to-dot trace, DTW scorer, ML Kit + AI critique
│       │   ├── grammar/            # Grades 3–10 భాషాంశాలు: SOV builder, Vibhakti, Verbs, Sandhi, Samasa, Chandassu, Alankaram
│       │   ├── speech/             # Picture-talk coach, minimal-pair drills, TTS, AI pronunciation feedback
│       │   ├── ai_tutor/           # Chat tutor, morphological breakdown, adaptive exercise gen
│       │   ├── camera_ocr/         # Telugu Lens camera OCR & physical textbook companion scanner
│       │   └── review/             # Daily FSRS review queue & progress analytics
│       └── main.dart
└── backend/                        # Thin BFF (API gateway for Gemini AI, Vision OCR, Cloud TTS, optional sync)
```

> [!TIP]
> See [telugu_learning_graph_games_and_tests.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/471c0d6a-c4d4-4a4b-be11-64c44b6524a3/telugu_learning_graph_games_and_tests.md) for the full **30-node Grade 1–10 Learning Graph Index**, **5-level Telugu Akshara Crossword Engine**, **Picture-to-Word & Mini-Game Suite**, and **4-Skill Assessment Rubric**.

---

## 6. Phased Implementation Roadmap

```mermaid
flowchart LR
    P0["Phase 0: Foundation\n(Scaffold, Fonts, Akshara Utils, Drift DB, FSRS, Graph Seed)"]
    P1["Phase 1: Grades 1–2 MVP + Core Games\n(Learning Graph, Lessons, Canvas, Crosswords L1–2, Pic-Word, 4-Skill Tests)"]
    P2["Phase 2: Grades 3–6 Grammar & Games\n(Bhashamshalu, SOV Train, Sandhi Ninja, Crosswords L3–4)"]
    P3["Phase 3: AI Co-Pilot & Grades 7–10 Mastery\n(BFF Gateway, AI Audio/Handwriting/Tutor, Chandassu & Alankaram)"]
    P4["Phase 4: Telugu Lens & Polish\n(Camera OCR Textbook Companion, Desktop/Web, Sync)"]

    P0 --> P1 --> P2 --> P3 --> P4
```

### Milestone Breakdown
1. **Phase 0 — Project Foundation, Akshara Engine & Learning Graph Seed**
   - Initialize Flutter multi-platform workspace (`iOS`, `Android`, `Web`, `Linux`/`macOS`) + GitHub repo.
   - Build reusable **Telugu Akshara (Grapheme Cluster) tokenizer** (powering crosswords, syllable highlighting, and handwriting lookup).
   - Configure Telugu typography (`Noto Sans Telugu` / `Noto Serif Telugu`) and implement `drift` schema + **FSRS-5** engine + Python `data_pipeline/` seeding the **30-node Grade 1–10 Learning Graph**, Class 1–2 curriculum, and Level 1–2 crossword packs.
2. **Phase 1 — Grades 1–2 Reading, Writing, Games & 4-Skill Tests MVP (Offline-Capable)**
   - Interactive **Learning Graph Map** (`LG-01`–`LG-30` preview with Grades 1–2 fully playable) + adaptive 4-skill placement.
   - **AP SCERT Lesson Runner & Digital Sadhana Workbook** (`గళ్ళలో అక్షరాలు`, `పదబంధం`, word mazes).
   - **Handwriting Pad** (dot-to-dot trace, 4-line guide, offline stroke scorer + ML Kit Digital Ink on mobile).
   - **Fun Game Suite (L1–2):** **Telugu Akshara Crosswords (Levels 1–2)**, **Match Picture to Word (Modes 1–2)**, **Akshara Rain**, and **Gunintam/Ottu Forge**.
   - **4-Skill Node Gate Tests:** Pronunciation (OS STT + playback), Reading, Listening, and Matching feeding into **FSRS**.
3. **Phase 2 — Grades 3–6 Grammar (`భాషాంశాలు`) & Strategy Games**
   - Structured modules for `LG-11`–`LG-20` (భాషాభాగాలు, వచనాలు, కాలాలు, లింగాలు, విభక్తులు, తెలుగు/సంస్కృత సంధులు, ద్వంద్వ/ద్విగు సమాసాలు, వాక్య రకాలు).
   - **Sentence Train**, **Sandhi Ninja**, **Verb Conjugation Sandbox**, **Picture–Action Match (Mode 3)**, and **Crosswords Levels 3–4**.
4. **Phase 3 — AI Co-Pilot & Grades 7–10 Literary Mastery**
   - Stand up lightweight backend gateway (e.g., Cloud Run / Firebase Functions) with Gemini multimodal integration.
   - **AI Pronunciation & Handwriting Coaches** (syllable-level green/amber/red phonetic report cards & stroke critique) + **AI Grammar/Morphology Tutor**.
   - Complete `LG-21`–`LG-30` (advanced Sandhis/Samasalu, Voice/Speech, Idiom Match Mode 4, **Chandassu Rhythm Tap**, Alankaralu, Sataka/Ramayana reading, and **Crossword Level 5**).
5. **Phase 4 — Camera OCR ("Telugu Lens") & Textbook Companion**
   - Snap any page from physical **Grade 1–10 Telugu textbooks/workbooks**, signs, or menus → interactive word breakdown, grammar analysis, and 1-tap "Add to SRS / Generate Mini-Quiz".
   - Optional cloud account sync across phone, tablet, and desktop + desktop keyboard/stylus polish.

---

## 7. Open Decisions Before Scaffolding Phase 0

Before we create the repository and start Phase 0, let's lock in four quick preferences:
1. **App Name:** Do you have a favorite name (e.g., *Akshara*, *Varnam*, *TeluguSetu*, or your own)?
2. **Backend & Cloud Hosting:** Would you like to use **Google Cloud / Firebase** (Cloud Run + Firebase Auth/Firestore + Gemini API — fits Flutter and all AI/OCR needs natively) or another backend stack?
3. **GitHub Repository:** Should I create a new GitHub repository under your connected GitHub account (`ibex-tahr`) once we kick off Phase 0?
4. **AI Provider:** Confirm **Gemini API** (multimodal text + vision OCR + handwriting critique + audio understanding in one unified API) as the primary AI engine?
