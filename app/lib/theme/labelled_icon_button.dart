import 'package:material_ui/material_ui.dart';

/// An icon button that always has a spoken label (screen readers) and a hover tooltip.
class LabelledIconButton extends StatelessWidget {
  const LabelledIconButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final Widget icon;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onPressed,
    child: IconButton(
      tooltip: label,
      visualDensity: compact ? VisualDensity.compact : null,
      onPressed: onPressed,
      icon: icon,
    ),
  );
}
