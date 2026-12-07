import '../domain/app_feedback.dart';
import '../domain/feedback_category.dart';
import '../domain/new_app_feedback.dart';

/// Conversão entre os modelos de feedback e as colunas da tabela
/// `app_feedback`.
abstract final class FeedbackJson {
  /// Converte chaves retornadas pelo Storage em caminhos relativos ao bucket.
  static String relativeStoragePath({
    required String bucketName,
    required String path,
  }) {
    final bucketPrefix = '$bucketName/';
    return path.startsWith(bucketPrefix)
        ? path.substring(bucketPrefix.length)
        : path;
  }

  static AppFeedback fromMap(
    Map<String, dynamic> json, {
    required String Function(String path) publicUrlForPhotoPath,
  }) {
    final photoPath = json['photo_path'] as String?;
    return AppFeedback(
      id: json['id'] as String,
      message: json['message'] as String,
      category: _categoryFrom(json['category'] as String),
      wouldRecommend: json['would_recommend'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      photoUrl: photoPath == null ? null : publicUrlForPhotoPath(photoPath),
    );
  }

  /// Não envia `id` nem `created_at`; ambos são definidos pelo banco.
  static Map<String, dynamic> toInsertMap(
    NewAppFeedback feedback, {
    String? photoPath,
  }) => {
    'message': feedback.message,
    'category': _categoryKey(feedback.category),
    'would_recommend': feedback.wouldRecommend,
    'photo_path': ?photoPath,
  };

  static FeedbackCategory _categoryFrom(String key) => switch (key) {
    'suggestion' => FeedbackCategory.suggestion,
    'content_issue' => FeedbackCategory.contentIssue,
    'bug' => FeedbackCategory.bug,
    'other' => FeedbackCategory.other,
    _ => throw FormatException('Categoria de feedback desconhecida: $key'),
  };

  static String _categoryKey(FeedbackCategory category) => switch (category) {
    FeedbackCategory.suggestion => 'suggestion',
    FeedbackCategory.contentIssue => 'content_issue',
    FeedbackCategory.bug => 'bug',
    FeedbackCategory.other => 'other',
  };
}
