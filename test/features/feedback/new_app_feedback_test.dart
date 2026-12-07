import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vetora/features/feedback/domain/feedback_category.dart';
import 'package:vetora/features/feedback/domain/new_app_feedback.dart';

void main() {
  test('trim da mensagem e preserva os campos enviados', () {
    final feedback = NewAppFeedback(
      message: '  Conteúdo claro para estudar.  ',
      category: FeedbackCategory.suggestion,
      wouldRecommend: true,
    );

    expect(feedback.message, 'Conteúdo claro para estudar.');
    expect(feedback.category, FeedbackCategory.suggestion);
    expect(feedback.wouldRecommend, isTrue);
  });

  test('preserva os bytes e normaliza o nome opcional da foto', () {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final feedback = NewAppFeedback(
      message: 'Conteúdo claro para estudar.',
      category: FeedbackCategory.suggestion,
      wouldRecommend: true,
      photoBytes: bytes,
      photoFileName: '  estudo.jpg  ',
    );

    expect(feedback.photoBytes, same(bytes));
    expect(feedback.photoFileName, 'estudo.jpg');
  });

  test('exige bytes e nome de arquivo juntos', () {
    expect(
      () => NewAppFeedback(
        message: 'Conteúdo claro para estudar.',
        category: FeedbackCategory.suggestion,
        wouldRecommend: true,
        photoBytes: Uint8List.fromList([1]),
      ),
      throwsArgumentError,
    );
    expect(
      () => NewAppFeedback(
        message: 'Conteúdo claro para estudar.',
        category: FeedbackCategory.suggestion,
        wouldRecommend: true,
        photoFileName: 'estudo.jpg',
      ),
      throwsArgumentError,
    );
  });

  test('rejeita mensagens fora do limite permitido pelo SQL', () {
    NewAppFeedback create(String message) => NewAppFeedback(
      message: message,
      category: FeedbackCategory.other,
      wouldRecommend: false,
    );

    expect(() => create('curto'), throwsArgumentError);
    expect(
      () => create('x' * (NewAppFeedback.maxMessageLength + 1)),
      throwsArgumentError,
    );
  });
}
