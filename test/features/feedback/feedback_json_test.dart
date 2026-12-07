import 'package:flutter_test/flutter_test.dart';
import 'package:vetora/features/feedback/data/feedback_json.dart';
import 'package:vetora/features/feedback/domain/app_feedback.dart';
import 'package:vetora/features/feedback/domain/feedback_category.dart';
import 'package:vetora/features/feedback/domain/new_app_feedback.dart';

void main() {
  test('remove o prefixo do bucket dos caminhos retornados pelo Storage', () {
    expect(
      FeedbackJson.relativeStoragePath(
        bucketName: 'app-feedback-photos',
        path: 'app-feedback-photos/1796649730790_scaled_launch_icon.png',
      ),
      '1796649730790_scaled_launch_icon.png',
    );
    expect(
      FeedbackJson.relativeStoragePath(
        bucketName: 'app-feedback-photos',
        path: '1796649730790_scaled_launch_icon.png',
      ),
      '1796649730790_scaled_launch_icon.png',
    );
  });

  test('mapeia registro do banco para entidade de domínio', () {
    final feedback = FeedbackJson.fromMap({
      'id': '00000000-0000-0000-0000-000000000001',
      'message': 'Mais exercícios resolvidos, por favor.',
      'category': 'content_issue',
      'would_recommend': false,
      'created_at': '2026-12-07T12:00:00Z',
    }, publicUrlForPhotoPath: (path) => path);

    expect(feedback, isA<AppFeedback>());
    expect(feedback.id, '00000000-0000-0000-0000-000000000001');
    expect(feedback.category, FeedbackCategory.contentIssue);
    expect(feedback.wouldRecommend, isFalse);
    expect(feedback.createdAt, DateTime.utc(2026, 12, 7, 12));
  });

  test('inclui photo_path no payload quando existe foto', () {
    final payload = FeedbackJson.toInsertMap(
      NewAppFeedback(
        message: 'Mais exercícios resolvidos, por favor.',
        category: FeedbackCategory.suggestion,
        wouldRecommend: true,
      ),
      photoPath: '1733572800000_photo.jpg',
    );

    expect(payload, {
      'message': 'Mais exercícios resolvidos, por favor.',
      'category': 'suggestion',
      'would_recommend': true,
      'photo_path': '1733572800000_photo.jpg',
    });
  });

  test('omite photo_path quando o feedback não tem foto', () {
    final payload = FeedbackJson.toInsertMap(
      NewAppFeedback(
        message: 'Mais exercícios resolvidos, por favor.',
        category: FeedbackCategory.suggestion,
        wouldRecommend: true,
      ),
    );

    expect(payload.containsKey('photo_path'), isFalse);
  });

  test('converte caminho da foto em URL pública', () {
    final feedback = FeedbackJson.fromMap({
      'id': '00000000-0000-0000-0000-000000000001',
      'message': 'Mais exercícios resolvidos, por favor.',
      'category': 'suggestion',
      'would_recommend': true,
      'created_at': '2026-12-07T12:00:00Z',
      'photo_path': '1733572800000_photo.jpg',
    }, publicUrlForPhotoPath: (path) => 'https://storage.example/$path');

    expect(
      feedback.photoUrl,
      'https://storage.example/1733572800000_photo.jpg',
    );
  });

  test('rejeita categoria desconhecida recebida do banco', () {
    expect(
      () => FeedbackJson.fromMap({
        'id': '00000000-0000-0000-0000-000000000001',
        'message': 'Mais exercícios resolvidos, por favor.',
        'category': 'unknown',
        'would_recommend': true,
        'created_at': '2026-12-07T12:00:00Z',
      }, publicUrlForPhotoPath: (path) => path),
      throwsFormatException,
    );
  });
}
