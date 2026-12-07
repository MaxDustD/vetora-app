import 'dart:typed_data';

import 'feedback_category.dart';

/// Dados informados pelo usuário antes de persistir um feedback.
class NewAppFeedback {
  NewAppFeedback({
    required String message,
    required this.category,
    required this.wouldRecommend,
    this.photoBytes,
    String? photoFileName,
  }) : message = message.trim() {
    final length = this.message.runes.length;
    if (length < minMessageLength || length > maxMessageLength) {
      throw ArgumentError.value(
        message,
        'message',
        'A mensagem deve ter entre $minMessageLength e $maxMessageLength '
            'caracteres.',
      );
    }

    this.photoFileName = photoFileName?.trim();
    if ((photoBytes == null) != (this.photoFileName == null) ||
        this.photoFileName?.isEmpty == true) {
      throw ArgumentError(
        'O conteúdo e o nome do arquivo da foto devem ser informados juntos.',
      );
    }
  }

  static const minMessageLength = 10;
  static const maxMessageLength = 2000;

  final String message;
  final FeedbackCategory category;
  final bool wouldRecommend;
  final Uint8List? photoBytes;
  late final String? photoFileName;
}
