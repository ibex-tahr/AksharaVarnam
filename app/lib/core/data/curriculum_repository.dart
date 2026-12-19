import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fsrs/fsrs_engine.dart';
import '../roles/role_models.dart';
import '../services/speech_service.dart';
import 'curriculum_models.dart';

enum LearnerTrack { beginner, heritage, intermediate }

/// Loads bundled offline Grade 1–10 Telugu JSON assets.
class CurriculumRepository {
  Future<CurriculumBundle> loadAll() async {
    final graphRaw =
        await rootBundle.loadString('assets/curriculum/learning_graph.json');
    final varnaRaw = await rootBundle
        .loadString('assets/curriculum/varnamala_and_gunintalu.json');
    final cwRaw =
        await rootBundle.loadString('assets/curriculum/crosswords.json');
    final pwRaw =
        await rootBundle.loadString('assets/curriculum/picture_words.json');
    final tbPwRaw = await rootBundle
        .loadString('assets/curriculum/textbook_picture_quiz.json');
    final assessRaw =
        await rootBundle.loadString('assets/curriculum/assessments.json');
    final grammarRaw =
        await rootBundle.loadString('assets/curriculum/grammar_labs.json');
    final padyaRaw =
        await rootBundle.loadString('assets/curriculum/padya_ratnalu.json');

    final graphNodes = (jsonDecode(graphRaw) as List)
        .map((e) => LearningGraphNode.fromJson(e as Map<String, dynamic>))
        .toList();
    final varnamala =
        VarnamalaData.fromJson(jsonDecode(varnaRaw) as Map<String, dynamic>);
    final crosswords = (jsonDecode(cwRaw) as List)
        .map((e) => CrosswordPuzzle.fromJson(e as Map<String, dynamic>))
        .toList();
    final textbookPictureWords = (jsonDecode(tbPwRaw) as List)
        .map((e) => PictureWordCard.fromTextbookJson(e as Map<String, dynamic>))
        .toList();
    final basePictureWords = (jsonDecode(pwRaw) as List)
        .map((e) => PictureWordCard.fromJson(e as Map<String, dynamic>))
        .toList();
    final pictureWords = [...textbookPictureWords, ...basePictureWords];
    final assessments = (jsonDecode(assessRaw) as List)
        .map((e) => AssessmentPack.fromJson(e as Map<String, dynamic>))
        .toList();
    final grammarLabs =
        GrammarLabsData.fromJson(jsonDecode(grammarRaw) as Map<String, dynamic>);
    final padyaRatnalu = (jsonDecode(padyaRaw) as List)
        .map((e) => PadyaRatnam.fromJson(e as Map<String, dynamic>))
        .toList();

    return CurriculumBundle(
      graphNodes: graphNodes,
      varnamala: varnamala,
      crosswords: crosswords,
      pictureWords: pictureWords,
      assessments: assessments,
      grammarLabs: grammarLabs,
      padyaRatnalu: padyaRatnalu,
    );
  }
}

class LearnerProgressState {
  const LearnerProgressState({
    this.userName = 'Learner',
    this.activeRole = AppRole.student,
    this.track = LearnerTrack.beginner,
    this.showTransliteration = true,
    this.selectedVoiceId = '',
    this.speechRate = 1.0,
    this.xp = 0,
    this.streakDays = 1,
    this.lastStudyDate = '',
    this.masteredNodeIds = const {},
    this.fsrsCards = const {},
    this.fourSkillRecords = const {},
    this.assignments = const [],
    this.contentWorkflow = const [],
    this.resume = const ResumeCheckpoint(),
    this.hydrated = false,
  });

  final String userName;
  final AppRole activeRole;
  final LearnerTrack track;
  final bool showTransliteration;
  final String selectedVoiceId;
  final double speechRate;
  final int xp;
  final int streakDays;
  final String lastStudyDate;
  final Set<String> masteredNodeIds;
  final Map<String, FsrsCard> fsrsCards;
  final Map<String, FourSkillRecord> fourSkillRecords;
  final List<LearningAssignment> assignments;
  final List<ContentWorkflowItem> contentWorkflow;
  final ResumeCheckpoint resume;
  final bool hydrated;

  bool isNodeUnlocked(LearningGraphNode node) {
    if (track == LearnerTrack.intermediate && node.grade <= 4) return true;
    if (track == LearnerTrack.heritage && node.grade <= 1) return true;
    if (node.prereqs.isEmpty) return true;
    return node.prereqs.every(masteredNodeIds.contains);
  }

  /// Newly published Picture–Word items created via Creator → Validator → Publisher.
  List<PictureWordCard> get publishedPictureWords => contentWorkflow
      .where((c) =>
          c.status == ContentWorkflowStatus.published &&
          c.contentType == 'picture_word')
      .map(
        (c) => PictureWordCard(
          id: c.id,
          mode: 1,
          grade: c.grade,
          nodeId: c.nodeId,
          word: c.teluguWord,
          translit: c.translit,
          meaning: c.meaningEn,
          emoji: c.emoji,
          trapWords: const ['పడవ', 'పనస'],
        ),
      )
      .toList();

  /// Number of FSRS cards currently due for spaced repetition review.
  int dueReviewCount([DateTime? now]) {
    final t = now ?? DateTime.now().toUtc();
    return fsrsCards.values.where((c) => !c.dueAt.isAfter(t)).length;
  }

  LearnerProgressState copyWith({
    String? userName,
    AppRole? activeRole,
    LearnerTrack? track,
    bool? showTransliteration,
    String? selectedVoiceId,
    double? speechRate,
    int? xp,
    int? streakDays,
    String? lastStudyDate,
    Set<String>? masteredNodeIds,
    Map<String, FsrsCard>? fsrsCards,
    Map<String, FourSkillRecord>? fourSkillRecords,
    List<LearningAssignment>? assignments,
    List<ContentWorkflowItem>? contentWorkflow,
    ResumeCheckpoint? resume,
    bool? hydrated,
  }) =>
      LearnerProgressState(
        userName: userName ?? this.userName,
        activeRole: activeRole ?? this.activeRole,
        track: track ?? this.track,
        showTransliteration: showTransliteration ?? this.showTransliteration,
        selectedVoiceId: selectedVoiceId ?? this.selectedVoiceId,
        speechRate: speechRate ?? this.speechRate,
        xp: xp ?? this.xp,
        streakDays: streakDays ?? this.streakDays,
        lastStudyDate: lastStudyDate ?? this.lastStudyDate,
        masteredNodeIds: masteredNodeIds ?? this.masteredNodeIds,
        fsrsCards: fsrsCards ?? this.fsrsCards,
        fourSkillRecords: fourSkillRecords ?? this.fourSkillRecords,
        assignments: assignments ?? this.assignments,
        contentWorkflow: contentWorkflow ?? this.contentWorkflow,
        resume: resume ?? this.resume,
        hydrated: hydrated ?? this.hydrated,
      );

  Map<String, dynamic> toBackupJson() => {
        'version': 2,
        'userName': userName,
        'activeRole': activeRole.name,
        'track': track.name,
        'showTransliteration': showTransliteration,
        'selectedVoiceId': selectedVoiceId,
        'speechRate': speechRate,
        'xp': xp,
        'streakDays': streakDays,
        'lastStudyDate': lastStudyDate,
        'masteredNodeIds': masteredNodeIds.toList(),
        'fsrsCards': fsrsCards.map((k, v) => MapEntry(k, v.toJson())),
        'fourSkillRecords':
            fourSkillRecords.map((k, v) => MapEntry(k, v.toJson())),
        'assignments': assignments.map((a) => a.toJson()).toList(),
        'contentWorkflow': contentWorkflow.map((c) => c.toJson()).toList(),
        'resume': resume.toJson(),
      };

  factory LearnerProgressState.fromBackupJson(Map<String, dynamic> j) =>
      LearnerProgressState(
        userName: (j['userName'] as String?) ?? 'Learner',
        activeRole: AppRole.values.firstWhere(
          (r) => r.name == j['activeRole'],
          orElse: () => AppRole.student,
        ),
        track: LearnerTrack.values.firstWhere(
          (t) => t.name == j['track'],
          orElse: () => LearnerTrack.beginner,
        ),
        showTransliteration: (j['showTransliteration'] as bool?) ?? true,
        selectedVoiceId: (j['selectedVoiceId'] as String?) ?? '',
        speechRate: ((j['speechRate'] as num?) ?? 1.0).toDouble(),
        xp: (j['xp'] as int?) ?? 0,
        streakDays: (j['streakDays'] as int?) ?? 1,
        lastStudyDate: (j['lastStudyDate'] as String?) ?? '',
        masteredNodeIds:
            Set<String>.from((j['masteredNodeIds'] as List?) ?? const []),
        fsrsCards: ((j['fsrsCards'] as Map?) ?? const {}).map(
          (k, v) =>
              MapEntry(k as String, FsrsCard.fromJson(v as Map<String, dynamic>)),
        ),
        fourSkillRecords: ((j['fourSkillRecords'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(
            k as String,
            FourSkillRecord.fromJson(v as Map<String, dynamic>),
          ),
        ),
        assignments: ((j['assignments'] as List?) ?? const [])
            .map((e) => LearningAssignment.fromJson(e as Map<String, dynamic>))
            .toList(),
        contentWorkflow: ((j['contentWorkflow'] as List?) ?? const [])
            .map((e) => ContentWorkflowItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        resume: j['resume'] == null
            ? const ResumeCheckpoint()
            : ResumeCheckpoint.fromJson(j['resume'] as Map<String, dynamic>),
        hydrated: true,
      );
}

class ProgressNotifier extends StateNotifier<LearnerProgressState> {
  ProgressNotifier() : super(_initialSeedState()) {
    _hydrate();
  }

  static const _kStateBlob = 'aksharavarnam_state_v2';

  static LearnerProgressState _initialSeedState() {
    final now = DateTime.now().toUtc();
    return LearnerProgressState(
      assignments: [
        LearningAssignment(
          id: 'asgn_1',
          nodeId: 'LG-01',
          title: 'Complete LG-01 Padava Crossword & 4-Skill Test',
          assignedBy: 'Teacher',
          createdAt: now,
        ),
      ],
      contentWorkflow: [
        ContentWorkflowItem(
          id: 'cw_custom_seed_1',
          contentType: 'picture_word',
          grade: 1,
          nodeId: 'LG-02',
          teluguWord: 'కమలం',
          translit: 'kamalaṁ',
          meaningEn: 'Lotus Flower',
          emoji: '🪷',
          extraInfo: 'AP SCERT Class 1 anchor word',
          status: ContentWorkflowStatus.pendingValidation,
          createdBy: 'Creator (Ravi)',
          updatedAt: now,
        ),
      ],
    );
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final blob = prefs.getString(_kStateBlob);
      if (blob != null && blob.isNotEmpty) {
        final decoded = jsonDecode(blob) as Map<String, dynamic>;
        state = LearnerProgressState.fromBackupJson(decoded);
      } else {
        state = state.copyWith(hydrated: true);
      }
    } catch (_) {
      state = state.copyWith(hydrated: true);
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kStateBlob, jsonEncode(state.toBackupJson()));
    } catch (_) {}
  }

  void _touchDailyStreak() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (state.lastStudyDate == today) return;
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    final nextStreak =
        state.lastStudyDate == yesterday ? state.streakDays + 1 : 1;
    state = state.copyWith(lastStudyDate: today, streakDays: nextStreak);
  }

  void setRole(AppRole role, {String? userName}) {
    state = state.copyWith(
      activeRole: role,
      userName: userName ?? state.userName,
    );
    _persist();
  }

  void setTrack(LearnerTrack track) {
    state = state.copyWith(track: track);
    _persist();
  }

  void toggleTransliteration() {
    state = state.copyWith(showTransliteration: !state.showTransliteration);
    _persist();
  }

  void setSelectedVoice(String voiceId) {
    state = state.copyWith(selectedVoiceId: voiceId);
    _persist();
  }

  void setSpeechRate(double rate) {
    state = state.copyWith(speechRate: rate.clamp(0.70, 1.25).toDouble());
    _persist();
  }

  void updateResume(ResumeCheckpoint Function(ResumeCheckpoint current) updater) {
    state = state.copyWith(resume: updater(state.resume));
    _persist();
  }

  void addXp(int points) {
    _touchDailyStreak();
    state = state.copyWith(xp: state.xp + points);
    _persist();
  }

  void markNodeMastered(String nodeId, {int bonusXp = 50}) {
    _touchDailyStreak();
    final updated = {...state.masteredNodeIds, nodeId};
    // Auto-complete matching teacher assignments
    final updatedAsgns = state.assignments
        .map((a) => a.nodeId == nodeId ? a.copyWith(completed: true) : a)
        .toList();
    state = state.copyWith(
      masteredNodeIds: updated,
      assignments: updatedAsgns,
      xp: state.xp + bonusXp,
    );
    _persist();
  }

  void recordFourSkillResult(FourSkillRecord record) {
    _touchDailyStreak();
    final updated = {...state.fourSkillRecords, record.nodeId: record};
    state = state.copyWith(fourSkillRecords: updated);
    if (record.passed) {
      markNodeMastered(record.nodeId, bonusXp: 80);
    } else {
      addXp(20);
    }
  }

  void recordReview(String itemId, String itemType, FsrsRating rating) {
    _touchDailyStreak();
    final existing = state.fsrsCards[itemId] ??
        FsrsCard(
          itemId: itemId,
          itemType: itemType,
          dueAt: DateTime.now().toUtc(),
        );
    final updatedCard = FsrsEngine.review(existing, rating);
    state = state.copyWith(
      fsrsCards: {...state.fsrsCards, itemId: updatedCard},
      xp: state.xp + (rating == FsrsRating.again ? 2 : 10),
    );
    _persist();
  }

  // --- Teacher / Parent Assignment Actions ---

  void addAssignment({required String nodeId, required String title}) {
    if (!state.activeRole.canAssign) return;
    final item = LearningAssignment(
      id: 'asgn_${DateTime.now().millisecondsSinceEpoch}',
      nodeId: nodeId,
      title: title,
      assignedBy: '${state.activeRole.labelEn} (${state.userName})',
      createdAt: DateTime.now().toUtc(),
    );
    state = state.copyWith(assignments: [item, ...state.assignments]);
    _persist();
  }

  void toggleAssignmentComplete(String id) {
    state = state.copyWith(
      assignments: state.assignments
          .map((a) => a.id == id ? a.copyWith(completed: !a.completed) : a)
          .toList(),
    );
    _persist();
  }

  // --- Multi-Role Content Governance (Create -> Validate -> Publish) ---

  void createContentDraft({
    required String contentType,
    required int grade,
    required String nodeId,
    required String teluguWord,
    required String translit,
    required String meaningEn,
    required String emoji,
    String extraInfo = '',
    bool submitImmediately = true,
  }) {
    if (!state.activeRole.canCreate) return;
    final item = ContentWorkflowItem(
      id: 'cnt_${DateTime.now().millisecondsSinceEpoch}',
      contentType: contentType,
      grade: grade,
      nodeId: nodeId,
      teluguWord: teluguWord.trim(),
      translit: translit.trim(),
      meaningEn: meaningEn.trim(),
      emoji: emoji.trim().isEmpty ? '📝' : emoji.trim(),
      extraInfo: extraInfo.trim(),
      status: submitImmediately
          ? ContentWorkflowStatus.pendingValidation
          : ContentWorkflowStatus.draft,
      createdBy: '${state.activeRole.labelEn} (${state.userName})',
      updatedAt: DateTime.now().toUtc(),
    );
    state = state.copyWith(contentWorkflow: [item, ...state.contentWorkflow]);
    _persist();
  }

  void validateContent(String id, {required bool approve, String note = ''}) {
    if (!state.activeRole.canValidate) return;
    state = state.copyWith(
      contentWorkflow: state.contentWorkflow.map((c) {
        if (c.id != id) return c;
        return c.copyWith(
          status: approve
              ? ContentWorkflowStatus.validated
              : ContentWorkflowStatus.changesRequested,
          validatedBy: '${state.activeRole.labelEn} (${state.userName})',
          reviewerNote: note,
          updatedAt: DateTime.now().toUtc(),
        );
      }).toList(),
    );
    _persist();
  }

  void publishContent(String id, {required bool publish}) {
    if (!state.activeRole.canPublish) return;
    state = state.copyWith(
      contentWorkflow: state.contentWorkflow.map((c) {
        if (c.id != id) return c;
        return c.copyWith(
          status: publish
              ? ContentWorkflowStatus.published
              : ContentWorkflowStatus.validated,
          publishedBy: '${state.activeRole.labelEn} (${state.userName})',
          updatedAt: DateTime.now().toUtc(),
        );
      }).toList(),
    );
    _persist();
  }

  // --- Portable Backup Export / Import for Cross-Device PWA Continuity ---

  String exportBackupJson() =>
      const JsonEncoder.withIndent('  ').convert(state.toBackupJson());

  bool importBackupJson(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = LearnerProgressState.fromBackupJson(decoded);
      _persist();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final speechServiceProvider = Provider<TeluguSpeechService>((ref) {
  final service = TeluguSpeechService();
  ref.listen<LearnerProgressState>(progressProvider, (_, next) {
    service.setVoice(next.selectedVoiceId);
    service.setSpeechRate(next.speechRate);
  });
  ref.onDispose(service.stop);
  return service;
});

final curriculumProvider = FutureProvider<CurriculumBundle>((ref) async {
  final speech = ref.read(speechServiceProvider);
  await speech.preloadManifest();
  final prefs = ref.read(progressProvider);
  speech.setVoice(prefs.selectedVoiceId);
  speech.setSpeechRate(prefs.speechRate);
  return CurriculumRepository().loadAll();
});

final dictionaryProvider = FutureProvider<List<DictionaryEntry>>((ref) async {
  final raw =
      await rootBundle.loadString('assets/curriculum/dictionary_en_te.json');
  final decoded = jsonDecode(raw) as List;
  return decoded
      .map((e) => DictionaryEntry.fromJson(e as Map<String, dynamic>))
      .toList();
});

final progressProvider =
    StateNotifierProvider<ProgressNotifier, LearnerProgressState>((ref) {
  return ProgressNotifier();
});
