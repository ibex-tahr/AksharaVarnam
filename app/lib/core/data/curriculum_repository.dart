import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fsrs/fsrs_engine.dart';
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
    final assessRaw =
        await rootBundle.loadString('assets/curriculum/assessments.json');

    final graphNodes = (jsonDecode(graphRaw) as List)
        .map((e) => LearningGraphNode.fromJson(e as Map<String, dynamic>))
        .toList();
    final varnamala =
        VarnamalaData.fromJson(jsonDecode(varnaRaw) as Map<String, dynamic>);
    final crosswords = (jsonDecode(cwRaw) as List)
        .map((e) => CrosswordPuzzle.fromJson(e as Map<String, dynamic>))
        .toList();
    final pictureWords = (jsonDecode(pwRaw) as List)
        .map((e) => PictureWordCard.fromJson(e as Map<String, dynamic>))
        .toList();
    final assessments = (jsonDecode(assessRaw) as List)
        .map((e) => AssessmentPack.fromJson(e as Map<String, dynamic>))
        .toList();

    return CurriculumBundle(
      graphNodes: graphNodes,
      varnamala: varnamala,
      crosswords: crosswords,
      pictureWords: pictureWords,
      assessments: assessments,
    );
  }
}

class LearnerProgressState {
  const LearnerProgressState({
    this.track = LearnerTrack.beginner,
    this.showTransliteration = true,
    this.xp = 0,
    this.masteredNodeIds = const {},
    this.fsrsCards = const {},
  });

  final LearnerTrack track;
  final bool showTransliteration;
  final int xp;
  final Set<String> masteredNodeIds;
  final Map<String, FsrsCard> fsrsCards;

  bool isNodeUnlocked(LearningGraphNode node) {
    if (track == LearnerTrack.intermediate && node.grade <= 4) return true;
    if (track == LearnerTrack.heritage && node.grade <= 1) return true;
    if (node.prereqs.isEmpty) return true;
    return node.prereqs.every(masteredNodeIds.contains);
  }

  LearnerProgressState copyWith({
    LearnerTrack? track,
    bool? showTransliteration,
    int? xp,
    Set<String>? masteredNodeIds,
    Map<String, FsrsCard>? fsrsCards,
  }) =>
      LearnerProgressState(
        track: track ?? this.track,
        showTransliteration: showTransliteration ?? this.showTransliteration,
        xp: xp ?? this.xp,
        masteredNodeIds: masteredNodeIds ?? this.masteredNodeIds,
        fsrsCards: fsrsCards ?? this.fsrsCards,
      );
}

class ProgressNotifier extends StateNotifier<LearnerProgressState> {
  ProgressNotifier() : super(const LearnerProgressState()) {
    _hydrate();
  }

  static const _kMastered = 'akshara_mastered_nodes';
  static const _kXp = 'akshara_xp';
  static const _kTrack = 'akshara_track';
  static const _kTranslit = 'akshara_show_translit';

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mastered = (prefs.getStringList(_kMastered) ?? const []).toSet();
      final xp = prefs.getInt(_kXp) ?? 0;
      final trackName = prefs.getString(_kTrack) ?? LearnerTrack.beginner.name;
      final showTranslit = prefs.getBool(_kTranslit) ?? true;
      state = state.copyWith(
        masteredNodeIds: mastered,
        xp: xp,
        track: LearnerTrack.values.firstWhere(
          (t) => t.name == trackName,
          orElse: () => LearnerTrack.beginner,
        ),
        showTransliteration: showTranslit,
      );
    } catch (_) {
      // Safe fallback in widget tests
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kMastered, state.masteredNodeIds.toList());
      await prefs.setInt(_kXp, state.xp);
      await prefs.setString(_kTrack, state.track.name);
      await prefs.setBool(_kTranslit, state.showTransliteration);
    } catch (_) {}
  }

  void setTrack(LearnerTrack track) {
    state = state.copyWith(track: track);
    _persist();
  }

  void toggleTransliteration() {
    state = state.copyWith(showTransliteration: !state.showTransliteration);
    _persist();
  }

  void addXp(int points) {
    state = state.copyWith(xp: state.xp + points);
    _persist();
  }

  void markNodeMastered(String nodeId, {int bonusXp = 50}) {
    final updated = {...state.masteredNodeIds, nodeId};
    state = state.copyWith(masteredNodeIds: updated, xp: state.xp + bonusXp);
    _persist();
  }

  void recordReview(String itemId, String itemType, FsrsRating rating) {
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
}

final speechServiceProvider = Provider<TeluguSpeechService>((ref) {
  final service = TeluguSpeechService();
  ref.onDispose(service.stop);
  return service;
});

final curriculumProvider = FutureProvider<CurriculumBundle>((ref) async {
  return CurriculumRepository().loadAll();
});

final progressProvider =
    StateNotifierProvider<ProgressNotifier, LearnerProgressState>((ref) {
  return ProgressNotifier();
});
