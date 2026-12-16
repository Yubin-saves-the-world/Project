import 'package:flutter/material.dart';
import '../../../../ui/core/theme/app_colors.dart';

import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../../ui/core/widgets/mascot.dart';

const homeBand = Color(0xFFF5F6FA);
const homeTint = Color(0xFFEEF1FD);

class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.children, this.band = true});
  final List<Widget> children;
  final bool band;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
    decoration: BoxDecoration(
      color: band ? Colors.white : null,
      border: band
          ? const Border(top: BorderSide(color: homeBand, width: 8))
          : null,
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

class HomeStatBar extends StatelessWidget {
  const HomeStatBar({
    super.key,
    required this.streak,
    required this.onStreak,
    this.gems,
    this.onShop,
  });
  final String streak;
  final VoidCallback onStreak;
  final int? gems;
  final VoidCallback? onShop;

  Widget _cell({
    required ItemIcon icon,
    required String value,
    required String label,
    required VoidCallback onTap,
    bool arrow = false,
    String? tooltip,
  }) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: _hint(
        tooltip,
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  ItemImage(icon, size: 24),
                  const SizedBox(width: 6),
                  if (value.isNotEmpty) ...[
                    Text(
                      value,
                      style: ReferenceStyle.text(
                        17,
                        24,
                        weight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: ReferenceStyle.text(
                      13,
                      20,
                      color: ReferenceStyle.muted,
                    ),
                  ),
                  if (arrow)
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ReferenceStyle.muted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _hint(String? message, Widget child) =>
      message == null ? child : Tooltip(message: message, child: child);

  @override
  Widget build(BuildContext context) => Material(
    color: homeBand,
    borderRadius: BorderRadius.circular(14),
    child: Row(
      children: [
        _cell(
          icon: ItemIcon.flame,
          value: streak,
          label: '연속 운동',
          onTap: onStreak,
        ),
        if (onShop != null) ...[
          Container(width: 1, height: 22, color: ReferenceStyle.border),
          _cell(
            tooltip: '상점',
            icon: ItemIcon.coin,
            value: gems == null ? '' : '$gems',
            label: gems == null ? '상점' : '무빗 · 상점',
            onTap: onShop!,
            arrow: true,
          ),
        ],
      ],
    ),
  );
}

class HomeExerciseRow extends StatelessWidget {
  const HomeExerciseRow({
    super.key,
    required this.number,
    required this.name,
    required this.detail,
    this.done = false,
    this.next = false,
    this.showNextBadge = false,
    this.onTap,
  });
  final int number;
  final String name, detail;
  final bool done, next, showNextBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Material(
      color: next ? homeTint : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: next ? ReferenceStyle.blue : homeBand,
                ),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: ReferenceStyle.blue,
                        semanticLabel: '완료',
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$number',
                          style: ReferenceStyle.text(
                            13,
                            18,
                            weight: FontWeight.w500,
                            color: next ? Colors.white : ReferenceStyle.muted,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: ReferenceStyle.text(
                        16,
                        23,
                        weight: FontWeight.w500,
                        color: done ? ReferenceStyle.muted : ReferenceStyle.ink,
                      ),
                    ),
                    Text(
                      detail,
                      style: ReferenceStyle.text(
                        13,
                        19,
                        color: ReferenceStyle.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (showNextBadge)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReferenceStyle.blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '다음',
                    style: ReferenceStyle.text(
                      12,
                      17,
                      weight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                )
              else if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: ReferenceStyle.muted,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class HomeProgressBar extends StatelessWidget {
  const HomeProgressBar(this.value, {super.key});
  final double? value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 6,
      color: ReferenceStyle.blue,
      backgroundColor: homeTint,
    ),
  );
}

class HomeInfoTile extends StatelessWidget {
  const HomeInfoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    this.warning = false,
  });
  final IconData icon;
  final String title, value;
  final VoidCallback onTap;
  final bool warning;

  @override
  Widget build(BuildContext context) => Material(
    color: homeBand,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: ReferenceStyle.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ReferenceStyle.text(15, 22, weight: FontWeight.w500),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ReferenceStyle.text(
                      13,
                      20,
                      color: warning ? AppColors.error : ReferenceStyle.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
