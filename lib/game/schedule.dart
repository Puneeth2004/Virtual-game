/// What an offline friend's avatar is doing. One fixed schedule for everyone
/// (per-time-zone schedules are a planned premium feature).
enum OfflineActivity {
  sleeping('💤', 'sleeping'),
  yoga('🧘', 'doing yoga'),
  eating('🍜', 'eating'),
  working('💻', 'working');

  const OfflineActivity(this.emoji, this.label);
  final String emoji;
  final String label;
}

OfflineActivity offlineActivityAt(DateTime time) {
  final h = time.hour;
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
