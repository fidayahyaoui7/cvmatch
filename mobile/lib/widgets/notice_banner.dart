import 'package:flutter/material.dart';

import '../theme.dart';

class NoticeBanner extends StatelessWidget {
  final String text;
  final bool isError;
  final VoidCallback? onClose;
  const NoticeBanner({
    super.key,
    required this.text,
    this.isError = false,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? badColor(context) : warnColor(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
          if (onClose != null)
            IconButton(
              tooltip: 'Fermer',
              icon: const Icon(Icons.close),
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}
