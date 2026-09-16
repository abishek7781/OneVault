import 'package:flutter/material.dart';

import '../../theme/glass_theme.dart';
import 'attachment_preview_screen.dart';

/// One attached file, shown in both the read-only document view and the
/// edit form. Tapping it always opens a preview — with [onRemove] set, it
/// also gets a remove (×) button, for use in the edit form.
class AttachmentRow extends StatelessWidget {
  const AttachmentRow({
    super.key,
    required this.fileName,
    required this.filePath,
    required this.colors,
    this.onRemove,
  });

  final String fileName;
  final String filePath;
  final GlassColors colors;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(Icons.insert_drive_file_outlined, color: colors.text),
      title: Text(
        fileName,
        style: TextStyle(color: colors.text),
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onRemove == null
          ? Icon(Icons.chevron_right, color: colors.textMuted)
          : IconButton(icon: Icon(Icons.close, color: colors.text), onPressed: onRemove),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AttachmentPreviewScreen(filePath: filePath, fileName: fileName),
        ),
      ),
    );
  }
}
