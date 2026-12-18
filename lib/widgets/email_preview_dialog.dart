import 'package:flutter/material.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/status_badge.dart';

/// Shows the confirmation e-mail exactly as the guest would get it.
/// In test mode it also says plainly that nothing was sent.
Future<void> showEmailPreviewDialog(
  BuildContext context, {
  required EmailMessage message,
  required bool preview,
  String? savedPath,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final textTheme = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: const Text('Podgląd e-maila do gościa'),
        content: SizedBox(
          width: 640,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (preview) ...[
                  const StatusBadge(
                    label: 'Tryb testowy – e-mail nie został wysłany',
                    colors: AppPastels.peach,
                    icon: Icons.science_outlined,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                _HeaderLine(
                  label: 'Od',
                  value: '${message.fromName} <${message.fromAddress}>',
                ),
                _HeaderLine(label: 'Do', value: message.to),
                _HeaderLine(label: 'Temat', value: message.subject),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: SelectableText(
                    message.body,
                    style: textTheme.bodyLarge,
                  ),
                ),
                if (savedPath != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Kopię zapisano w pliku:', style: textTheme.bodyMedium),
                  SelectableText(
                    savedPath,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Zamknij'),
          ),
        ],
      );
    },
  );
}

class _HeaderLine extends StatelessWidget {
  const _HeaderLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value, style: textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
