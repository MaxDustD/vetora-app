import 'feedback_category.dart';

/// Feedback persistido, incluindo os campos gerados pelo banco.
class AppFeedback {
  const AppFeedback({
    required this.id,
    required this.message,
    required this.category,
    required this.wouldRecommend,
    required this.createdAt,
    this.photoUrl,
  });

  final String id;
  final String message;
  final FeedbackCategory category;
  final bool wouldRecommend;
  final DateTime createdAt;
  final String? photoUrl;
}
