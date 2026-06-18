part of '../../app.dart';

enum _ExportAction { copy, share, print, email }

Future<void> _openExportActions(
  BuildContext context, {
  required String title,
  required String text,
}) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nothing to export.')),
    );
    return;
  }

  final action = await showModalBottomSheet<_ExportAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Copy'),
              subtitle: const Text('Copy snapshot text'),
              onTap: () => Navigator.pop(sheetContext, _ExportAction.copy),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Export / Share'),
              subtitle: const Text('Share snapshot with system apps'),
              onTap: () => Navigator.pop(sheetContext, _ExportAction.share),
            ),
            ListTile(
              leading: const Icon(Icons.print_outlined),
              title: const Text('Print'),
              subtitle: const Text('Open share sheet and choose Print'),
              onTap: () => Navigator.pop(sheetContext, _ExportAction.print),
            ),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email'),
              subtitle: const Text('Draft an email with this snapshot'),
              onTap: () => Navigator.pop(sheetContext, _ExportAction.email),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
  if (!context.mounted || action == null) return;

  switch (action) {
    case _ExportAction.copy:
      await Clipboard.setData(ClipboardData(text: trimmed));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Snapshot copied')),
      );
      return;
    case _ExportAction.share:
      await Share.share(trimmed, subject: title);
      return;
    case _ExportAction.print:
      await Share.share(trimmed, subject: 'Print: $title');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose Print in the share sheet')),
      );
      return;
    case _ExportAction.email:
      await _composeExportEmail(context, title: title, text: trimmed);
      return;
  }
}

Future<void> _composeExportEmail(
  BuildContext context, {
  required String title,
  required String text,
}) async {
  final body = text.length > 8000
      ? '${text.substring(0, 8000)}\n\n[Snapshot truncated for email draft]'
      : text;
  final uri = Uri(
    scheme: 'mailto',
    queryParameters: {'subject': title, 'body': body},
  );
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (launched || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('No email app available on this device.')),
  );
}

String _buildExportHeader({
  required String title,
  required String companyId,
  String? details,
}) {
  final buffer = StringBuffer()
    ..writeln('SMART BAR ALPHA :: $title')
    ..writeln('Company: $companyId')
    ..writeln('Generated: ${_formatDate(DateTime.now())}');
  final extra = details?.trim();
  if (extra != null && extra.isNotEmpty) {
    buffer.writeln(extra);
  }
  buffer.writeln('----------------------------------------');
  return buffer.toString();
}
