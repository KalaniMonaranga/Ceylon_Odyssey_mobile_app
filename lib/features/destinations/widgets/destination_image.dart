import 'package:material_ui/material_ui.dart';

class DestinationImage extends StatelessWidget {
  const DestinationImage({
    required this.assetPath,
    required this.label,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    super.key,
  });

  final String assetPath;
  final String label;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Image.asset(
    assetPath,
    fit: fit,
    alignment: alignment,
    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
      if (wasSynchronouslyLoaded || frame != null) return child;
      return const _ImagePlaceholder();
    },
    errorBuilder: (context, error, stackTrace) =>
        _ImagePlaceholder(label: label),
  );
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.secondaryContainer,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.landscape_outlined, size: 36, color: colors.secondary),
            if (label != null) ...[
              const SizedBox(height: 6),
              Text(label!, style: Theme.of(context).textTheme.labelMedium),
            ],
          ],
        ),
      ),
    );
  }
}
