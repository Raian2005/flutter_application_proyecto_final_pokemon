import 'package:flutter/material.dart';

class AchievementData {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final bool unlocked;

  const AchievementData({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unlocked,
  });
}

class RankingEntryData {
  final int score;
  final int total;
  final DateTime date;

  const RankingEntryData({
    required this.score,
    required this.total,
    required this.date,
  });
}
