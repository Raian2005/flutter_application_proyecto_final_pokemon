import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_dimens.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_theme.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/utils/formatters.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/presentation/models/trivia_view_data.dart';

class RankingTile extends StatelessWidget {
  const RankingTile({
    super.key,
    required this.position,
    required this.entry,
  });

  final int position;
  final RankingEntryData entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = PokedexTheme.of(context);
    final dateStr = '${entry.date.day}/${entry.date.month}, ${Fmt.syncTime(entry.date)}';

    final isTop = position == 1;
    final badgeColor = isTop ? const Color(0xFFE53935) : Colors.grey.shade200;
    final textColor = isTop ? Colors.white : Colors.black87;

    return Container(
      margin: const EdgeInsets.only(bottom: Gap.s),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badgeColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$position',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.score} de ${entry.total} aciertos',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  dateStr,
                  style: theme.textTheme.labelSmall?.copyWith(color: t.inkMuted),
                ),
              ],
            ),
          ),
          Text(
            '${entry.score * 100}',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
