import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/app_feedback.dart';
import '../domain/feedback_repository.dart';
import '../domain/new_app_feedback.dart';
import 'feedback_json.dart';

/// Implementação Supabase do contrato de feedback.
class SupabaseFeedbackRepository implements FeedbackRepository {
  const SupabaseFeedbackRepository(
    this._client, {
    this.requestTimeout = const Duration(seconds: 10),
    this.retryCount = 2,
    this.insertRetryCount = 0,
  });

  static const imagesBucket = 'app-feedback-photos';
  static const _columns =
      'id, message, category, would_recommend, created_at, photo_path';

  final SupabaseClient _client;
  final Duration requestTimeout;
  final int retryCount;

  /// POSTs are not idempotentes: um timeout pode ocorrer depois de o banco
  /// gravar, por isso novas tentativas de inserção são opt-in.
  final int insertRetryCount;

  @override
  Future<List<AppFeedback>> fetchRecent({int limit = 50}) {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'Use um valor entre 1 e 100.');
    }

    return _guard('carregar os feedbacks', () async {
      final response = await _client
          .from('app_feedback')
          .select(_columns)
          .order('created_at', ascending: false)
          .limit(limit)
          .retry(count: retryCount, requestTimeout: requestTimeout);
      return [
        for (final row in response.cast<Map<String, dynamic>>())
          FeedbackJson.fromMap(
            row,
            publicUrlForPhotoPath: _publicUrlForPhotoPath,
          ),
      ];
    });
  }

  @override
  Future<AppFeedback> insert(NewAppFeedback feedback) =>
      _guard('enviar o feedback', () async {
        final photoPath = await _uploadPhoto(feedback);
        final response = await _client
            .from('app_feedback')
            .insert(FeedbackJson.toInsertMap(feedback, photoPath: photoPath))
            .select(_columns)
            .single()
            .retry(count: insertRetryCount, requestTimeout: requestTimeout);
        return FeedbackJson.fromMap(
          response,
          publicUrlForPhotoPath: _publicUrlForPhotoPath,
        );
      });

  Future<String?> _uploadPhoto(NewAppFeedback feedback) async {
    final photoBytes = feedback.photoBytes;
    if (photoBytes == null) return null;

    final fileName = feedback.photoFileName;
    if (fileName == null) {
      throw StateError('O nome do arquivo da foto não foi informado.');
    }

    final path = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final uploadedPath = await _client.storage
        .from(imagesBucket)
        .uploadBinary(
          path,
          photoBytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    return FeedbackJson.relativeStoragePath(
      bucketName: imagesBucket,
      path: uploadedPath,
    );
  }

  String _publicUrlForPhotoPath(String path) {
    final relativePath = FeedbackJson.relativeStoragePath(
      bucketName: imagesBucket,
      path: path,
    );
    return _client.storage.from(imagesBucket).getPublicUrl(relativePath);
  }

  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    try {
      return await run();
    } on FeedbackRepositoryException {
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Não foi possível $action: $error');
      Error.throwWithStackTrace(
        FeedbackRepositoryException('Não foi possível $action.', cause: error),
        stackTrace,
      );
    }
  }
}
