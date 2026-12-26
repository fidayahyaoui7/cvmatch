import 'package:flutter/material.dart';

class NoticeBanner extends StatelessWidget {
  final String text;
  final bool isError;
  final VoidCallback? onClose;
  const NoticeBanner(
      {super.key, required this.text, this.isError = false, this.onClose});

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFD1495B) : const Color(0xFFF28F3B);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFCEBEE) : const Color(0xFFFFF3E5),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(isError ? Icons.error_outline : Icons.info_outline, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
        if (onClose != null)
          IconButton(icon: const Icon(Icons.close), onPressed: onClose),
      ]),
    );
  }
}
