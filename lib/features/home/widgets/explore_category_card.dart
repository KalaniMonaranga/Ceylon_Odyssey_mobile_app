import 'package:material_ui/material_ui.dart';

import '../../destinations/models/destination.dart';

class ExploreCategoryCard extends StatelessWidget {
  const ExploreCategoryCard({
    required this.category,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final DestinationCategory category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 100,
      child: Material(
        color: isSelected ? colors.primary : colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  category.icon,
                  size: 24,
                  color: isSelected ? colors.onPrimary : colors.secondary,
                ),
                const SizedBox(height: 9),
                Text(
                  category.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isSelected ? colors.onPrimary : colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
