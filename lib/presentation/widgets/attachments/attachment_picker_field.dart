import 'package:flutter/material.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_file_picker.dart';

class AttachmentPickerField extends StatefulWidget {
  const AttachmentPickerField({
    super.key,
    required this.attachments,
    required this.onChanged,
    this.label = 'Attachments',
  });

  final List<AttachmentDraft> attachments;
  final ValueChanged<List<AttachmentDraft>> onChanged;
  final String label;

  @override
  State<AttachmentPickerField> createState() => _AttachmentPickerFieldState();
}

class _AttachmentPickerFieldState extends State<AttachmentPickerField> {
  bool _isPicking = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            TextButton.icon(
              onPressed: _isPicking ? null : _pickFiles,
              icon: _isPicking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.attach_file),
              label: const Text('Add files'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (widget.attachments.isEmpty)
          const Text(
            'No attachments selected',
            style: TextStyle(color: Colors.grey),
          )
        else
          Column(
            children: widget.attachments
                .asMap()
                .entries
                .map(
                  (entry) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.insert_drive_file_outlined),
                      title: Text(entry.value.fileName),
                      subtitle: Text(
                        AttachmentFilePicker.formatSize(entry.value.sizeBytes),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remove attachment',
                        onPressed: () => _removeAt(entry.key),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
      ],
    );
  }

  Future<void> _pickFiles() async {
    setState(() => _isPicking = true);
    try {
      final drafts = await AttachmentFilePicker.pickDrafts(context);
      if (drafts.isEmpty) {
        return;
      }
      widget.onChanged([...widget.attachments, ...drafts]);
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  void _removeAt(int index) {
    final next = [...widget.attachments]..removeAt(index);
    widget.onChanged(next);
  }
}

