import 'package:flutter/material.dart';

/// Bloque l'ecran pendant un traitement (evite les doubles appuis) et affiche l'etape.
class LoadingOverlay extends StatelessWidget {
  final bool loading;
  final String label;
  final Widget child;
  const LoadingOverlay({
    super.key,
    required this.loading,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      if (loading)
        Positioned.fill(
          child: Container(
            color: const Color(0x88000000),
            alignment: Alignment.center,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(label),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
