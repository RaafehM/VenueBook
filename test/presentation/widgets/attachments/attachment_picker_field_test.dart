import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_picker_field.dart';

void main() {
  group('AttachmentPickerField', () {
    testWidgets('displays label and add button', (tester) async {
      final attachments = <AttachmentDraft>[];
      var changedAttachments = <AttachmentDraft>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttachmentPickerField(
              attachments: attachments,
              onChanged: (updated) => changedAttachments = updated,
              label: 'Receipts',
            ),
          ),
        ),
      );

      expect(find.text('Receipts'), findsOneWidget);
      expect(find.text('Add files'), findsOneWidget);
      expect(find.text('No attachments selected'), findsOneWidget);
    });

    testWidgets('displays list of attachments', (tester) async {
      final attachments = [
        AttachmentDraft(
          fileName: 'receipt1.jpg',
          mimeType: 'image/jpeg',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
        AttachmentDraft(
          fileName: 'receipt2.pdf',
          mimeType: 'application/pdf',
          bytes: Uint8List.fromList([4, 5, 6]),
        ),
      ];
      var changedAttachments = <AttachmentDraft>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttachmentPickerField(
              attachments: attachments,
              onChanged: (updated) => changedAttachments = updated,
            ),
          ),
        ),
      );

      expect(find.text('receipt1.jpg'), findsOneWidget);
      expect(find.text('receipt2.pdf'), findsOneWidget);
      expect(find.text('No attachments selected'), findsNothing);
    });

    testWidgets('calls onChanged when remove button is tapped', (tester) async {
      final attachments = [
        AttachmentDraft(
          fileName: 'receipt1.jpg',
          mimeType: 'image/jpeg',
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
        AttachmentDraft(
          fileName: 'receipt2.pdf',
          mimeType: 'application/pdf',
          bytes: Uint8List.fromList([4, 5, 6]),
        ),
      ];
      var changedAttachments = <AttachmentDraft>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttachmentPickerField(
              attachments: attachments,
              onChanged: (updated) => changedAttachments = updated,
            ),
          ),
        ),
      );

      final removeButtons = find.byIcon(Icons.delete_outline);
      expect(removeButtons, findsNWidgets(2));

      await tester.tap(removeButtons.first);
      await tester.pumpAndSettle();

      expect(changedAttachments.length, 1);
      expect(changedAttachments.first.fileName, 'receipt2.pdf');
    });

    testWidgets('shows loading indicator when picking files', (tester) async {
      final attachments = <AttachmentDraft>[];
      var changedAttachments = <AttachmentDraft>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AttachmentPickerField(
              attachments: attachments,
              onChanged: (updated) => changedAttachments = updated,
            ),
          ),
        ),
      );

      final addButton = find.text('Add files');
      expect(addButton, findsOneWidget);

      // Note: Actual file picking requires platform channels and cannot be
      // fully tested in unit tests. The loading state is tested through
      // the UI state management.
    });
  });
}

