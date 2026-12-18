# Grade 1–10 Telugu Learning Graph Index, Game Suite & 4-Skill Test Specification

> [!NOTE]
> This specification expands our app from Grades 1–5 to a complete **Grade 1–10 Telugu Mastery System** (aligned with the official AP SCERT Telugu curriculum across Classes 1–10). Once your Google Drive folder (`19x1Kllf0YKC4BFEJrzJNt6YWwVGSWlnK`) is shared/accessible, we will reconcile exact chapter names, vocabulary lists, and textbook illustrations directly against the PDFs in that folder.

---

## 1. Index of the Learning Graph (`అభ్యసన చిత్రపటం` — Grades 1–10)

The curriculum is modeled as a **30-node Directed Acyclic Graph (DAG)** grouped into **6 Mastery Tiers**. Learners progress visually through an interactive skill tree ("Grow Your `తెలుగు తోట` — Telugu Garden"), while adaptive placement lets heritage speakers or older learners test out of mastered nodes and jump straight to their frontier.

```mermaid
flowchart TD
    subgraph T1["Tier 1: Script Foundations (Grade 1)"]
        LG01["LG-01: First Words & Letters\n(పడవ, పనస: ప డ వ న స)"]
        LG02["LG-02: Core Consonants & Vowels\n(మేలుకొలుపు, ఉడత, తబల, అరక)"]
        LG03["LG-03: Vowels & Look-Alikes\n(ఆట, జడ, ఇల్లు, ఎలుకమ్మ)"]
        LG04["LG-04: Aspirates & Full Varnamala\n(అమ్మ ఒడి, మేఘం, పాఠశాల)"]
        LG05["LG-05: Padabandham Fluency\n(గలగల మాటలు & Word Chains)"]
        LG06["LG-06: Gunintapu Gurthulu Intro\n(గుణింతాలం: Diacritic Signs)"]
        LG01 --> LG02 --> LG03 --> LG04 --> LG05 --> LG06
    end

    subgraph T2["Tier 2: Syllables & Conjuncts (Grade 2)"]
        LG07["LG-07: Regular Gunintalu\n(వాన, పూచినపూలు, కొంటెకోతి)"]
        LG08["LG-08: Irregular Gunintalu\n(క మ య వ జ హ స ప)"]
        LG09["LG-09: Geminate Ottulu\n(ద్విత్వాక్షరాలు: అప్పడాలు, అమ్మమ్మ)"]
        LG10["LG-10: Cluster Ottulu\n(సంయుక్తాక్షరాలు: ఒత్తులబుట్ట)"]
        LG06 --> LG07 --> LG08 --> LG09 --> LG10
    end

    subgraph T3["Tier 3: Core Grammar & Sentences (Grades 3–4)"]
        LG11["LG-11: Parts of Speech Intro\n(భాషాభాగాలు: నామ/సర్వ/విశేష/క్రియ)"]
        LG12["LG-12: Plurals, Opposites & Punctuation\n(వచనాలు, వ్యతిరేక, విరామ చిహ్నాలు)"]
        LG13["LG-13: SOV Order & Politeness\n(నువ్వు/మీరు, మనం/మేము)"]
        LG14["LG-14: Tenses & Verb PNG Agreement\n(భూత, వర్తమాన, భవిష్యత్ కాలాలు)"]
        LG15["LG-15: Gender, Negation & Modals\n(లింగాలు, కాదు/లేదు, వచ్చు/ఆలి)"]
        LG10 --> LG11 --> LG12 --> LG13
        LG11 --> LG14 --> LG15
    end

    subgraph T4["Tier 4: Structural Grammar & Word Mechanics (Grades 5–6)"]
        LG16["LG-16: Phonology Classes\n(పరుషాలు, సరళాలు, స్థిరాలు)"]
        LG17["LG-17: All 8 Vibhaktulu\n(విభక్తి ప్రత్యయాలు & Dative Subject)"]
        LG18["LG-18: Telugu Sandhis\n(ఉత్వ, ఇత్వ, అత్వ, యడాగమం)"]
        LG19["LG-19: Sanskrit Sandhis Intro\n(సవర్ణదీర్ఘ, గుణ సంధులు)"]
        LG20["LG-20: Samasalu Intro & Sentence Types\n(ద్వంద్వ, ద్విగు; సామాన్య/సంక్లిష్ట/సంయుక్త)"]
        LG13 --> LG17
        LG15 --> LG17
        LG10 --> LG16
        LG16 --> LG18 --> LG19
        LG17 --> LG20
    end

    subgraph T5["Tier 5: Intermediate Syntax & Expression (Grades 7–8)"]
        LG21["LG-21: Advanced Sandhis\n(యణాదేశ, వృద్ధి, సరళాదేశ, త్రిక)"]
        LG22["LG-22: Major Samasalu\n(తత్పురుష, కర్మధారయ, బహువ్రీహి)"]
        LG23["LG-23: Voice & Reported Speech\n(కర్తరి–కర్మణి, ప్రత్యక్ష–పరోక్ష)"]
        LG24["LG-24: Vocabulary Craft\n(ప్రకృతి–వికృతి, జాతీయాలు, సామెతలు)"]
        LG25["LG-25: Functional Writing\n(లేఖలు, వ్యాసాలు, కరపత్రాలు)"]
        LG19 --> LG21
        LG20 --> LG22
        LG20 --> LG23
        LG18 --> LG24
        LG23 --> LG25
    end

    subgraph T6["Tier 6: Classical & Literary Mastery (Grades 9–10)"]
        LG26["LG-26: Chandassu Basics\n(లఘువు–గురువు, గణ విభజన)"]
        LG27["LG-27: Poetic Meters\n(ఉత్పలమాల, చంపకమాల, కందం, తేటగీతి)"]
        LG28["LG-28: Alankaralu\n(శబ్దాలంకారాలు & అర్థాలంకారాలు)"]
        LG29["LG-29: Sataka & Epic Reading\n(శతక మాధుర్యం, రామాయణం)"]
        LG30["LG-30: Advanced Fluency & Oratory\n(ఉపన్యాస కళ, Critical Reading)"]
        LG21 --> LG26 --> LG27
        LG22 --> LG28
        LG24 --> LG29
        LG25 --> LG30
        LG27 --> LG29
        LG28 --> LG29 --> LG30
    end
```

### Complete Learning Graph Index Table

| Node ID | Grade | Telugu Title & Focus | Prerequisites | Unlocked Games & Activities | Mastery Gate (4-Skill Test) |
| :--- | :---: | :--- | :--- | :--- | :--- |
| **LG-01** | 1 | **మొదటి అక్షరాలు** (`ప, డ, వ, న, స`) | None | Picture–Word Match (L1), Box Combo (`పడవ/వడ/పనస`), Dot-to-Dot Trace | Audio→Letter, Read 5 words, Say 5 words, Match 6 cards |
| **LG-02** | 1 | **మౌలిక హల్లులు & అచ్చులు** (`గ, ం, ఉ, త, బ, ల, అ, ర, క`) | LG-01 | Crossword L1 (4×4), Falling Drops, Word Maze | Dictation + Pronunciation (`అరక, తబల, ఉడత`) |
| **LG-03** | 1 | **అచ్చులు & పోలిక అక్షరాలు** (`ఆ, ఇ, ఈ, ఊ, ఎ, ఏ, ఐ, ట, జ, ద, చ, మ, య`) | LG-02 | Minimal-Pair Picture Trap (short/long vowels), Crossword L1 (5×5) | Short vs. Long vowel listening + reading test |
| **LG-04** | 1 | **మహాప్రాణాలు & పూర్తి వర్ణమాల** (`ఒ, ఓ, ఔ, ఋ` + aspirates & remaining consonants) | LG-03 | Varnamala Speed Builder, Aspirate Ear Trainer | Unaspirated vs. Aspirated (`క/ఖ, ప/ఫ`) mic & audio test |
| **LG-05** | 1 | **పదబంధం & జంటపదాలు** (`గలగల, కిలకిల, చకచక`) | LG-04 | Padabandham 60s Wheel, Crossword L1 Final | Timed reading sprint (20 simple words) + dictation |
| **LG-06** | 1 | **గుణింతపు గుర్తులు** (తలకట్టు → విసర్గ) | LG-05 | Gunintam Forge (symbol ↔ vowel match) | Match all 14 diacritics to vowels + audio ID |
| **LG-07** | 2 | **సాధారణ గుణింతాలు** (`వాన, చిలక, పూలు, కోతి`) | LG-06 | Gunintam Matrix Race, Crossword L2 (6×6), Picture–Word Match (L2) | Read/write/pronounce 15 gunintam words |
| **LG-08** | 2 | **ప్రత్యేక గుణింతాలు** (`క, మ, య, వ, జ, హ, స, ప`) | LG-07 | Shape-Shifter Spotter, Canvas Trace | Dictation of tricky shapes (`కి/కీ, మి/ము/మొ, పు/పూ`) |
| **LG-09** | 2 | **ద్విత్వాక్షరాలు** (`అమ్మ, అక్క, అప్పడాలు, అరటిచెట్టు`) | LG-08 | Ottu Forge (Tiers 1–3), Crossword L2, Gemination Mic Drill | Hear & pronounce single vs. doubled consonant (`అమ/అమ్మ`) |
| **LG-10** | 2 | **సంయుక్తాక్షరాలు** (`ఒత్తులబుట్ట`: `ప్రశ్న, విద్య, రాష్ట్రం`) | LG-09 | Ottu Cluster Builder, Grade 2 Boss Crossword | Read aloud 3-sentence Grade 2 story + comprehension |
| **LG-11** | 3 | **భాషాభాగాలు** (`నామవాచకం, సర్వనామం, విశేషణం, క్రియ`) | LG-10 | Word-Class Sorter, Story Highlight | Tag parts of speech + matching quiz |
| **LG-12** | 3 | **వచనాలు, వ్యతిరేక పదాలు, విరామ చిహ్నాలు** | LG-11 | Crossword L3 (Opposites & Plurals), Punctuation Fixer | Match 10 opposites/plurals + listen & punctuate |
| **LG-13** | 3 | **వాక్య నిర్మాణం & గౌరవ వాచకాలు** (SOV, `మనం/మేము`, `నువ్వు/మీరు`) | LG-12 | Sentence Train (SOV Builder), Roleplay Cards | Build & speak 6 polite vs. casual sentences |
| **LG-14** | 4 | **కాలాలు & క్రియా రూపాలు** (భూత, వర్తమాన, భవిష్యత్ + PNG) | LG-11 | Verb Conjugation Sandbox, Action Picture–Tense Match | Spoken tense transformation + listening test |
| **LG-15** | 4 | **లింగాలు, నిషేధం & సహాయక క్రియలు** (`కాదు/లేదు`, `వచ్చు/ఆలి`) | LG-14 | Error-Buster Quiz, Sentence Train L2 | Spoken Q&A + fill-in-the-blank + matching |
| **LG-16** | 5–6 | **వర్ణోత్పత్తి & హల్లుల విభాగాలు** (`పరుషాలు, సరళాలు, అనునాసికాలు`) | LG-10 | Sound-Group Arcade Sorter | Phonetic classification + dental/retroflex mic check |
| **LG-17** | 5–6 | **విభక్తి ప్రత్యయాలు (8 Cases)** & Dative Subject (`నాకు తెలుసు`) | LG-13, LG-15 | Vibhakti Snap-Connector, Crossword L3 | Match cases + complete & speak 8 case sentences |
| **LG-18** | 5–6 | **తెలుగు సంధులు** (`ఉత్వ, ఇత్వ, అత్వ, యడాగమం`) | LG-16 | Sandhi Ninja (Swipe-Split Game), Crossword L4 | Split & combine 10 Telugu sandhi words |
| **LG-19** | 6 | **సంస్కృత సంధులు — 1** (`సవర్ణదీర్ఘ, గుణ సంధులు`) | LG-18 | Sandhi Ninja L2, Crossword L4 | Identify rule + pronounce compound accurately |
| **LG-20** | 6 | **సమాసాలు — 1 & వాక్య రకాలు** (`ద్వంద్వ, ద్విగు`; సామాన్య/సంక్లిష్ట/సంయుక్త) | LG-17 | Sentence Combiner Lab, Crossword L4 | Transform simple→complex sentences + match samasalu |
| **LG-21** | 7–8 | **ఉన్నత సంధులు** (`యణాదేశ, వృద్ధి, గసడదవాదేశ, సరళాదేశ, త్రిక`) | LG-19 | Sandhi Ninja Boss Mode, Crossword L4 | Rule-ID + listening comprehension with compounds |
| **LG-22** | 7–8 | **సమాసాలు — 2** (`తత్పురుష, కర్మధారయ, బహువ్రీహి, అవ్యయీభావ`) | LG-20 | Samasa Vigraha Matcher, Crossword L4 | Match vigraha vakyam + reading comprehension |
| **LG-23** | 8 | **కర్తరి–కర్మణి & ప్రత్యక్ష–పరోక్ష వాక్యాలు** | LG-20 | Perspective Flipper Lab | Convert active↔passive & direct↔indirect aloud/written |
| **LG-24** | 7–8 | **ప్రకృతి–వికృతి, జాతీయాలు & సామెతలు** | LG-18 | Idiom Picture Match (Mode D), Crossword L4 | Match idioms to contexts + listening story quiz |
| **LG-25** | 7–8 | **లేఖలు, వ్యాసాలు & కరపత్రాలు** | LG-23 | AI Guided Composition Studio | Read formal passage + AI-graded short writing & summary |
| **LG-26** | 9 | **ఛందస్సు మౌలికాంశాలు** (`లఘువు I / గురువు U`, గణ విభజన) | LG-21 | Chandassu Rhythm Tap (L1) | Mark laghuvu/guruvu & recite 2 lines with proper meter |
| **LG-27** | 9–10 | **పద్య ఛందస్సులు** (`ఉత్పలమాల, చంపకమాల, శార్దూలం, మత్తేభం, కందం, తేటగీతి`) | LG-26 | Chandassu Rhythm Tap (L2), Crossword L5 | Identify meter from poem + rhythmic reading test |
| **LG-28** | 9–10 | **అలంకారాలు** (ఉపమ, రూపక, ఉత్ప్రేక్ష, అతిశయోక్తి, అనుప్రాస) | LG-22 | Alankaram Detective, Crossword L5 | Match poetic examples to figures of speech |
| **LG-29** | 9–10 | **శతక మాధుర్యం & రామాయణం పఠనం** | LG-24, LG-27, LG-28 | Literary Crossword L5 (11×11), Verse Audio Reciter | Read & recite classic verse + explain meaning |
| **LG-30** | 10 | **సంపూర్ణ తెలుగు ప్రావీణ్యం & ఉపన్యాస కళ** | LG-25, LG-29 | Grand Telugu Mastery Challenge | Full 4-skill Capstone Exam (SSC Grade 10 standard) |

---

## 2. Fun Learning Games & Crosswords Engine

### A. Leveled Telugu Crosswords (`పదకేళి / గళ్ళనుడికట్టు`)

> [!IMPORTANT]
> **Telugu Akshara Grid Architecture:** English crosswords place 1 Unicode character per cell. In Telugu, a single visual syllable (**అక్షరం / Akshara**) can span 1 to 6 Unicode codepoints (e.g., `ర్థి` = `ర + ్ + థ + ి`, `తె` = `త + ె`). Our crossword generator and Flutter grid widget tokenize every word into **Telugu Orthographic Syllable Clusters (Aksharas)** so every cell holds **one complete syllable** (`తె | లు | గు` = 3 cells, `అ | మ్మ` = 2 cells).

#### 5 Difficulty Levels Tied Directly to the Learning Graph

| Level | Grades | Grid Size | Word Pool & Clue Style | Smart Hint System |
| :---: | :---: | :---: | :--- | :--- |
| **Level 1** | Grade 1 | `4×4` – `5×5` | Zero gunintalu/ottulu (`పడవ, వడ, పనస, అరక, తబల, కమలం, గద, నడక`). **Picture + Audio clues**! | Tap clue for audio; show letter bank of only 8 tiles |
| **Level 2** | Grade 2 | `6×6` | Gunintalu & common ottulu (`వాన, చిలక, కోతి, అప్పడం, అరటి, అమ్మ, ఇల్లు`). **Picture + English/Telugu meaning clues**. | Hint reveals base consonant first, then vowel mark (`గుణింతం`) |
| **Level 3** | Grades 3–5 | `7×7` | Clues test **opposites (`వ్యతిరేక పదాలు`)**, **synonyms (`పర్యాయపదాలు`)**, **plurals**, and **Grade 3 riddles (`పొడుపు కథలు`)**. | Optional Telugu transliteration toggle + 1-akshara reveal |
| **Level 4** | Grades 6–8 | `9×9` | Clues use **Sandhi splits** (`మేన + అత్త = ?`), **Vigraha Vakyam** (`తల్లియును తండ్రియును = ?`), and **Prakriti–Vikriti** (`నిద్ర → నిదుర`). | Hint shows the grammar rule name (e.g., *అత్వ సంధి*) |
| **Level 5** | Grades 9–10 | `11×11` | Clues cover **Alankaralu, Chandassu names, idioms (`జాతీయాలు`), Sataka & Ramayana vocabulary**. | Hint shows verse/context snippet |

#### Worked Example — Level 1 Mini-Crossword (Grade 1 Ch. 1–3 Unlocked Letters Only)
*Words: Across `1. పడవ` (Boat), Down `1. పనస` (Jackfruit), Down `2. వడ` (Vada), Across `3. నడక` (Walk).*

```text
    C1    C2    C3
R1 [ ప ] [ డ ] [ వ ]   ← 1 Across (🖼️ Boat + 🔊): పడవ
R2 [ న ]  ■    [ డ ]   ↓ 2 Down   (🖼️ Vada + 🔊): వడ
R3 [ స ]  ■     ■      ↓ 1 Down   (🖼️ Jackfruit + 🔊): పనస
```

#### Crossword UX That Makes Telugu Typing Easy on Any Device
Learners don't need a Telugu OS keyboard installed! Tapping a crossword cell opens a **contextual Akshara Tile Tray** (Levels 1–2: exact distractor syllables; Levels 3–5: quick **Consonant + Gunintam/Ottu wheel** OR optional **phonetic typing** `pa-da-va → పడవ` OR **handwriting input** directly inside the cell!).

---

### B. Match Picture to Word (`చిత్రం – పదం జతపరచడం`) — 4 Progressive Modes

1. **Mode 1 — Visual Anchor Match (Grades 1–2):**
   - Clean illustrated cards paired with Telugu words + tap-to-hear native audio.
   - Progressive scaffolding: `Picture + Audio + Transliteration` → `Picture + Script Only`.
2. **Mode 2 — Minimal-Pair Picture Trap (Grades 1–3):**
   - Deliberately pairs easily confused Telugu words to sharpen reading accuracy:
     - Vowel length: `కల` (dream) vs. `కాలం` (time); `మల` (mountain) vs. `మాల` (garland)
     - Letter look-alikes: `పలక` (slate) vs. `వల` (net); `బంతి` (ball) vs. `ఒంటె` (camel)
     - Ottu gemination: `కప్పు` (cup) vs. `కప్ప` (frog); `తల` (head) vs. `తల్లి` (mother)
3. **Mode 3 — Action & Tense Scene Match (Grades 3–5):**
   - Illustrated action scenes (past completed vs. happening now vs. future) matched to correctly conjugated Telugu sentences (testing PNG & tense suffixes).
4. **Mode 4 — Idiom & Proverb Scene Match (`జాతీయాలు / సామెతలు`, Grades 6–10):**
   - Humorous visual scenes matched to authentic Telugu idioms (e.g., *చెవిలో ఇల్లు కట్టుకొని*, *అగ్నికి ఆజ్యం పోసినట్లు*).

---

### C. Additional Fun Mini-Games ("Grow Your `తెలుగు తోట`")

| Mini-Game | Target Grades | Core Gameplay Mechanic | Skill Trained |
| :--- | :---: | :--- | :--- |
| **అక్షర వర్షం (Akshara Rain)** | 1–2 | Hear a phoneme/syllable → tap the matching falling raindrop before it hits the ground | Rapid listening + glyph decoding |
| **పదబంధం చక్రం (Padabandham Wheel)** | 1–3 | Connect letters on a circular wheel (using only unlocked letters) to discover hidden Telugu words | Combinatoric spelling & vocabulary |
| **గుణింతం & ఒత్తు కమ్మరి (Syllable Forge)** | 1–2 | Drag vowel diacritic (`ా, ి, ు, ె`) or ottu (`్క, ్మ, ్ర`) onto a base consonant; watch & hear it fuse | Gunintalu & Ottulu mechanics |
| **వాక్య రైలు (Sentence Train)** | 3–6 | Reorder SOV train cars and snap the right **విభక్తి** coupling (`-కి, -లో, -తో, -నుండి`) between noun & verb | Word order & case endings |
| **సంధి నింజా (Sandhi Ninja)** | 5–9 | Swipe to slice compound words (`రాజేంద్రుడు` → `రాజ + ఇంద్రుడు`) and pick the Sandhi/Samasa badge | Morphological reading speed |
| **ఛందస్సు తాళం (Meter Rhythm Tap)** | 9–10 | Rhythm-game tapper: tap short (`లఘువు I`) and long (`గురువు U`) beats as a classic Telugu verse plays | Prosody & poetic appreciation |

### Motivation & Retention Loop
- **Virtual `తెలుగు తోట` (Telugu Garden):** Every mastered Learning Graph node plants a regional Andhra/Telangana flower, tree, or cultural landmark (మల్లె, బంతి, మర్రిచెట్టు, కొండపల్లి బొమ్మలు) in the learner's garden.
- **Daily 5-Minute Quest:** 1 FSRS review + 1 mini-game/crossword + 1 short pronunciation or listening drill.
- **Zero-Punishment Practice:** Mistakes never lock the learner out; missed items smoothly re-enter the **FSRS** queue with a gentle AI tip explaining *why*.

---

## 3. Comprehensive 4-Skill Assessment Engine (`చతుర్విధ పరీక్షలు`)

Every Learning Graph node (`LG-01`–`LG-30`), adaptive placement check, and grade-level milestone exam tests **all four skills**: **Pronunciation**, **Reading**, **Listening**, and **Matching**.

```mermaid
flowchart LR
    Test["Node Mastery Gate / Placement Test"] --> P["1. Pronunciation\n(ఉచ్చారణ — 25%)"]
    Test --> R["2. Reading\n(పఠనం — 25%)"]
    Test --> L["3. Listening\n(శ్రవణం — 25%)"]
    Test --> M["4. Matching\n(జతపరచడం — 25%)"]
    P --> Score["Unified Rubric Engine"]
    R --> Score
    L --> Score
    M --> Score
    Score -->|"Overall >= 80% & All Skills >= 65%"| Unlock["Unlock Next Graph Nodes + Garden Reward"]
    Score -->|"Weak Skill Detected"| Remediate["Auto-Queue Targeted Mini-Game + FSRS Cards"]
```

### Detailed Test Design Across Grades 1–10

| Skill | How It Works (Native + AI Tech) | Grades 1–2 Tasks | Grades 3–6 Tasks | Grades 7–10 Tasks |
| :--- | :--- | :--- | :--- | :--- |
| **1. Pronunciation (`ఉచ్చారణ`)** | Native mic (`record` / `speech_to_text` `te-IN`) + **Gemini Multimodal Audio** phoneme grader + waveform replay | Pronounce target letters, minimal pairs (`క/ఖ, త/ట, ల/ళ`), gunintalu, and geminate ottulu (`అమ` vs `అమ్మ`) | Read 3–5 everyday sentences aloud; check clear tense & vibhakti endings | Expressive reading of prose & rhythmic **పద్య పఠనం** (verse recitation) |
| **2. Reading (`పఠనం`)** | Timed recognition, read-aloud fluency tracker (Aksharas/min), comprehension MCQs & cloze | Recognize letters in Varnamala, decode `పదబంధం` words, read 2-line rhymes | Read short graded story → answer comprehension + spot parts of speech / cases | Read Grade 7–10 literary/news passage → infer meaning, split sandhis, identify alankaram/meter |
| **3. Listening (`శ్రవణం`)** | Bundled native studio clips + cached Neural Telugu TTS (`1.0x` normal / `0.75x` slow) | Hear phoneme/word → tap correct letter/gunintam OR write on handwriting canvas (dictation) | Hear short conversation/story → pick matching scene or answer who/what/where | Hear narrative/speech clip → answer inference, idiom meaning & grammar questions |
| **4. Matching (`జతపరచడం`)** | Interactive drag-drop & tap-pair boards (timed or untimed) | **Picture ↔ Word**, **Audio ↔ Syllable**, **Vowel ↔ Gunintam Sign**, **Consonant ↔ Ottu** | **Word ↔ Opposite/Synonym/Plural**, **Case Suffix ↔ Meaning**, **Action Picture ↔ Tense** | **Compound ↔ Sandhi Split**, **Vigraha Vakyam ↔ Samasam**, **Idiom ↔ Meaning**, **Verse ↔ Chandassu/Alankaram** |

### Assessment Feedback & Adaptive Remediation
- **Visual Syllable Report Card:** On Pronunciation & Reading tests, each Telugu syllable (`అక్షరం`) is highlighted **Green** (clear), **Amber** (close — e.g., slight vowel length drift), or **Red** (needs retry — e.g., dental `త` pronounced as retroflex `ట`), with 1-tap side-by-side playback of *Your Voice* vs. *Native Speaker*.
- **Diagnostic Placement (Skip What You Know):** Heritage speakers take a 4-minute adaptive 4-skill probe that dynamically steps up from `LG-01` → `LG-30` until it finds their exact reading, writing, and grammar frontier—unlocking earlier nodes automatically!

---

## 4. Data Model Additions for Games, Learning Graph & 4-Skill Tests

To support all of the above offline-first in **Drift (SQLite)**, we extend the database schema with 5 clean tables:
- `learning_graph_nodes` (`id`, `grade_level`, `tier`, `title_te`, `title_en`, `prereq_node_ids_json`, `status`, `best_4skill_score_json`)
- `crossword_puzzles` (`id`, `level`, `grade_level`, `grid_rows`, `grid_cols`, `akshara_grid_json`, `clues_json`, `node_id`)
- `picture_word_cards` (`id`, `word_id`, `image_asset_path`, `minimal_pair_word_ids_json`, `mode`, `node_id`)
- `assessment_sessions` (`id`, `node_id`, `pronunciation_score`, `reading_score`, `listening_score`, `matching_score`, `weak_items_json`, `completed_at`)
- `garden_rewards` (`id`, `node_id`, `item_type`, `unlocked_at`)
