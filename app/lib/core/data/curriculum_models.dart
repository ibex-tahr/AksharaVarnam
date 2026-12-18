class LearningGraphNode {
  const LearningGraphNode({
    required this.id,
    required this.grade,
    required this.tier,
    required this.tierName,
    required this.titleTe,
    required this.titleEn,
    required this.prereqs,
    required this.targetChars,
    required this.games,
    required this.apScertRef,
  });

  final String id;
  final int grade;
  final int tier;
  final String tierName;
  final String titleTe;
  final String titleEn;
  final List<String> prereqs;
  final List<String> targetChars;
  final List<String> games;
  final String apScertRef;

  factory LearningGraphNode.fromJson(Map<String, dynamic> j) =>
      LearningGraphNode(
        id: j['id'] as String,
        grade: j['grade'] as int,
        tier: j['tier'] as int,
        tierName: j['tier_name'] as String,
        titleTe: j['title_te'] as String,
        titleEn: j['title_en'] as String,
        prereqs: List<String>.from(j['prereqs'] as List),
        targetChars: List<String>.from(j['target_chars'] as List),
        games: List<String>.from(j['games'] as List),
        apScertRef: j['ap_scert_ref'] as String,
      );
}

class AchuluItem {
  const AchuluItem({
    required this.char,
    required this.translit,
    required this.ipa,
    required this.length,
    required this.example,
    required this.chapter,
  });

  final String char;
  final String translit;
  final String ipa;
  final String length;
  final String example;
  final int chapter;

  factory AchuluItem.fromJson(Map<String, dynamic> j) => AchuluItem(
        char: j['char'] as String,
        translit: j['translit'] as String,
        ipa: j['ipa'] as String,
        length: j['length'] as String,
        example: j['example'] as String,
        chapter: j['chapter'] as int,
      );
}

class GunintamForm {
  const GunintamForm({
    required this.signId,
    required this.vowel,
    required this.signNameTe,
    required this.form,
    required this.translit,
  });

  final String signId;
  final String vowel;
  final String signNameTe;
  final String form;
  final String translit;

  factory GunintamForm.fromJson(Map<String, dynamic> j) => GunintamForm(
        signId: j['sign_id'] as String,
        vowel: j['vowel'] as String,
        signNameTe: j['sign_name_te'] as String,
        form: j['form'] as String,
        translit: j['translit'] as String,
      );
}

class HalluluItem {
  const HalluluItem({
    required this.char,
    required this.translit,
    required this.varga,
    required this.aspirated,
    required this.retroflex,
    required this.chapter,
    required this.ottuTier,
    required this.dvitvaExample,
    required this.gunintam,
  });

  final String char;
  final String translit;
  final String varga;
  final bool aspirated;
  final bool retroflex;
  final int chapter;
  final int ottuTier;
  final String dvitvaExample;
  final List<GunintamForm> gunintam;

  factory HalluluItem.fromJson(Map<String, dynamic> j) => HalluluItem(
        char: j['char'] as String,
        translit: j['translit'] as String,
        varga: j['varga'] as String,
        aspirated: j['aspirated'] as bool,
        retroflex: j['retroflex'] as bool,
        chapter: j['chapter'] as int,
        ottuTier: j['ottu_tier'] as int,
        dvitvaExample: j['dvitva_example'] as String,
        gunintam: (j['gunintam'] as List)
            .map((e) => GunintamForm.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PadabandhamCombo {
  const PadabandhamCombo({
    required this.indices,
    required this.word,
    required this.translit,
    required this.meaning,
  });

  final List<int> indices;
  final String word;
  final String translit;
  final String meaning;

  factory PadabandhamCombo.fromJson(Map<String, dynamic> j) => PadabandhamCombo(
        indices: List<int>.from(j['indices'] as List),
        word: j['word'] as String,
        translit: j['translit'] as String,
        meaning: j['meaning'] as String,
      );
}

class PadabandhamLesson {
  const PadabandhamLesson({
    required this.id,
    required this.chapter,
    required this.lessonTe,
    required this.lessonEn,
    required this.boxes,
    required this.combos,
  });

  final String id;
  final int chapter;
  final String lessonTe;
  final String lessonEn;
  final List<String> boxes;
  final List<PadabandhamCombo> combos;

  factory PadabandhamLesson.fromJson(Map<String, dynamic> j) =>
      PadabandhamLesson(
        id: j['id'] as String,
        chapter: j['chapter'] as int,
        lessonTe: j['lesson_te'] as String,
        lessonEn: j['lesson_en'] as String,
        boxes: List<String>.from(j['boxes'] as List),
        combos: (j['combos'] as List)
            .map((e) => PadabandhamCombo.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class VarnamalaData {
  const VarnamalaData({
    required this.achulu,
    required this.hallulu,
    required this.padabandhamLessons,
  });

  final List<AchuluItem> achulu;
  final List<HalluluItem> hallulu;
  final List<PadabandhamLesson> padabandhamLessons;

  factory VarnamalaData.fromJson(Map<String, dynamic> j) => VarnamalaData(
        achulu: (j['achulu'] as List)
            .map((e) => AchuluItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        hallulu: (j['hallulu'] as List)
            .map((e) => HalluluItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        padabandhamLessons: (j['padabandham_lessons'] as List)
            .map((e) => PadabandhamLesson.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CrosswordClue {
  const CrosswordClue({
    required this.number,
    required this.direction,
    required this.row,
    required this.col,
    required this.word,
    required this.aksharas,
    required this.translit,
    required this.clueEn,
    required this.clueTe,
    required this.hint,
    required this.pictureEmoji,
  });

  final int number;
  final String direction; // 'across' | 'down'
  final int row;
  final int col;
  final String word;
  final List<String> aksharas;
  final String translit;
  final String clueEn;
  final String clueTe;
  final String hint;
  final String pictureEmoji;

  factory CrosswordClue.fromJson(Map<String, dynamic> j) => CrosswordClue(
        number: j['number'] as int,
        direction: j['direction'] as String,
        row: j['row'] as int,
        col: j['col'] as int,
        word: j['word'] as String,
        aksharas: List<String>.from(j['aksharas'] as List),
        translit: j['translit'] as String,
        clueEn: j['clue_en'] as String,
        clueTe: j['clue_te'] as String,
        hint: j['hint'] as String,
        pictureEmoji: j['picture_emoji'] as String,
      );
}

class CrosswordPuzzle {
  const CrosswordPuzzle({
    required this.id,
    required this.titleTe,
    required this.titleEn,
    required this.level,
    required this.gradeRange,
    required this.nodeId,
    required this.rows,
    required this.cols,
    required this.grid,
    required this.tileBank,
    required this.clues,
  });

  final String id;
  final String titleTe;
  final String titleEn;
  final int level;
  final String gradeRange;
  final String nodeId;
  final int rows;
  final int cols;
  final List<List<String?>> grid;
  final List<String> tileBank;
  final List<CrosswordClue> clues;

  factory CrosswordPuzzle.fromJson(Map<String, dynamic> j) => CrosswordPuzzle(
        id: j['id'] as String,
        titleTe: j['title_te'] as String,
        titleEn: j['title_en'] as String,
        level: j['level'] as int,
        gradeRange: j['grade_range'] as String,
        nodeId: j['node_id'] as String,
        rows: j['rows'] as int,
        cols: j['cols'] as int,
        grid: (j['grid'] as List)
            .map((r) => (r as List).map((c) => c as String?).toList())
            .toList(),
        tileBank: List<String>.from(j['tile_bank'] as List),
        clues: (j['clues'] as List)
            .map((e) => CrosswordClue.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PictureWordCard {
  const PictureWordCard({
    required this.id,
    required this.mode,
    required this.grade,
    required this.nodeId,
    required this.word,
    required this.translit,
    required this.meaning,
    required this.emoji,
    required this.trapWords,
    this.imageAsset,
    this.page,
    this.letter,
    this.section,
  });

  final String id;
  final int mode;
  final int grade;
  final String nodeId;
  final String word;
  final String translit;
  final String meaning;
  final String emoji;
  final List<String> trapWords;
  final String? imageAsset;
  final int? page;
  final String? letter;
  final String? section;

  factory PictureWordCard.fromJson(Map<String, dynamic> j) => PictureWordCard(
        id: j['id'] as String,
        mode: j['mode'] as int,
        grade: j['grade'] as int,
        nodeId: j['node_id'] as String,
        word: j['word'] as String,
        translit: j['translit'] as String,
        meaning: j['meaning'] as String,
        emoji: (j['emoji'] as String?) ?? '🖼️',
        trapWords: List<String>.from(j['trap_words'] as List),
        imageAsset: j['image_asset'] as String?,
        page: j['page'] as int?,
        letter: j['letter'] as String?,
        section: j['section'] as String?,
      );

  factory PictureWordCard.fromTextbookJson(Map<String, dynamic> j) =>
      PictureWordCard(
        id: j['id'] as String,
        mode: 0,
        grade: 1,
        nodeId: 'LG-01',
        word: j['word'] as String,
        translit: j['translit'] as String,
        meaning: j['meaning'] as String,
        emoji: '📖',
        trapWords: List<String>.from(j['trap_words'] as List),
        imageAsset: j['image_asset'] as String,
        page: j['page'] as int?,
        letter: j['letter'] as String?,
        section: j['section'] as String?,
      );
}

class PronunciationPrompt {
  const PronunciationPrompt({
    required this.promptTe,
    required this.translit,
    required this.meaning,
    required this.focus,
  });

  final String promptTe;
  final String translit;
  final String meaning;
  final String focus;

  factory PronunciationPrompt.fromJson(Map<String, dynamic> j) =>
      PronunciationPrompt(
        promptTe: j['prompt_te'] as String,
        translit: j['translit'] as String,
        meaning: j['meaning'] as String,
        focus: j['focus'] as String,
      );
}

class ChoiceQuestion {
  const ChoiceQuestion({
    required this.prompt,
    required this.question,
    required this.options,
    required this.answer,
    this.translit = '',
  });

  final String prompt;
  final String question;
  final List<String> options;
  final String answer;
  final String translit;

  factory ChoiceQuestion.fromJson(Map<String, dynamic> j, String promptKey) =>
      ChoiceQuestion(
        prompt: j[promptKey] as String,
        question: j['question'] as String,
        options: List<String>.from(j['options'] as List),
        answer: j['answer'] as String,
        translit: (j['translit'] as String?) ?? '',
      );
}

class MatchPair {
  const MatchPair({required this.left, required this.right});

  final String left;
  final String right;

  factory MatchPair.fromJson(Map<String, dynamic> j) => MatchPair(
        left: j['left'] as String,
        right: j['right'] as String,
      );
}

class AssessmentPack {
  const AssessmentPack({
    required this.id,
    required this.nodeId,
    required this.titleTe,
    required this.titleEn,
    required this.passOverall,
    required this.minSkill,
    required this.pronunciation,
    required this.reading,
    required this.listening,
    required this.matching,
  });

  final String id;
  final String nodeId;
  final String titleTe;
  final String titleEn;
  final int passOverall;
  final int minSkill;
  final List<PronunciationPrompt> pronunciation;
  final List<ChoiceQuestion> reading;
  final List<ChoiceQuestion> listening;
  final List<MatchPair> matching;

  factory AssessmentPack.fromJson(Map<String, dynamic> j) => AssessmentPack(
        id: j['id'] as String,
        nodeId: j['node_id'] as String,
        titleTe: j['title_te'] as String,
        titleEn: j['title_en'] as String,
        passOverall: j['pass_overall'] as int,
        minSkill: j['min_skill'] as int,
        pronunciation: (j['pronunciation'] as List)
            .map((e) => PronunciationPrompt.fromJson(e as Map<String, dynamic>))
            .toList(),
        reading: (j['reading'] as List)
            .map((e) => ChoiceQuestion.fromJson(
                e as Map<String, dynamic>, 'prompt_te'))
            .toList(),
        listening: (j['listening'] as List)
            .map((e) => ChoiceQuestion.fromJson(
                e as Map<String, dynamic>, 'audio_text'))
            .toList(),
        matching: (j['matching'] as List)
            .map((e) => MatchPair.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SentenceTrainItem {
  const SentenceTrainItem({
    required this.id,
    required this.grade,
    required this.nodeId,
    required this.english,
    required this.tokensCorrect,
    required this.vibhaktiNote,
    required this.spoken,
    required this.formal,
  });

  final String id;
  final int grade;
  final String nodeId;
  final String english;
  final List<String> tokensCorrect;
  final String vibhaktiNote;
  final String spoken;
  final String formal;

  factory SentenceTrainItem.fromJson(Map<String, dynamic> j) =>
      SentenceTrainItem(
        id: j['id'] as String,
        grade: j['grade'] as int,
        nodeId: j['node_id'] as String,
        english: j['english'] as String,
        tokensCorrect: List<String>.from(j['tokens_correct'] as List),
        vibhaktiNote: j['vibhakti_note'] as String,
        spoken: j['spoken'] as String,
        formal: j['formal'] as String,
      );
}

class SandhiNinjaItem {
  const SandhiNinjaItem({
    required this.id,
    required this.grade,
    required this.nodeId,
    required this.compound,
    required this.part1,
    required this.part2,
    required this.ruleTe,
    required this.ruleEn,
    required this.distractorRules,
  });

  final String id;
  final int grade;
  final String nodeId;
  final String compound;
  final String part1;
  final String part2;
  final String ruleTe;
  final String ruleEn;
  final List<String> distractorRules;

  factory SandhiNinjaItem.fromJson(Map<String, dynamic> j) => SandhiNinjaItem(
        id: j['id'] as String,
        grade: j['grade'] as int,
        nodeId: j['node_id'] as String,
        compound: j['compound'] as String,
        part1: j['part1'] as String,
        part2: j['part2'] as String,
        ruleTe: j['rule_te'] as String,
        ruleEn: j['rule_en'] as String,
        distractorRules: List<String>.from(j['distractor_rules'] as List),
      );
}

class VerbFormRow {
  const VerbFormRow({
    required this.pronoun,
    required this.past,
    required this.present,
    required this.future,
    required this.formalPresent,
  });

  final String pronoun;
  final String past;
  final String present;
  final String future;
  final String formalPresent;

  factory VerbFormRow.fromJson(Map<String, dynamic> j) => VerbFormRow(
        pronoun: j['pronoun'] as String,
        past: j['past'] as String,
        present: j['present'] as String,
        future: j['future'] as String,
        formalPresent: j['formal_present'] as String,
      );
}

class VerbConjugationGroup {
  const VerbConjugationGroup({
    required this.verbRoot,
    required this.meaning,
    required this.translit,
    required this.forms,
  });

  final String verbRoot;
  final String meaning;
  final String translit;
  final List<VerbFormRow> forms;

  factory VerbConjugationGroup.fromJson(Map<String, dynamic> j) =>
      VerbConjugationGroup(
        verbRoot: j['verb_root'] as String,
        meaning: j['meaning'] as String,
        translit: j['translit'] as String,
        forms: (j['forms'] as List)
            .map((e) => VerbFormRow.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ChandassuAlankaramItem {
  const ChandassuAlankaramItem({
    required this.id,
    required this.type,
    required this.grade,
    required this.nodeId,
    required this.sampleTe,
    required this.explanation,
    this.syllables = const [],
    this.marks = const [],
    this.ganaName = '',
    this.answer = '',
    this.options = const [],
  });

  final String id;
  final String type; // 'chandassu' | 'alankaram'
  final int grade;
  final String nodeId;
  final String sampleTe;
  final String explanation;
  final List<String> syllables;
  final List<String> marks;
  final String ganaName;
  final String answer;
  final List<String> options;

  factory ChandassuAlankaramItem.fromJson(Map<String, dynamic> j) =>
      ChandassuAlankaramItem(
        id: j['id'] as String,
        type: j['type'] as String,
        grade: j['grade'] as int,
        nodeId: j['node_id'] as String,
        sampleTe: j['sample_te'] as String,
        explanation: j['explanation'] as String,
        syllables: j['syllables'] == null
            ? const []
            : List<String>.from(j['syllables'] as List),
        marks: j['marks'] == null
            ? const []
            : List<String>.from(j['marks'] as List),
        ganaName: (j['gana_name'] as String?) ?? '',
        answer: (j['answer'] as String?) ?? '',
        options: j['options'] == null
            ? const []
            : List<String>.from(j['options'] as List),
      );
}

class GrammarLabsData {
  const GrammarLabsData({
    required this.sentenceTrain,
    required this.sandhiNinja,
    required this.verbConjugations,
    required this.chandassuAndAlankaram,
  });

  final List<SentenceTrainItem> sentenceTrain;
  final List<SandhiNinjaItem> sandhiNinja;
  final List<VerbConjugationGroup> verbConjugations;
  final List<ChandassuAlankaramItem> chandassuAndAlankaram;

  factory GrammarLabsData.fromJson(Map<String, dynamic> j) => GrammarLabsData(
        sentenceTrain: (j['sentence_train'] as List)
            .map((e) => SentenceTrainItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        sandhiNinja: (j['sandhi_ninja'] as List)
            .map((e) => SandhiNinjaItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        verbConjugations: (j['verb_conjugations'] as List)
            .map(
                (e) => VerbConjugationGroup.fromJson(e as Map<String, dynamic>))
            .toList(),
        chandassuAndAlankaram: (j['chandassu_and_alankaram'] as List)
            .map((e) =>
                ChandassuAlankaramItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class DictionaryEntry {
  const DictionaryEntry({
    required this.en,
    required this.te,
    required this.meanings,
    required this.quizReady,
  });

  final String en;
  final String te;
  final String meanings;
  final bool quizReady;

  factory DictionaryEntry.fromJson(Map<String, dynamic> j) => DictionaryEntry(
        en: j['en'] as String,
        te: j['te'] as String,
        meanings: (j['m'] as String?) ?? (j['te'] as String),
        quizReady: (j['q'] as int?) == 1,
      );
}

class PadyaWordTiming {
  const PadyaWordTiming({
    required this.text,
    required this.spoken,
    required this.startMs,
    required this.endMs,
    required this.wordDurationMs,
  });

  final String text;
  final String spoken;
  final int startMs;
  final int endMs;
  final int wordDurationMs;

  factory PadyaWordTiming.fromJson(Map<String, dynamic> j) => PadyaWordTiming(
        text: j['text'] as String,
        spoken: (j['spoken'] as String?) ?? (j['text'] as String),
        startMs: j['start_ms'] as int,
        endMs: j['end_ms'] as int,
        wordDurationMs: (j['word_duration_ms'] as int?) ?? 700,
      );
}

class PadyaLine {
  const PadyaLine({
    required this.text,
    required this.translit,
    required this.durationMs,
    required this.words,
  });

  final String text;
  final String translit;
  final int durationMs;
  final List<PadyaWordTiming> words;

  factory PadyaLine.fromJson(Map<String, dynamic> j) => PadyaLine(
        text: j['text'] as String,
        translit: (j['translit'] as String?) ?? '',
        durationMs: j['duration_ms'] as int,
        words: (j['words'] as List)
            .map((e) => PadyaWordTiming.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PadyaRatnam {
  const PadyaRatnam({
    required this.id,
    required this.number,
    required this.page,
    required this.poetTe,
    required this.poetEn,
    required this.titleTe,
    required this.titleEn,
    required this.imageAsset,
    required this.meaningTe,
    required this.meaningEn,
    required this.lines,
  });

  final String id;
  final int number;
  final int page;
  final String poetTe;
  final String poetEn;
  final String titleTe;
  final String titleEn;
  final String imageAsset;
  final String meaningTe;
  final String meaningEn;
  final List<PadyaLine> lines;

  factory PadyaRatnam.fromJson(Map<String, dynamic> j) => PadyaRatnam(
        id: j['id'] as String,
        number: j['number'] as int,
        page: j['page'] as int,
        poetTe: j['poet_te'] as String,
        poetEn: j['poet_en'] as String,
        titleTe: j['title_te'] as String,
        titleEn: j['title_en'] as String,
        imageAsset: j['image_asset'] as String,
        meaningTe: j['meaning_te'] as String,
        meaningEn: j['meaning_en'] as String,
        lines: (j['lines'] as List)
            .map((e) => PadyaLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CurriculumBundle {
  const CurriculumBundle({
    required this.graphNodes,
    required this.varnamala,
    required this.crosswords,
    required this.pictureWords,
    required this.assessments,
    required this.grammarLabs,
    this.padyaRatnalu = const [],
  });

  final List<LearningGraphNode> graphNodes;
  final VarnamalaData varnamala;
  final List<CrosswordPuzzle> crosswords;
  final List<PictureWordCard> pictureWords;
  final List<AssessmentPack> assessments;
  final GrammarLabsData grammarLabs;
  final List<PadyaRatnam> padyaRatnalu;
}
