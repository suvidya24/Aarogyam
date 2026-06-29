/// Holds the in-memory assessment state for a single chat session.
///
/// An instance is created when a session is first interacted with and lives
/// in [ChatProvider._sessionStates] keyed by [sessionId]. It is never
/// persisted to Firestore — if the app restarts, the fallback engine
/// gracefully re-detects the symptom type from message history.
class SessionAssessmentState {
  /// The active symptom flow, e.g. 'back_pain', 'fever', 'headache'.
  /// Null until the first symptom keyword is detected.
  String? symptomType;

  /// 0-indexed position in the current flow's question list.
  /// Stage 0 = first question, stage N = ready for final assessment.
  int stage;

  /// Collected answers keyed by the question's data key.
  /// e.g. { 'location': 'lower back', 'severity': '7', 'onset': 'suddenly' }
  Map<String, String> data;

  /// Detected language for this session: 'en', 'hi', or 'mr'.
  String language;

  SessionAssessmentState({
    this.symptomType,
    this.stage = 0,
    Map<String, String>? data,
    this.language = 'en',
  }) : data = data ?? {};

  /// Reset to initial state (called when a new session starts or is selected).
  void reset() {
    symptomType = null;
    stage = 0;
    data = {};
    language = 'en';
  }

  @override
  String toString() =>
      'SessionAssessmentState(type=$symptomType, stage=$stage, lang=$language, data=$data)';
}
