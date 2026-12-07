import '../domain/app_feedback.dart';
import '../domain/feedback_repository.dart';
import '../domain/new_app_feedback.dart';

/// Repositório em memória para desenvolvimento e testes sem Supabase.
class FakeFeedbackRepository implements FeedbackRepository {
  FakeFeedbackRepository({
    this.delay = const Duration(milliseconds: 800),
    List<AppFeedback> initialFeedback = const [],
  }) : _feedback = [...initialFeedback];

  final Duration delay;
  final List<AppFeedback> _feedback;
  int _nextId = 1;

  @override
  Future<List<AppFeedback>> fetchRecent({int limit = 50}) async {
    _validateLimit(limit);
    await Future<void>.delayed(delay);

    final recent = [..._feedback]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(recent.take(limit));
  }

  @override
  Future<AppFeedback> insert(NewAppFeedback feedback) async {
    await Future<void>.delayed(delay);
    final saved = AppFeedback(
      id: 'fake-feedback-${_nextId++}',
      message: feedback.message,
      category: feedback.category,
      wouldRecommend: feedback.wouldRecommend,
      createdAt: DateTime.now().toUtc(),
    );
    _feedback.add(saved);
    return saved;
  }

  void _validateLimit(int limit) {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'Use um valor entre 1 e 100.');
    }
  }
}
