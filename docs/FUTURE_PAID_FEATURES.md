# AksharaVarnam (అక్షరవర్ణం) — Future Paid / Pro Features Roadmap

This document tracks cloud-powered and premium features planned for future **AksharaVarnam Pro / School** tiers, while keeping the core self-learning app **100% offline-capable and free**.

---

## Free Offline Core (Always Included)
- Full Grade 1–10 AP SCERT-aligned Learning Graph (`LG-01`–`LG-30`), Varnamala, Gunintalu & Ottulu Explorer
- 100% offline Handwriting & Word Scribe Pad (`GlyphShapeEvaluator`)
- 162 Class 1 Textbook Picture-to-Word cards, 16+ Telugu Akshara Crosswords, 8 *Padya Ratnalu* sing-along poems, Grammar Labs & 4-Skill Tests
- 17,094-entry English → Telugu Dictionary & Random 4-Option Quiz
- Bundled offline Telugu voice packs (Classic + pre-generated AI4Bharat packs) & Device Native TTS fallback

---

## Future Paid / Pro Features Backlog

### 1. Live On-Demand Cloud Neural Telugu TTS Endpoint *(Planned — High Priority)*
**User Value:** Natural, selectable multi-voice native Telugu pronunciation for **every single one of the 17,094 dictionary words**, custom teacher-authored lessons, and dynamic sentences — not just pre-bundled curriculum clips.

- **Supported Engines:**
  - **Open-Source GPU:** `ai4bharat/indic-parler-tts` (Prakash, Lalitha, Kiran, Storyteller) & `ai4bharat/IndicF5` (IIT Madras)
  - **Or Managed Neural API Proxy:** Google Cloud TTS (`Chirp 3: HD`), Sarvam AI (`Bulbul`), or Microsoft Azure AI Speech (`ShrutiNeural` / `MohanNeural`)
- **Hosting Architecture Candidates:**
  1. **Modal.com Serverless GPU (T4 / L4):** Scales to zero when idle; \$30/month free compute credits; ~\$0.0002 per newly synthesized word (~0.5–1 s warm latency).
  2. **Hugging Face Spaces (ZeroGPU / Dedicated GPU):** Native hosting for AI4Bharat models with built-in REST API.
  3. **Google Cloud Run (L4 GPU or CPU Proxy):** Unified backend hosting alongside AksharaVarnam's multi-role RBAC & sync API.
- **3-Tier Caching Design (Keeps Unit Economics Near \$0):**
  1. **Tier 1 (Bundled Offline):** 534+ core curriculum clips ship in the PWA (0 ms, offline).
  2. **Tier 2 (Shared Object Storage + On-Device Cache):** Every newly requested `(voice_id, text)` pair is synthesized **once**, stored by `sha1(voice_id + text)` in Cloudflare R2 / Cloud Storage / CDN, and cached locally on iPad via the Cache API (<50 ms for all future learners).
  3. **Tier 3 (Offline Fallback):** Graceful fallback to bundled Classic audio or Device Native Telugu TTS when offline.
- **Code Integration Hooks Ready:**
  - Client service: `app/lib/core/services/speech_service.dart` (`TeluguSpeechService`)
  - Voice catalog schema: `app/assets/curriculum/voice_catalog.json`
  - Generator reference: `data_pipeline/generate_indic_voices.py`

---

### 2. Custom Parent / Teacher Voice Packs (`AI4Bharat IndicF5`)
- Parents or teachers record a consented 5–10 second Telugu audio clip to create a personalized family or classroom reading voice for *Padya Ratnalu*, picture cards, and beginner lessons.
- Strictly consent-gated and scoped privately to the family/classroom account.

---

### 3. Live Multimodal AI Coaches (Pronunciation, Handwriting & Grammar Tutor)
- **AI Pronunciation Coach:** Evaluates learner recordings for retroflex vs. dental distinctions (`త/ట`, `ద/డ`, `న/ణ`, `ల/ళ`), vowel length (`హ్రస్వం/దీర్ఘం`), and aspiration (`మహాప్రాణాలు`).
- **AI Handwriting Critique:** Sends canvas snapshots to multimodal vision models for personalized stroke-order and proportion coaching.
- **Interactive Telugu Grammar Tutor:** Explains *Sandhi*, *Samasa*, *Vibhakti*, and spoken vs. formal register on demand.

---

### 4. "Telugu Lens" Camera OCR & Physical Textbook Companion
- Point the iPad/phone camera at any physical Grade 1–10 Telugu textbook page, storybook, or street sign to get instant word-by-word meanings, syllable breakdown, audio read-aloud, and 1-tap flashcard creation.

---

### 5. Cloud Cross-Device Sync & School / Family Subscriptions
- Automatic real-time sync of FSRS review queues, XP, streaks, assignments, and teacher-published lessons across iPad, iPhone, Android, and desktop browsers.
- Multi-learner family profiles and school classroom management dashboards.
