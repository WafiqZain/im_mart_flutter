import 'package:flutter/material.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isSaved,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isSaved;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.92),
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: isLoading ? null : onPressed,
        tooltip: isSaved ? 'Remove from saved items' : 'Save listing',
        icon: isLoading
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                isSaved ? Icons.favorite : Icons.favorite_border,
                color: isSaved ? Colors.red : Colors.grey.shade700,
              ),
      ),
    );
  }
}
