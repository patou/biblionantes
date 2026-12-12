import 'package:material_ui/material_ui.dart';

/// Leaves room for the list and identifies failed cards by their local names.
class CardLoadWarning extends StatelessWidget {
  const CardLoadWarning({
    super.key,
    required this.cardNames,
    required this.onRetry,
    required this.child,
  });

  final List<String> cardNames;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (cardNames.isEmpty) return child;

    final label = cardNames.length == 1
        ? 'Impossible de charger la carte : ${cardNames.single}'
        : 'Impossible de charger ${cardNames.length} cartes : '
              '${cardNames.join(', ')}';
    return Column(
      children: [
        ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Réessayer',
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
