/// Pure semantic version comparator (`major.minor.patch`).
abstract final class VersionComparator {
  /// Returns `true` when [current] is strictly lower than [minimum].
  static bool isVersionLower(String current, String minimum) {
    final currentParts = _parse(current);
    final minimumParts = _parse(minimum);
    for (var i = 0; i < 3; i++) {
      if (currentParts[i] < minimumParts[i]) return true;
      if (currentParts[i] > minimumParts[i]) return false;
    }
    return false;
  }

  static List<int> _parse(String raw) {
    final core = raw.trim().split('+').first.split('-').first;
    final segments = core.split('.');
    return List<int>.generate(3, (index) {
      if (index >= segments.length) return 0;
      return int.tryParse(segments[index].trim()) ?? 0;
    });
  }
}
