import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_file_picker.dart';

class AttachmentManagerSheet extends ConsumerStatefulWidget {
  const AttachmentManagerSheet({
    super.key,
    required this.referenceType,
    required this.referenceId,
    required this.title,
  });

  final AttachmentReferenceType referenceType;
  final String referenceId;
  final String title;

  static Future<void> show(
    BuildContext context, {
    required AttachmentReferenceType referenceType,
    required String referenceId,
    required String title,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.7,
        child: AttachmentManagerSheet(
          referenceType: referenceType,
          referenceId: referenceId,
          title: title,
        ),
      ),
    );
  }

  @override
  ConsumerState<AttachmentManagerSheet> createState() =>
      _AttachmentManagerSheetState();
}

class _AttachmentManagerSheetState
    extends ConsumerState<AttachmentManagerSheet> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final args = AttachmentReferenceArgs(
      type: widget.referenceType,
      referenceId: widget.referenceId,
    );
    final attachmentsAsync = ref.watch(attachmentsForReferenceProvider(args));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton.icon(
                  onPressed: _isProcessing ? null : () => _addAttachments(args),
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: attachmentsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, _) => Center(
                  child: Text('Failed to load attachments: $error'),
                ),
                data: (attachments) {
                  if (attachments.isEmpty) {
                    return const Center(
                      child: Text('No attachments yet.'),
                    );
                  }
                  return ListView.separated(
                    itemCount: attachments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final attachment = attachments[index];
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            attachment.mimeType?.startsWith('image/') ?? false
                                ? Icons.image_outlined
                                : Icons.insert_drive_file_outlined,
                          ),
                          title: Text(attachment.fileName),
                          subtitle: Text(
                            '${AttachmentFilePicker.formatSize(attachment.fileSizeBytes)} · '
                            '${attachment.createdAt.toLocal().toString().split(' ').first}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                tooltip: 'View',
                                icon: const Icon(Icons.visibility_outlined),
                                onPressed: () => _viewAttachment(attachment),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: _isProcessing
                                    ? null
                                    : () => _deleteAttachment(
                                          attachment,
                                          args,
                                        ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addAttachments(AttachmentReferenceArgs args) async {
    final drafts = await AttachmentFilePicker.pickDrafts(context);
    if (drafts.isEmpty) {
      return;
    }
    setState(() => _isProcessing = true);
    final createUseCase = ref.read(createAttachmentUseCaseProvider);
    final messenger = ScaffoldMessenger.of(context);
    for (final draft in drafts) {
      final result = await createUseCase.execute(
        AttachmentFileInput(
          referenceType: widget.referenceType,
          referenceId: widget.referenceId,
          originalFileName: draft.fileName,
          mimeType: draft.mimeType,
          bytes: draft.bytes,
        ),
      );
      if (!result.isSuccess) {
        messenger.showSnackBar(
          SnackBar(content: Text(result.error ?? 'Failed to save attachment.')),
        );
        break;
      }
    }
    await _refresh(args);
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _deleteAttachment(
    Attachment attachment,
    AttachmentReferenceArgs args,
  ) async {
    final deleteUseCase = ref.read(deleteAttachmentUseCaseProvider);
    final result = await deleteUseCase.execute(attachment.id);
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to delete attachment.')),
      );
      return;
    }
    await _refresh(args);
  }

  Future<void> _refresh(AttachmentReferenceArgs args) async {
    ref.invalidate(attachmentsForReferenceProvider(args));
    await ref.read(attachmentsForReferenceProvider(args).future);
  }

  Future<void> _viewAttachment(Attachment attachment) async {
    final storage = ref.read(attachmentStorageProvider);
    final file = await storage.resolve(attachment.filePath);
    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File not found on disk.')),
      );
      return;
    }
    if (attachment.mimeType?.startsWith('image/') ?? false) {
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          content: Image.file(file, fit: BoxFit.contain),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(attachment.fileName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${attachment.mimeType ?? 'Unknown'}'),
            const SizedBox(height: 4),
            Text('Size: ${AttachmentFilePicker.formatSize(attachment.fileSizeBytes)}'),
            const SizedBox(height: 4),
            Text('Path: ${file.path}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

