import 'package:material_ui/material_ui.dart';

import '../models/dday.dart';
import '../models/dday_calc.dart';
import '../theme.dart';

/// 목록에 보이는 디데이 카드.
class DDayCard extends StatelessWidget {
  const DDayCard({super.key, required this.dday, required this.today, this.onTap, this.onLongPress});

  final DDay dday;
  final DateTime today;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = statusOf(dday, today);
    final t = Theme.of(context).textTheme;
    final tone = AppColors.tone(dday.colorIndex);
    final faded = s.isPast && !dday.countFromOne;
    final thisYear = thisYearLabel(dday, today);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
          child: Row(
            children: [
              EmojiBadge(emoji: dday.emoji, colorIndex: dday.colorIndex),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dday.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(dateLabel(dday, s.target),
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                        ),
                        if (dday.repeatYearly) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.autorenew_rounded, size: 14, color: AppColors.inkSoft),
                        ],
                        if (dday.notifyOffsets.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.notifications_none_rounded, size: 14, color: AppColors.inkSoft),
                        ],
                      ],
                    ),
                    if (thisYear != null) ...[
                      const SizedBox(height: 2),
                      Text(thisYear,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: AppColors.inkSoft.withValues(alpha: 0.8))),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    s.label,
                    style: t.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: faded ? AppColors.inkSoft : tone,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (s.caption != null)
                    Text(s.caption!, style: t.labelSmall?.copyWith(color: AppColors.inkSoft)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 가장 가까운 디데이를 크게 보여 주는 카드.
class HeroDDayCard extends StatelessWidget {
  const HeroDDayCard({super.key, required this.dday, required this.today, this.onTap, this.onLongPress});

  final DDay dday;
  final DateTime today;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = statusOf(dday, today);
    final t = Theme.of(context).textTheme;
    final tone = AppColors.tone(dday.colorIndex);
    final bg = AppColors.toneBg(dday.colorIndex);
    final thisYear = thisYearLabel(dday, today);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(dday.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(dday.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  if (s.caption != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(s.caption!, style: t.labelMedium?.copyWith(color: tone, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                s.label,
                style: t.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tone,
                  letterSpacing: -1.5,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.isToday ? '바로 오늘이에요 🎉' : dateLabel(dday, s.target),
                style: t.bodyMedium?.copyWith(color: AppColors.ink.withValues(alpha: 0.65)),
              ),
              if (thisYear != null) ...[
                const SizedBox(height: 2),
                Text(thisYear, style: t.bodySmall?.copyWith(color: AppColors.ink.withValues(alpha: 0.5))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class EmojiBadge extends StatelessWidget {
  const EmojiBadge({super.key, required this.emoji, required this.colorIndex, this.size = 46});

  final String emoji;
  final int colorIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.toneBg(colorIndex),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.46)),
    );
  }
}
