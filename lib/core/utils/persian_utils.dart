/// Utilities for Persian/English numerals and normalized text search.
abstract final class PersianUtils {
  static const _englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  static const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  static const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  static String toPersianDigits(String input) {
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_englishDigits[i], _persianDigits[i]);
      out = out.replaceAll(_arabicDigits[i], _persianDigits[i]);
    }
    return out;
  }

  static String toEnglishDigits(String input) {
    var out = input;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(_persianDigits[i], _englishDigits[i]);
      out = out.replaceAll(_arabicDigits[i], _englishDigits[i]);
    }
    return out;
  }

  static String digits(Object value, {required bool isPersian}) {
    final s = value.toString();
    return isPersian ? toPersianDigits(s) : toEnglishDigits(s);
  }

  static String normalizeSearch(String input) {
    return toEnglishDigits(input)
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('\u200c', ' ')
        .trim()
        .toLowerCase();
  }
}
