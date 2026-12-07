import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetora/core/theme/app_colors.dart';
import 'package:vetora/core/theme/app_theme.dart';
import 'package:vetora/features/feedback/data/fake_feedback_repository.dart';
import 'package:vetora/features/feedback/domain/app_feedback.dart';
import 'package:vetora/features/feedback/domain/feedback_category.dart';
import 'package:vetora/features/feedback/domain/feedback_repository.dart';
import 'package:vetora/features/feedback/domain/new_app_feedback.dart';
import 'package:vetora/features/feedback/presentation/pages/feedback_page.dart';
import 'package:vetora/features/feedback/presentation/widgets/feedback_form_sheet.dart';

void main() {
  testWidgets('preserva o formulário após erro e atualiza a lista no sucesso', (
    tester,
  ) async {
    final repository = _FailOnceFeedbackRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: FeedbackPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-feedback-form')));
    await tester.pumpAndSettle();

    final message = 'Gostaria de ver mais exemplos resolvidos.';
    final messageField = find.byKey(const ValueKey('feedback-message-field'));
    await tester.tap(find.byKey(const ValueKey('submit-feedback')));
    await tester.pumpAndSettle();
    expect(find.text('Escreva pelo menos 10 caracteres.'), findsOneWidget);

    await tester.enterText(messageField, message);
    await tester.tap(find.byKey(const ValueKey('submit-feedback')));
    await tester.pump();

    final submitButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('submit-feedback')),
    );
    expect(submitButton.onPressed, isNull);
    expect(
      tester
          .widget<OutlinedButton>(
            find.byKey(const ValueKey('feedback-add-photo')),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('Enviando...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.byType(FeedbackFormSheet), findsOneWidget);
    expect(
      tester.widget<TextFormField>(messageField).controller!.text,
      message,
    );
    expect(
      find.text('Envio recusado. Seus dados continuam no formulário.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('submit-feedback')));
    await tester.pumpAndSettle();

    expect(find.byType(FeedbackFormSheet), findsNothing);
    expect(find.text(message), findsOneWidget);
    expect(
      find.text('Obrigado por compartilhar seu feedback!'),
      findsOneWidget,
    );
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar).last).backgroundColor,
      AppColors.verdeConfirmacao,
    );
  });

  testWidgets('exibe a miniatura com fallback quando a URL falha', (
    tester,
  ) async {
    final repository = FakeFeedbackRepository(
      delay: Duration.zero,
      initialFeedback: [
        AppFeedback(
          id: 'feedback-with-photo',
          message: 'A imagem ajuda a explicar o problema.',
          category: FeedbackCategory.contentIssue,
          wouldRecommend: true,
          createdAt: DateTime.utc(2026, 12, 7),
          photoUrl: 'https://example.invalid/photo.jpg',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: FeedbackPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ClipRRect), findsOneWidget);
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });
}

class _FailOnceFeedbackRepository extends FakeFeedbackRepository {
  _FailOnceFeedbackRepository() : super(delay: Duration.zero);

  bool _hasFailed = false;

  @override
  Future<AppFeedback> insert(NewAppFeedback feedback) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!_hasFailed) {
      _hasFailed = true;
      throw const FeedbackRepositoryException('Envio recusado.');
    }
    return super.insert(feedback);
  }
}
