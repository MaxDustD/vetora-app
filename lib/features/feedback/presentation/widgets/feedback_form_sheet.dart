import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/feedback_category.dart';
import '../../domain/feedback_repository.dart';
import '../../domain/new_app_feedback.dart';

class FeedbackFormSheet extends StatefulWidget {
  const FeedbackFormSheet({super.key, required this.repository});

  final FeedbackRepository repository;

  @override
  State<FeedbackFormSheet> createState() => _FeedbackFormSheetState();
}

class _FeedbackFormSheetState extends State<FeedbackFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();

  FeedbackCategory _category = FeedbackCategory.suggestion;
  bool _wouldRecommend = true;
  bool _isSubmitting = false;
  bool _isPickingPhoto = false;
  Uint8List? _photoBytes;
  String? _photoFileName;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String? _validateMessage(String? value) {
    final length = (value ?? '').trim().runes.length;
    if (length < NewAppFeedback.minMessageLength) {
      return 'Escreva pelo menos ${NewAppFeedback.minMessageLength} caracteres.';
    }
    if (length > NewAppFeedback.maxMessageLength) {
      return 'Use no máximo ${NewAppFeedback.maxMessageLength} caracteres.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting ||
        _isPickingPhoto ||
        !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      await widget.repository.insert(
        NewAppFeedback(
          message: _messageController.text,
          category: _category,
          wouldRecommend: _wouldRecommend,
          photoBytes: _photoBytes,
          photoFileName: _photoFileName,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on FeedbackRepositoryException catch (error) {
      if (!mounted) return;
      _showError(error.message);
    } catch (error, stackTrace) {
      debugPrint('Falha inesperada ao enviar feedback: $error\n$stackTrace');
      if (!mounted) return;
      _showError('Não foi possível enviar o feedback. Tente novamente.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_isSubmitting || _isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);

    try {
      final pickedPhoto = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (pickedPhoto == null) return;

      final bytes = await pickedPhoto.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoFileName = pickedPhoto.name;
      });
    } catch (error, stackTrace) {
      debugPrint('Falha ao carregar foto da galeria: $error\n$stackTrace');
      if (!mounted) return;
      _showError('Não foi possível carregar a foto.');
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  void _removePhoto() {
    if (_isSubmitting) return;
    setState(() {
      _photoBytes = null;
      _photoFileName = null;
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$message Seus dados continuam no formulário.'),
          backgroundColor: Colors.red.shade900,
        ),
      );
  }

  String _categoryLabel(FeedbackCategory category) => switch (category) {
    FeedbackCategory.suggestion => 'Sugestão',
    FeedbackCategory.contentIssue => 'Problema no conteúdo',
    FeedbackCategory.bug => 'Erro no aplicativo',
    FeedbackCategory.other => 'Outro',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        top: AppSpacing.lg,
        right: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Enviar feedback', style: AppTextStyles.secao),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Conte como podemos melhorar o Vetora. As mensagens '
                    'ficam visíveis nesta lista pública; não inclua dados '
                    'pessoais.',
                    style: AppTextStyles.apoio,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    key: const ValueKey('feedback-message-field'),
                    controller: _messageController,
                    enabled: !_isSubmitting,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: NewAppFeedback.maxMessageLength,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      labelText: 'Sua mensagem',
                      hintText: 'Escreva sua sugestão ou relate um problema',
                      alignLabelWithHint: true,
                    ),
                    validator: _validateMessage,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<FeedbackCategory>(
                    initialValue: _category,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: [
                      for (final category in FeedbackCategory.values)
                        DropdownMenuItem(
                          value: category,
                          child: Text(_categoryLabel(category)),
                        ),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (category) {
                            if (category != null) {
                              setState(() => _category = category);
                            }
                          },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Você recomendaria o Vetora?'),
                    subtitle: Text(_wouldRecommend ? 'Sim' : 'Não'),
                    value: _wouldRecommend,
                    onChanged: _isSubmitting
                        ? null
                        : (value) => setState(() => _wouldRecommend = value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    key: const ValueKey('feedback-add-photo'),
                    onPressed: _isSubmitting || _isPickingPhoto
                        ? null
                        : _pickPhoto,
                    icon: _isPickingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Adicionar Foto (opcional)'),
                  ),
                  if (_photoBytes case final photoBytes?) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox(
                        height: 190,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              photoBytes,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const ColoredBox(
                                    color: AppColors.superficie,
                                    child: Center(
                                      child: Text(
                                        'Não foi possível exibir a foto.',
                                      ),
                                    ),
                                  ),
                            ),
                            Positioned(
                              top: AppSpacing.sm,
                              right: AppSpacing.sm,
                              child: FloatingActionButton.small(
                                heroTag: 'remove-feedback-photo',
                                tooltip: 'Remover foto',
                                onPressed: _isSubmitting ? null : _removePhoto,
                                child: const Icon(Icons.delete_outline),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    key: const ValueKey('submit-feedback'),
                    onPressed: _isSubmitting || _isPickingPhoto
                        ? null
                        : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _isSubmitting ? 'Enviando...' : 'Enviar feedback',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Divider(color: AppColors.borda),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
