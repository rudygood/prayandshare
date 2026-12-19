class FirestorePaths {
  static const String users = 'users';
  static const String publicProfiles = 'publicProfiles';
  static const String topics = 'topics';
  static const String schedules = 'schedules';
  static const String circles = 'circles';
  static const String invites = 'invites';

  static String notes(String topicId) => '$topics/$topicId/notes';
  static String adopters(String topicId) => '$topics/$topicId/adopters';
  static String members(String circleId) => '$circles/$circleId/members';
  static String suggestions(String circleId) =>
      '$circles/$circleId/suggestions';
  static String completions(String uid) => '$users/$uid/completions';
}
