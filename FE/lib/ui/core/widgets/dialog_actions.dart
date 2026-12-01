import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'design_reference_page.dart';

class DialogChoice {
  const DialogChoice({
    required this.child,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
    this.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool primary;
  final bool danger;
  final Key? key;
}

class DialogActions extends StatelessWidget {
  const DialogActions(this.choices, {super.key});

  final List<DialogChoice> choices;

  static ButtonStyle _style(DialogChoice c) {
    final background = c.primary
        ? (c.danger ? AppColors.error : AppColors.primary)
        : AppColors.soft;
    final foreground = c.primary ? Colors.white : AppColors.text;
    return TextButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: background.withValues(alpha: .4),
      disabledForegroundColor: foreground.withValues(alpha: .7),
      overlayColor: c.primary ? Colors.white : AppColors.text,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: ReferenceStyle.text(14, 21, weight: FontWeight.w500),
    );
  }

  Widget _button(DialogChoice c) {
    final primary = c.primary || choices.length == 1;
    final style = _style(
      DialogChoice(
        child: c.child,
        onPressed: c.onPressed,
        primary: primary,
        danger: c.danger,
      ),
    );
    final child = DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      child: c.child,
    );
    return primary
        ? FilledButton(key: c.key, style: style, onPressed: c.onPressed, child: child)
        : TextButton(key: c.key, style: style, onPressed: c.onPressed, child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (choices.length <= 2) {
      return Row(
        children: [
          for (var i = 0; i < choices.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: _button(choices[i])),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < choices.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _button(choices[i]),
        ],
      ],
    );
  }
}
