import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'design_reference_page.dart';

enum CompactButtonKind { filled, outline, soft }

class CompactButton extends StatelessWidget {
  const CompactButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = CompactButtonKind.filled,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final CompactButtonKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final filled = kind == CompactButtonKind.filled;
    final background = switch (kind) {
      CompactButtonKind.filled => AppColors.primary,
      CompactButtonKind.outline => AppColors.surface,
      CompactButtonKind.soft => AppColors.soft,
    };
    final foreground = filled ? Colors.white : AppColors.text;
    final style = TextButton.styleFrom(
      minimumSize: const Size(44, 40),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      tapTargetSize: MaterialTapTargetSize.padded,
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: filled ? AppColors.border : background,
      disabledForegroundColor: AppColors.muted,
      side: kind == CompactButtonKind.outline ? const BorderSide(color: AppColors.border) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: ReferenceStyle.text(14, 21, weight: FontWeight.w500),
    );
    final child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [Icon(icon, size: 18), const SizedBox(width: 6), Flexible(child: Text(label))],
          );
    return filled
        ? FilledButton(style: style, onPressed: onPressed, child: child)
        : OutlinedButton(style: style, onPressed: onPressed, child: child);
  }
}
