import 'package:flutter/material.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_dimens.dart';
import 'package:flutter_application_proyecto_final_pokemon/core/theme/app_theme.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/domain/trivia_strings.dart';
import 'package:flutter_application_proyecto_final_pokemon/features/trivia/presentation/models/trivia_view_data.dart';

class AchievementBadge extends StatelessWidget {
  const AchievementBadge({super.key, required this.achievement});

  final AchievementData achievement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = PokedexTheme.of(context);
    final s = TriviaStrings.of(context);
    final on = achievement.unlocked;
    final accent = theme.colorScheme.primary;

    return Semantics(
      label: '${achievement.title}. ${achievement.description}. ${on ? s.unlocked : s.locked}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(Gap.m),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(Radii.field + 4),
          border: Border.all(color: on ? accent.withValues(alpha: 0.4) : t.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? accent.withValues(alpha: 0.14) : t.surfaceMuted,
                  ),
                  child: Icon(achievement.icon, size: 20, color: on ? accent : t.inkMuted),
                ),
                const Spacer(),
                if (!on) Icon(Icons.lock_outline_rounded, size: 16, color: t.inkMuted),
              ],
            ),
            const SizedBox(height: Gap.s),
            Text(
              achievement.title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: on ? theme.colorScheme.onSurface : t.inkMuted,
              ),
            ),
            Text(
              achievement.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: t.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
