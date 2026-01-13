part of '../../app.dart';

class QuantitySlider extends StatelessWidget {
  const QuantitySlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
  });

  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(min, max);
    final divisions = ((max - min) / step).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            IconButton(
              onPressed: clamped <= min
                  ? null
                  : () => onChanged((clamped - step).clamp(min, max)),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Expanded(
              child: Slider(
                value: clamped,
                min: min,
                max: max,
                divisions: divisions > 0 ? divisions : null,
                label: clamped.toStringAsFixed(step % 1 == 0 ? 0 : 1),
                onChanged: onChanged,
              ),
            ),
            IconButton(
              onPressed: clamped >= max
                  ? null
                  : () => onChanged((clamped + step).clamp(min, max)),
              icon: const Icon(Icons.add_circle_outline),
            ),
            const SizedBox(width: 8),
            Text(
              clamped.toStringAsFixed(step % 1 == 0 ? 0 : 1),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ],
    );
  }
}
