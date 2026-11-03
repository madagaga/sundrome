import 'package:flutter_test/flutter_test.dart';
import 'package:music_client/app/utils/search_text.dart';

void main() {
  const key = 'daft punk get lucky random access memories';

  test('normalizeSearch strips accents and case', () {
    expect(normalizeSearch('Édith Piaf'), 'edith piaf');
  });

  test('fuzzyMatches tolerates typos', () {
    expect(fuzzyMatches(['dafk', 'punk'], key), isTrue);
    expect(fuzzyMatches(['lucy'], key), isTrue);
    expect(fuzzyMatches(['rando'], key), isTrue); // prefix
  });

  test('fuzzyMatches rejects unrelated words', () {
    expect(fuzzyMatches(['metallica'], key), isFalse);
    expect(fuzzyMatches(['daft', 'zzzz'], key), isFalse);
  });
}
