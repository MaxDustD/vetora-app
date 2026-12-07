import 'app_feedback.dart';
import 'new_app_feedback.dart';

/// Contrato de leitura e envio de feedbacks.
abstract interface class FeedbackRepository {
  /// Retorna os feedbacks mais recentes. [limit] deve estar entre 1 e 100.
  Future<List<AppFeedback>> fetchRecent({int limit = 50});

  /// Insere um feedback e retorna o registro completo criado pelo banco.
  Future<AppFeedback> insert(NewAppFeedback feedback);
}

/// Falha ao consultar ou enviar feedback, sem expor detalhes do adaptador.
class FeedbackRepositoryException implements Exception {
  const FeedbackRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'FeedbackRepositoryException: $message';
}
