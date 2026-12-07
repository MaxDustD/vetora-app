import 'package:flutter_test/flutter_test.dart';
import 'package:vetora/features/feedback/data/fake_feedback_repository.dart';
import 'package:vetora/features/feedback/domain/feedback_category.dart';
import 'package:vetora/features/feedback/domain/new_app_feedback.dart';

void main() {
  test(
    'insere em memória e retorna os feedbacks mais recentes primeiro',
    () async {
      final repository = FakeFeedbackRepository(delay: Duration.zero);
      final created = await repository.insert(
        NewAppFeedback(
          message: 'Mais exemplos resolvidos, por favor.',
          category: FeedbackCategory.suggestion,
          wouldRecommend: true,
        ),
      );

      final recent = await repository.fetchRecent();

      expect(recent, [created]);
      expect(created.id, startsWith('fake-feedback-'));
      expect(created.createdAt.isUtc, isTrue);
    },
  );

  test('aplica o limite de resultados permitido', () async {
    final repository = FakeFeedbackRepository(delay: Duration.zero);

    await expectLater(repository.fetchRecent(limit: 0), throwsArgumentError);
  });
}
