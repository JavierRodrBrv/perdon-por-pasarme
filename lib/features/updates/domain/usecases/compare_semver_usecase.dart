/// Pure domain use case for comparing semantic versions (`major.minor.patch`).
final class CompareSemVerUseCase {
  const CompareSemVerUseCase();

  bool isNewer({required String current, required String latest}) =>
      compare(latest, current) > 0;

  int compare(String a, String b) {
    final left = _parseCore(a);
    final right = _parseCore(b);
    for (var i = 0; i < 3; i++) {
      if (left[i] != right[i]) {
        return left[i] < right[i] ? -1 : 1;
      }
    }
    return 0;
  }

  List<int> _parseCore(String raw) {
    final core = _stripAffixes(raw);
    final parts = core.split('.');
    return <int>[
      _partAt(parts, 0),
      _partAt(parts, 1),
      _partAt(parts, 2),
    ];
  }

  String _stripAffixes(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned.split('+').first.split('-').first;
  }

  int _partAt(List<String> parts, int index) =>
      index < parts.length ? (int.tryParse(parts[index]) ?? 0) : 0;
}
