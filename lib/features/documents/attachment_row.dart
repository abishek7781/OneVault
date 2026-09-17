import 'package:flutter/material.dart';

import 'attachment_preview_screen.dart';

/// One attached file, shown in both the read-only document view and the
/// edit form. Tapping it always opens a preview — with [onRemove] set, it
/// also gets a remove (×) button, for use in the edit form.
///
/// Takes plain colors (not a screen-specific color set) so it can be
/// reused by screens on different design systems while they're migrated
/// off glassmorphism one at a time — see DECISIONS.md.
class AttachmentRow extends StatelessWidget {
  const AttachmentRow({
    super.key,
    required this.fileName,
    required this.filePath,
    required this.textColor,
    required this.mutedColor,
    this.onRemove,
  });

  final String fileName;
  final String filePath;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(Icons.insert_drive_file_outlined, color: textColor),
      title: Text(
        fileName,
        style: TextStyle(color: textColor),
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onRemove == null
          ? Icon(Icons.chevron_right, color: mutedColor)
          : IconButton(
              icon: Icon(Icons.close, color: textColor),
              onPressed: onRemove,
            ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              AttachmentPreviewScreen(filePath: filePath, fileName: fileName),
        ),
      ),
    );
  }
}
