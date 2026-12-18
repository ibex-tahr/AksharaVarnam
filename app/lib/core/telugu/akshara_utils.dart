/// Telugu Orthographic Syllable (Akshara) tokenizer & Unicode utilities.
///
/// Mirrors `data_pipeline/telugu_akshara.py` so Telugu crosswords, syllable
/// highlights, and handwriting prompts operate on complete Akshara clusters
/// rather than raw UTF-16 code units.
class AksharaUtils {
  static const int _virama = 0x0C4D; // ్
  static const int _zwj = 0x200D;
  static const int _zwnj = 0x200C;

  static bool isVowel(int cp) {
    return (cp >= 0x0C05 && cp <= 0x0C0C) ||
        (cp >= 0x0C0E && cp <= 0x0C10) ||
        (cp >= 0x0C12 && cp <= 0x0C14) ||
        cp == 0x0C60 ||
        cp == 0x0C61;
  }

  static bool isConsonant(int cp) {
    return (cp >= 0x0C15 && cp <= 0x0C28) ||
        (cp >= 0x0C2A && cp <= 0x0C39) ||
        cp == 0x0C58 ||
        cp == 0x0C59;
  }

  static bool isMatra(int cp) {
    return (cp >= 0x0C3E && cp <= 0x0C44) ||
        (cp >= 0x0C46 && cp <= 0x0C48) ||
        (cp >= 0x0C4A && cp <= 0x0C4C);
  }

  static bool isModifier(int cp) {
    return cp >= 0x0C00 && cp <= 0x0C04;
  }

  /// Splits a Telugu word into orthographic syllable (Akshara) clusters.
  ///
  /// Examples:
  /// - `పడవ` -> `['ప', 'డ', 'వ']`
  /// - `తెలుగు` -> `['తె', 'లు', 'గు']`
  /// - `అమ్మ` -> `['అ', 'మ్మ']`
  /// - `విద్యార్థి` -> `['వి', 'ద్యా', 'ర్థి']`
  static List<String> tokenize(String text) {
    final runes = text.runes.toList();
    final clusters = <String>[];
    var i = 0;
    final n = runes.length;

    while (i < n) {
      final cp = runes[i];

      if (isConsonant(cp)) {
        final buf = <int>[cp];
        i++;

        while (i < n && runes[i] == _virama) {
          if (i + 1 < n && isConsonant(runes[i + 1])) {
            buf.add(runes[i]);
            buf.add(runes[i + 1]);
            i += 2;
          } else if (i + 2 < n &&
              (runes[i + 1] == _zwj || runes[i + 1] == _zwnj) &&
              isConsonant(runes[i + 2])) {
            buf.add(runes[i]);
            buf.add(runes[i + 1]);
            buf.add(runes[i + 2]);
            i += 3;
          } else {
            buf.add(runes[i]);
            i++;
            break;
          }
        }

        while (i < n && isMatra(runes[i])) {
          buf.add(runes[i]);
          i++;
        }

        while (i < n && isModifier(runes[i])) {
          buf.add(runes[i]);
          i++;
        }

        clusters.add(String.fromCharCodes(buf));
      } else if (isVowel(cp)) {
        final buf = <int>[cp];
        i++;
        while (i < n && isModifier(runes[i])) {
          buf.add(runes[i]);
          i++;
        }
        clusters.add(String.fromCharCodes(buf));
      } else if (String.fromCharCode(cp).trim().isEmpty) {
        i++;
      } else {
        clusters.add(String.fromCharCode(cp));
        i++;
      }
    }

    return clusters;
  }

  /// Returns true if [word] contains any dependent vowel sign or halant conjunct.
  static bool hasGunintamOrOttu(String word) {
    for (final cp in word.runes) {
      if (isMatra(cp) || cp == _virama) return true;
    }
    return false;
  }
}
