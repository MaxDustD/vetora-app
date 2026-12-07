import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/status_views.dart';
import '../../domain/app_feedback.dart';
import '../../domain/feedback_category.dart';
import '../../domain/feedback_repository.dart';
import '../widgets/feedback_form_sheet.dart';

class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key, required this.repository});

  final FeedbackRepository repository;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  late Future<List<AppFeedback>> _feedbackFuture;

  @override
  void initState() {
    super.initState();
    _feedbackFuture = widget.repository.fetchRecent();
  }

  void _reload() {
    setState(() {
      _feedbackFuture = widget.repository.fetchRecent();
    });
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await _feedbackFuture;
    } catch (_) {
      // O erro fica visível no FutureBuilder; o gesto só encerra o indicador.
    }
  }

  Future<void> _openForm() async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.superficie,
      builder: (_) => FeedbackFormSheet(repository: widget.repository),
    );

    if (!mounted || submitted != true) return;
    _reload();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Obrigado por compartilhar seu feedback!'),
          backgroundColor: AppColors.verdeConfirmacao,
        ),
      );
  }

  String _categoryLabel(FeedbackCategory category) => switch (category) {
    FeedbackCategory.suggestion => 'Sugestão',
    FeedbackCategory.contentIssue => 'Problema no conteúdo',
    FeedbackCategory.bug => 'Erro no aplicativo',
    FeedbackCategory.other => 'Outro',
  };

  String _formatDate(DateTime dateTime) {
    final date = dateTime.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year} '
        '${twoDigits(date.hour)}:${twoDigits(date.minute)}';
  }

  Widget _feedbackCard(AppFeedback feedback) {
    final photoUrl = feedback.photoUrl;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _categoryLabel(feedback.category).toUpperCase(),
                    style: AppTextStyles.rotulo,
                  ),
                ),
                Text(
                  _formatDate(feedback.createdAt),
                  style: AppTextStyles.apoio,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(feedback.message, style: AppTextStyles.corpo),
            if (photoUrl != null && photoUrl.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              _feedbackPhoto(photoUrl),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  feedback.wouldRecommend
                      ? Icons.thumb_up_alt_outlined
                      : Icons.thumb_down_alt_outlined,
                  size: 18,
                  color: AppColors.ciano,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  feedback.wouldRecommend
                      ? 'Recomendaria o Vetora'
                      : 'Não recomendaria o Vetora',
                  style: AppTextStyles.apoio,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedbackPhoto(String photoUrl) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: Image.network(
      photoUrl,
      width: double.infinity,
      height: 190,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final expectedBytes = progress.expectedTotalBytes;
        return SizedBox(
          height: 190,
          child: Center(
            child: CircularProgressIndicator(
              value: expectedBytes == null
                  ? null
                  : progress.cumulativeBytesLoaded / expectedBytes,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => const SizedBox(
        height: 190,
        child: Center(child: Icon(Icons.broken_image_outlined, size: 36)),
      ),
    ),
  );

  Widget _feedbackList(List<AppFeedback> feedbacks) {
    final horizontalPadding = AppLayout.horizontalPadding(
      MediaQuery.sizeOf(context).width,
    );
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSpacing.md,
          horizontalPadding,
          AppSpacing.xl,
        ),
        children: [
          const Text(
            'Os feedbacks enviados ficam visíveis nesta lista pública. '
            'Não compartilhe dados pessoais.',
            style: AppTextStyles.apoio,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (feedbacks.isEmpty)
            StatusMessage(
              icon: Icons.forum_outlined,
              message:
                  'Ainda não há feedbacks. Seja a primeira pessoa a enviar um.',
              actionLabel: 'Enviar feedback',
              onAction: _openForm,
            )
          else ...[
            for (var index = 0; index < feedbacks.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.md),
              _feedbackCard(feedbacks[index]),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('open-feedback-form'),
        onPressed: _openForm,
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('Enviar feedback'),
      ),
      body: FutureBuilder<List<AppFeedback>>(
        future: _feedbackFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: StatusMessage(
                  icon: Icons.cloud_off_outlined,
                  message: 'Não foi possível carregar os feedbacks.',
                  actionLabel: 'Tentar novamente',
                  onAction: _reload,
                ),
              ),
            );
          }
          return _feedbackList(snapshot.data ?? const []);
        },
      ),
    );
  }
}
