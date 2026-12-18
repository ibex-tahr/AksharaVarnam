import '../telugu/akshara_utils.dart';

/// Six distinct platform roles for AksharaVarnam.
enum AppRole {
  student,
  parent,
  teacher,
  creator,
  validator,
  publisher,
}

extension AppRoleX on AppRole {
  String get labelEn => switch (this) {
        AppRole.student => 'Student',
        AppRole.parent => 'Parent',
        AppRole.teacher => 'Teacher',
        AppRole.creator => 'Content Creator',
        AppRole.validator => 'Validator',
        AppRole.publisher => 'Publisher',
      };

  String get labelTe => switch (this) {
        AppRole.student => 'విద్యార్థి',
        AppRole.parent => 'తల్లిదండ్రులు',
        AppRole.teacher => 'ఉపాధ్యాయుడు',
        AppRole.creator => 'రచయిత',
        AppRole.validator => 'పరిశీలకుడు',
        AppRole.publisher => 'ప్రచురణకర్త',
      };

  String get description => switch (this) {
        AppRole.student => 'Learn script, play games, take 4-skill tests & grow your garden',
        AppRole.parent => 'Track child progress, 4-skill mastery, streak & FSRS weak spots',
        AppRole.teacher => 'Monitor learners, assign Grade 1–10 nodes & review scores',
        AppRole.creator => 'Draft new Telugu picture-words, sandhi items & quiz prompts',
        AppRole.validator => 'Verify Telugu spelling, Akshara clusters & approve drafts',
        AppRole.publisher => 'Publish validated content live into the app curriculum',
      };

  bool get canCreate => this == AppRole.creator || this == AppRole.teacher;
  bool get canValidate => this == AppRole.validator;
  bool get canPublish => this == AppRole.publisher;
  bool get canAssign => this == AppRole.teacher || this == AppRole.parent;
}

enum ContentWorkflowStatus {
  draft,
  pendingValidation,
  validated,
  changesRequested,
  published,
}

extension ContentWorkflowStatusX on ContentWorkflowStatus {
  String get label => switch (this) {
        ContentWorkflowStatus.draft => 'Draft',
        ContentWorkflowStatus.pendingValidation => 'Pending Validation',
        ContentWorkflowStatus.validated => 'Validated (Ready to Publish)',
        ContentWorkflowStatus.changesRequested => 'Changes Requested',
        ContentWorkflowStatus.published => 'Published Live',
      };
}

/// Content item created by a Creator, reviewed by a Validator, and released by a Publisher.
class ContentWorkflowItem {
  const ContentWorkflowItem({
    required this.id,
    required this.contentType, // 'picture_word' | 'sandhi' | 'lesson_tip'
    required this.grade,
    required this.nodeId,
    required this.teluguWord,
    required this.translit,
    required this.meaningEn,
    required this.emoji,
    this.extraInfo = '',
    this.status = ContentWorkflowStatus.draft,
    required this.createdBy,
    this.validatedBy,
    this.publishedBy,
    this.reviewerNote = '',
    required this.updatedAt,
  });

  final String id;
  final String contentType;
  final int grade;
  final String nodeId;
  final String teluguWord;
  final String translit;
  final String meaningEn;
  final String emoji;
  final String extraInfo;
  final ContentWorkflowStatus status;
  final String createdBy;
  final String? validatedBy;
  final String? publishedBy;
  final String reviewerNote;
  final DateTime updatedAt;

  List<String> get aksharas => AksharaUtils.tokenize(teluguWord);

  ContentWorkflowItem copyWith({
    ContentWorkflowStatus? status,
    String? validatedBy,
    String? publishedBy,
    String? reviewerNote,
    DateTime? updatedAt,
  }) =>
      ContentWorkflowItem(
        id: id,
        contentType: contentType,
        grade: grade,
        nodeId: nodeId,
        teluguWord: teluguWord,
        translit: translit,
        meaningEn: meaningEn,
        emoji: emoji,
        extraInfo: extraInfo,
        status: status ?? this.status,
        createdBy: createdBy,
        validatedBy: validatedBy ?? this.validatedBy,
        publishedBy: publishedBy ?? this.publishedBy,
        reviewerNote: reviewerNote ?? this.reviewerNote,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'contentType': contentType,
        'grade': grade,
        'nodeId': nodeId,
        'teluguWord': teluguWord,
        'translit': translit,
        'meaningEn': meaningEn,
        'emoji': emoji,
        'extraInfo': extraInfo,
        'status': status.name,
        'createdBy': createdBy,
        'validatedBy': validatedBy,
        'publishedBy': publishedBy,
        'reviewerNote': reviewerNote,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ContentWorkflowItem.fromJson(Map<String, dynamic> j) =>
      ContentWorkflowItem(
        id: j['id'] as String,
        contentType: j['contentType'] as String,
        grade: j['grade'] as int,
        nodeId: j['nodeId'] as String,
        teluguWord: j['teluguWord'] as String,
        translit: j['translit'] as String,
        meaningEn: j['meaningEn'] as String,
        emoji: (j['emoji'] as String?) ?? '📝',
        extraInfo: (j['extraInfo'] as String?) ?? '',
        status: ContentWorkflowStatus.values.firstWhere(
          (s) => s.name == j['status'],
          orElse: () => ContentWorkflowStatus.draft,
        ),
        createdBy: j['createdBy'] as String,
        validatedBy: j['validatedBy'] as String?,
        publishedBy: j['publishedBy'] as String?,
        reviewerNote: (j['reviewerNote'] as String?) ?? '',
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

/// Assignment issued by a Teacher or Parent for a Student.
class LearningAssignment {
  const LearningAssignment({
    required this.id,
    required this.nodeId,
    required this.title,
    required this.assignedBy,
    this.completed = false,
    required this.createdAt,
  });

  final String id;
  final String nodeId;
  final String title;
  final String assignedBy;
  final bool completed;
  final DateTime createdAt;

  LearningAssignment copyWith({bool? completed}) => LearningAssignment(
        id: id,
        nodeId: nodeId,
        title: title,
        assignedBy: assignedBy,
        completed: completed ?? this.completed,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nodeId': nodeId,
        'title': title,
        'assignedBy': assignedBy,
        'completed': completed,
        'createdAt': createdAt.toIso8601String(),
      };

  factory LearningAssignment.fromJson(Map<String, dynamic> j) =>
      LearningAssignment(
        id: j['id'] as String,
        nodeId: j['nodeId'] as String,
        title: j['title'] as String,
        assignedBy: j['assignedBy'] as String,
        completed: (j['completed'] as bool?) ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// Recorded 4-skill assessment result for Parent/Teacher dashboards & resume.
class FourSkillRecord {
  const FourSkillRecord({
    required this.nodeId,
    required this.pronunciation,
    required this.reading,
    required this.listening,
    required this.matching,
    required this.overall,
    required this.passed,
    required this.completedAt,
  });

  final String nodeId;
  final int pronunciation;
  final int reading;
  final int listening;
  final int matching;
  final int overall;
  final bool passed;
  final DateTime completedAt;

  Map<String, dynamic> toJson() => {
        'nodeId': nodeId,
        'pronunciation': pronunciation,
        'reading': reading,
        'listening': listening,
        'matching': matching,
        'overall': overall,
        'passed': passed,
        'completedAt': completedAt.toIso8601String(),
      };

  factory FourSkillRecord.fromJson(Map<String, dynamic> j) => FourSkillRecord(
        nodeId: j['nodeId'] as String,
        pronunciation: j['pronunciation'] as int,
        reading: j['reading'] as int,
        listening: j['listening'] as int,
        matching: j['matching'] as int,
        overall: j['overall'] as int,
        passed: j['passed'] as bool,
        completedAt: DateTime.parse(j['completedAt'] as String),
      );
}

/// Captures exact position in the app so the learner resumes seamlessly on reopen.
class ResumeCheckpoint {
  const ResumeCheckpoint({
    this.tabIndex = 0,
    this.subIndex = 0,
    this.activityLabel = 'LG-01 · First Words (పడవ, పనస)',
    this.lastNodeId = 'LG-01',
    this.lastGlyph = 'ప',
    this.crosswordPuzzleIdx = 0,
    this.crosswordCells = const {},
    this.pictureWordMode = 1,
    this.pictureWordIdx = 0,
    this.updatedAtIso = '',
  });

  final int tabIndex;
  final int subIndex;
  final String activityLabel;
  final String lastNodeId;
  final String lastGlyph;
  final int crosswordPuzzleIdx;
  final Map<String, String> crosswordCells;
  final int pictureWordMode;
  final int pictureWordIdx;
  final String updatedAtIso;

  ResumeCheckpoint copyWith({
    int? tabIndex,
    int? subIndex,
    String? activityLabel,
    String? lastNodeId,
    String? lastGlyph,
    int? crosswordPuzzleIdx,
    Map<String, String>? crosswordCells,
    int? pictureWordMode,
    int? pictureWordIdx,
    String? updatedAtIso,
  }) =>
      ResumeCheckpoint(
        tabIndex: tabIndex ?? this.tabIndex,
        subIndex: subIndex ?? this.subIndex,
        activityLabel: activityLabel ?? this.activityLabel,
        lastNodeId: lastNodeId ?? this.lastNodeId,
        lastGlyph: lastGlyph ?? this.lastGlyph,
        crosswordPuzzleIdx: crosswordPuzzleIdx ?? this.crosswordPuzzleIdx,
        crosswordCells: crosswordCells ?? this.crosswordCells,
        pictureWordMode: pictureWordMode ?? this.pictureWordMode,
        pictureWordIdx: pictureWordIdx ?? this.pictureWordIdx,
        updatedAtIso: updatedAtIso ?? DateTime.now().toIso8601String(),
      );

  Map<String, dynamic> toJson() => {
        'tabIndex': tabIndex,
        'subIndex': subIndex,
        'activityLabel': activityLabel,
        'lastNodeId': lastNodeId,
        'lastGlyph': lastGlyph,
        'crosswordPuzzleIdx': crosswordPuzzleIdx,
        'crosswordCells': crosswordCells,
        'pictureWordMode': pictureWordMode,
        'pictureWordIdx': pictureWordIdx,
        'updatedAtIso': updatedAtIso,
      };

  factory ResumeCheckpoint.fromJson(Map<String, dynamic> j) => ResumeCheckpoint(
        tabIndex: (j['tabIndex'] as int?) ?? 0,
        subIndex: (j['subIndex'] as int?) ?? 0,
        activityLabel:
            (j['activityLabel'] as String?) ?? 'LG-01 · First Words (పడవ, పనస)',
        lastNodeId: (j['lastNodeId'] as String?) ?? 'LG-01',
        lastGlyph: (j['lastGlyph'] as String?) ?? 'ప',
        crosswordPuzzleIdx: (j['crosswordPuzzleIdx'] as int?) ?? 0,
        crosswordCells: Map<String, String>.from(
          (j['crosswordCells'] as Map?) ?? const {},
        ),
        pictureWordMode: (j['pictureWordMode'] as int?) ?? 1,
        pictureWordIdx: (j['pictureWordIdx'] as int?) ?? 0,
        updatedAtIso: (j['updatedAtIso'] as String?) ?? '',
      );
}
