/// What an offline friend's avatar is doing. Everyone shares one routine,
/// run on each player's own local time. (Personalized routines are a
/// planned premium feature.)
enum OfflineActivity {
  sleeping('💤', 'Sleeping'),
  yoga('🧘', 'Yoga'),
  eating('🍜', 'Eating'),
  working('💻', 'Working');

  const OfflineActivity(this.emoji, this.label);
  final String emoji;
  final String label;
}

/// [utcOffset] is the player's own time-zone offset.
OfflineActivity offlineActivityAt(DateTime nowUtc, Duration utcOffset) {
  final h = nowUtc.toUtc().add(utcOffset).hour;
  if (h >= 23 || h < 7) return OfflineActivity.sleeping;
  if (h < 8) return OfflineActivity.yoga;
  if (h < 9) return OfflineActivity.eating;
  if (h < 13) return OfflineActivity.working;
  if (h < 14) return OfflineActivity.eating;
  if (h < 18) return OfflineActivity.working;
  if (h < 19) return OfflineActivity.yoga;
  if (h < 21) return OfflineActivity.eating;
  return OfflineActivity.working;
}
