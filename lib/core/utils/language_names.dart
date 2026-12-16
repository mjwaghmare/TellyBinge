/// English name for a TMDB `original_language` code: "ko" -> "Korean".
///
/// Null when there is nothing worth showing (no code, or TMDB's "xx", which
/// means the title has no spoken language). An unknown code comes back in
/// upper case rather than being hidden.
String? languageNameOf(String? code) {
  final key = code?.trim().toLowerCase() ?? '';
  if (key.isEmpty || key == 'xx') return null;
  return _names[key] ?? key.toUpperCase();
}

const Map<String, String> _names = {
  'af': 'Afrikaans', 'am': 'Amharic', 'ar': 'Arabic', 'as': 'Assamese',
  'ay': 'Aymara', 'az': 'Azerbaijani', 'be': 'Belarusian', 'bg': 'Bulgarian',
  'bm': 'Bambara', 'bn': 'Bengali', 'bo': 'Tibetan', 'bs': 'Bosnian',
  'ca': 'Catalan',
  // Not ISO: TMDB uses "cn" for Cantonese and "zh" for Mandarin.
  'cn': 'Cantonese',
  'cs': 'Czech', 'cy': 'Welsh', 'da': 'Danish', 'de': 'German',
  'dv': 'Dhivehi', 'dz': 'Dzongkha', 'el': 'Greek', 'en': 'English',
  'eo': 'Esperanto', 'es': 'Spanish', 'et': 'Estonian', 'eu': 'Basque',
  'fa': 'Persian', 'ff': 'Fulah', 'fi': 'Finnish', 'fo': 'Faroese',
  'fr': 'French', 'fy': 'Frisian', 'ga': 'Irish', 'gd': 'Scottish Gaelic',
  'gl': 'Galician', 'gn': 'Guarani', 'gu': 'Gujarati', 'ha': 'Hausa',
  'he': 'Hebrew', 'hi': 'Hindi', 'hr': 'Croatian', 'ht': 'Haitian Creole',
  'hu': 'Hungarian', 'hy': 'Armenian', 'id': 'Indonesian', 'ig': 'Igbo',
  'is': 'Icelandic', 'it': 'Italian', 'iu': 'Inuktitut', 'ja': 'Japanese',
  'jv': 'Javanese', 'ka': 'Georgian', 'kk': 'Kazakh', 'kl': 'Greenlandic',
  'km': 'Khmer', 'kn': 'Kannada', 'ko': 'Korean', 'ks': 'Kashmiri',
  'ku': 'Kurdish', 'ky': 'Kyrgyz', 'la': 'Latin', 'lb': 'Luxembourgish',
  'ln': 'Lingala', 'lo': 'Lao', 'lt': 'Lithuanian', 'lv': 'Latvian',
  'mg': 'Malagasy', 'mi': 'Maori', 'mk': 'Macedonian', 'ml': 'Malayalam',
  'mn': 'Mongolian', 'mr': 'Marathi', 'ms': 'Malay', 'mt': 'Maltese',
  'my': 'Burmese', 'nb': 'Norwegian', 'ne': 'Nepali', 'nl': 'Dutch',
  'nn': 'Norwegian', 'no': 'Norwegian', 'or': 'Odia', 'pa': 'Punjabi',
  'pl': 'Polish', 'ps': 'Pashto', 'pt': 'Portuguese', 'qu': 'Quechua',
  'ro': 'Romanian', 'ru': 'Russian', 'rw': 'Kinyarwanda', 'sa': 'Sanskrit',
  'sd': 'Sindhi', 'se': 'Northern Sami', 'sh': 'Serbo-Croatian',
  'si': 'Sinhala', 'sk': 'Slovak', 'sl': 'Slovenian', 'sm': 'Samoan',
  'so': 'Somali', 'sq': 'Albanian', 'sr': 'Serbian', 'su': 'Sundanese',
  'sv': 'Swedish', 'sw': 'Swahili', 'ta': 'Tamil', 'te': 'Telugu',
  'tg': 'Tajik', 'th': 'Thai', 'ti': 'Tigrinya', 'tk': 'Turkmen',
  'tl': 'Tagalog', 'tn': 'Tswana', 'tr': 'Turkish', 'tt': 'Tatar',
  'ug': 'Uyghur', 'uk': 'Ukrainian', 'ur': 'Urdu', 'uz': 'Uzbek',
  'vi': 'Vietnamese', 'wo': 'Wolof', 'xh': 'Xhosa', 'yi': 'Yiddish',
  'yo': 'Yoruba', 'zh': 'Mandarin', 'zu': 'Zulu',
};
