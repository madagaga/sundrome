const _accents = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
const _plain = 'aaaaaaceeeeiiiinooooouuuuyy';
final _fold = {for (var i = 0; i < _accents.length; i++) _accents[i]: _plain[i]};

/// Lowercases [text] and strips common Latin accents for forgiving matching.
String normalizeSearch(String text) {
  final out = StringBuffer();
  for (final ch in text.toLowerCase().split('')) {
    out.write(_fold[ch] ?? ch);
  }
  return out.toString();
}

/// True if every word of [query] matches a word of [key] exactly, as a
/// prefix, or within a small edit distance (typo tolerance). Both arguments
/// must already be normalized.
bool fuzzyMatches(List<String> query, String key) {
  final words = key.split(' ');
  return query.every(
    (q) => words.any((w) => w.startsWith(q) || _closeEnough(q, w)),
  );
}

/// Allowed typos grow with word length: none up to 3 chars, one up to 6.
bool _closeEnough(String a, String b) {
  final maxDist = a.length <= 3 ? 0 : (a.length <= 6 ? 1 : 2);
  if (maxDist == 0 || (a.length - b.length).abs() > maxDist) return false;
  return _levenshtein(a, b) <= maxDist;
}

int _levenshtein(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var cur = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final best = prev[j - 1] + cost;
      final del = prev[j] + 1;
      final ins = cur[j - 1] + 1;
      cur[j] = best < del ? (best < ins ? best : ins) : (del < ins ? del : ins);
    }
    final tmp = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[b.length];
}
