import 'package:jarvis_ai/ai/models/ai_models.dart';
import 'package:jarvis_ai/features/settings/domain/app_settings.dart';

/// Offline parser for clear local commands. Free-form chat goes to AiProvider.
class LocalIntentParser {
  const LocalIntentParser();

  static final RegExp _wakePrefix =
      RegExp(r'^\s*(?:jarvis|ҷарвис|джарвис)(?=\s|[,!.:]|$)[\s,:!.]*', caseSensitive: false);
  static final RegExp _verb = RegExp(
    r'(кун|гузор|иваз|кушо|нишон|деҳ|бигӯ|санҷ|фурӯзон|хомӯш|даргирон|фаъол|ғайрифаъол|баланд|паст|зан|фирист|пайваст|қатъ|set|change|switch|make|show|open|tell|check|launch|start|поставь|запусти|измени|сделай|переключи|открой|покажи|скажи|проверь|запомни|дар хотир дор|фаромӯш кун)',
    caseSensitive: false,
  );
  static final RegExp _number = RegExp(r'\d{1,3}');

  static const Map<AppLanguage, List<String>> _languageWords = {
    AppLanguage.tajik: ['тоҷикӣ', 'тоҷики', 'таджик', 'tajik'],
    AppLanguage.russian: ['русӣ', 'руси', 'русск', 'russian'],
    AppLanguage.english: ['english', 'англис', 'инглис', 'английск'],
    AppLanguage.german: ['deutsch', 'german', 'немецк', 'олмон'],
    AppLanguage.arabic: ['العربية', 'arabic', 'арабск', 'арабӣ'],
    AppLanguage.spanish: ['español', 'spanish', 'испанск', 'испанӣ'],
    AppLanguage.portuguese: ['português', 'portuguese', 'португальск', 'португал'],
    AppLanguage.korean: ['한국어', 'korean', 'корейск', 'кореягӣ'],
    AppLanguage.chinese: ['中文', 'chinese', 'китайск', 'хитоӣ'],
    AppLanguage.japanese: ['日本語', 'japanese', 'японск', 'ёпунӣ'],
    AppLanguage.italian: ['italiano', 'italian', 'итальянск', 'итальянӣ'],
    AppLanguage.turkish: ['türkçe', 'turkish', 'турецк', 'туркӣ'],
  };

  ToolCall? parse(String input) {
    if (!_wakePrefix.hasMatch(input)) return null;
    final text = input.toLowerCase().replaceFirst(_wakePrefix, '').trim();
    if (text.isEmpty || !_verb.hasMatch(text)) return null;

    final rememberAt = _indexOfAny(text, ['запомни', 'дар хотир дор', 'ёд гир']);
    if (rememberAt >= 0) {
      final note = text.substring(rememberAt).replaceFirst(
        RegExp(r'^(запомни|дар хотир дор|ёд гир)\s*'), '').trim();
      if (note.isNotEmpty) return ToolCall('rememberNote', {'text': note});
    }
    return _theme(text) ?? _language(text) ?? _speed(text) ?? _voice(text) ??
        _volume(text) ?? _battery(text) ?? _network(text) ??
        _openApplication(text) ?? _settingsScreen(text) ?? _deviceInfo(text);
  }

  int _indexOfAny(String text, List<String> words) {
    var best = -1;
    for (final word in words) {
      final index = text.indexOf(word);
      if (index >= 0 && (best < 0 || index < best)) best = index;
    }
    return best;
  }

  bool _hasAny(String text, List<String> words) =>
      words.any((word) => text.contains(word));

  ToolCall? _theme(String text) {
    if (!_hasAny(text, ['theme', 'мавзӯъ', 'мавзуъ', 'тему'])) return null;
    if (_hasAny(text, ['dark', 'торик', 'тёмн', 'темн'])) return const ToolCall('changeTheme', {'mode': 'dark'});
    if (_hasAny(text, ['light', 'равшан', 'светл'])) return const ToolCall('changeTheme', {'mode': 'light'});
    if (_hasAny(text, ['system', 'система'])) return const ToolCall('changeTheme', {'mode': 'system'});
    return null;
  }

  ToolCall? _language(String text) {
    if (!_hasAny(text, ['забон', 'language', 'язык'])) return null;
    for (final entry in _languageWords.entries) {
      if (_hasAny(text, entry.value)) return ToolCall('changeLanguage', {'language': entry.key.name});
    }
    return null;
  }

  ToolCall? _speed(String text) {
    if (!_hasAny(text, ['суръат', 'speed', 'скорост'])) return null;
    if (_hasAny(text, ['кам', 'slower', 'медленн', 'decrease', 'reduce'])) return const ToolCall('changeSpeechSpeed', {'delta': -0.1});
    if (_hasAny(text, ['зиёд', 'тез', 'faster', 'быстр', 'increase'])) return const ToolCall('changeSpeechSpeed', {'delta': 0.1});
    return null;
  }

  ToolCall? _voice(String text) {
    if (!_hasAny(text, ['овоз', 'voice', 'голос'])) return null;
    if (_hasAny(text, ['занона', 'female', 'женск'])) return const ToolCall('changeVoice', {'voice': 'female'});
    if (_hasAny(text, ['мардона', 'male', 'мужск'])) return const ToolCall('changeVoice', {'voice': 'male'});
    return null;
  }

  ToolCall? _volume(String text) {
    if (!_hasAny(text, ['садо', 'овоз', 'volume', 'громкост', 'звук'])) return null;
    final number = _number.firstMatch(text);
    if (number != null) {
      final percent = int.parse(number.group(0)!).clamp(0, 100).toInt();
      return ToolCall('setVolume', {'percent': percent});
    }
    if (_hasAny(text, ['чанд', 'нишон', 'бигӯ', 'show', 'tell', 'скажи', 'покажи'])) return const ToolCall('getVolume');
    return null;
  }

  ToolCall? _battery(String text) {
    if (!_hasAny(text, ['батаре', 'заряд', 'battery', 'аккумулятор'])) return null;
    return const ToolCall('getBatteryStatus');
  }

  ToolCall? _network(String text) {
    if (!_hasAny(text, ['интернет', 'пайвастшавӣ', 'network', 'сеть', 'wifi', 'wi-fi', 'вай-фай'])) return null;
    return const ToolCall('getNetworkStatus');
  }

  ToolCall? _openApplication(String text) {
    if (!_hasAny(text, ['кушо', 'open', 'открой', 'launch', 'start', 'запусти'])) return null;
    const apps = <String, List<String>>{
      'telegram': ['telegram', 'телеграм'],
      'whatsapp': ['whatsapp', 'ватсап', 'вотсап'],
      'youtube': ['youtube', 'ютуб'],
      'chrome': ['chrome', 'браузер'],
      'instagram': ['instagram', 'инстаграм'],
    };
    for (final entry in apps.entries) {
      if (_hasAny(text, entry.value)) {
        return ToolCall('openApplication', {'app': entry.key});
      }
    }
    return null;
  }

  ToolCall? _settingsScreen(String text) {
    if (_hasAny(text, ['танзимоти барнома', 'настройки приложения', 'app settings', 'application settings'])) return const ToolCall('openApplicationSettings');
    if (_hasAny(text, ['танзимоти телефон', 'танзимоти система', 'настройки телефона', 'настройки системы', 'phone settings', 'system settings', 'android settings'])) return const ToolCall('openSystemSettings');
    return null;
  }

  ToolCall? _deviceInfo(String text) {
    if (!_hasAny(text, ['дастгоҳ', 'device', 'устройств'])) return null;
    return const ToolCall('getDeviceInfo');
  }
}
