import 'dart:math' as math;

enum FsrsRating { again, hard, good, easy }

enum FsrsCardState { newCard, learning, review, relearning }

/// Immutable spaced-repetition memory state for a glyph, word, or grammar rule.
class FsrsCard {
  const FsrsCard({
    required this.itemId,
    required this.itemType,
    this.stability = 0.0,
    this.difficulty = 5.0,
    this.reps = 0,
    this.lapses = 0,
    this.state = FsrsCardState.newCard,
    required this.dueAt,
    this.lastReviewedAt,
  });

  final String itemId;
  final String itemType; // 'glyph' | 'word' | 'grammar'
  final double stability; // Days until retrievability drops to 90%
  final double difficulty; // 1.0 (easiest) .. 10.0 (hardest)
  final int reps;
  final int lapses;
  final FsrsCardState state;
  final DateTime dueAt;
  final DateTime? lastReviewedAt;

  /// Estimated probability of recall at [now].
  double retrievability(DateTime now) {
    if (stability <= 0 || lastReviewedAt == null) return 0.0;
    final elapsedDays =
        math.max(0.0, now.difference(lastReviewedAt!).inMinutes / 1440.0);
    return math.pow(1.0 + elapsedDays / (9.0 * stability), -1.0).toDouble();
  }

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'itemType': itemType,
        'stability': stability,
        'difficulty': difficulty,
        'reps': reps,
        'lapses': lapses,
        'state': state.name,
        'dueAt': dueAt.toIso8601String(),
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
      };

  factory FsrsCard.fromJson(Map<String, dynamic> json) => FsrsCard(
        itemId: json['itemId'] as String,
        itemType: json['itemType'] as String,
        stability: (json['stability'] as num).toDouble(),
        difficulty: (json['difficulty'] as num).toDouble(),
        reps: json['reps'] as int,
        lapses: json['lapses'] as int,
        state: FsrsCardState.values.firstWhere(
          (e) => e.name == json['state'],
          orElse: () => FsrsCardState.newCard,
        ),
        dueAt: DateTime.parse(json['dueAt'] as String),
        lastReviewedAt: json['lastReviewedAt'] == null
            ? null
            : DateTime.parse(json['lastReviewedAt'] as String),
      );
}

/// Pure-Dart FSRS-inspired Spaced Repetition Scheduler for offline-first retention.
class FsrsEngine {
  static const double desiredRetention = 0.90;

  // Initial stability (in days) for Again, Hard, Good, Easy on a new card
  static const List<double> _initialStability = [0.2, 0.8, 2.4, 6.0];

  /// Schedules the next [FsrsCard] state after a learner review.
  static FsrsCard review(
    FsrsCard card,
    FsrsRating rating, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now().toUtc();
    final ratingIdx = rating.index; // 0..3

    if (card.state == FsrsCardState.newCard) {
      final s0 = _initialStability[ratingIdx];
      final d0 = (6.0 - (ratingIdx - 1) * 1.1).clamp(1.0, 10.0);
      final nextState = rating == FsrsRating.again
          ? FsrsCardState.learning
          : FsrsCardState.review;
      final intervalMinutes = rating == FsrsRating.again
          ? 10
          : math.max(60, (s0 * 1440).round());

      return FsrsCard(
        itemId: card.itemId,
        itemType: card.itemType,
        stability: s0,
        difficulty: d0,
        reps: card.reps + 1,
        lapses: rating == FsrsRating.again ? card.lapses + 1 : card.lapses,
        state: nextState,
        dueAt: timestamp.add(Duration(minutes: intervalMinutes)),
        lastReviewedAt: timestamp,
      );
    }

    final r = card.retrievability(timestamp).clamp(0.05, 1.0);
    final nextDifficulty =
        (card.difficulty - 0.65 * (ratingIdx - 2)).clamp(1.0, 10.0);

    if (rating == FsrsRating.again) {
      final newStability = math.max(0.25, card.stability * 0.35);
      return FsrsCard(
        itemId: card.itemId,
        itemType: card.itemType,
        stability: newStability,
        difficulty: math.min(10.0, card.difficulty + 0.8),
        reps: card.reps + 1,
        lapses: card.lapses + 1,
        state: FsrsCardState.relearning,
        dueAt: timestamp.add(const Duration(minutes: 15)),
        lastReviewedAt: timestamp,
      );
    }

    final ratingBonus = switch (rating) {
      FsrsRating.hard => 0.8,
      FsrsRating.good => 1.0,
      FsrsRating.easy => 1.35,
      FsrsRating.again => 0.35,
    };

    final stabilityFactor =
        1.0 + math.exp(0.6) * (11.0 - nextDifficulty) * (1.0 - r * 0.5) * 0.18;
    final nextStability =
        math.max(card.stability + 0.5, card.stability * stabilityFactor * ratingBonus);

    final nextDays = math.max(1, nextStability.round());
    return FsrsCard(
      itemId: card.itemId,
      itemType: card.itemType,
      stability: nextStability,
      difficulty: nextDifficulty,
      reps: card.reps + 1,
      lapses: card.lapses,
      state: FsrsCardState.review,
      dueAt: timestamp.add(Duration(days: nextDays)),
      lastReviewedAt: timestamp,
    );
  }
}
