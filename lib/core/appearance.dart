import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookAppearance extends ChangeNotifier {
  BookAppearance(
      {ThemeMode initial = ThemeMode.light,
      Future<void> Function(ThemeMode)? persist})
      : _mode = initial,
        _persist = persist;
  static const _preference = 'bookswap.appearance.v1';
  final Future<void> Function(ThemeMode)? _persist;
  ThemeMode _mode;
  ThemeMode get mode => _mode;

  static Future<BookAppearance> load() async {
    final prefs = SharedPreferencesAsync();
    try {
      final raw = await prefs.getString(_preference);
      final mode =
          ThemeMode.values.where((value) => value.name == raw).firstOrNull ??
              ThemeMode.light;
      return BookAppearance(
          initial: mode,
          persist: (value) => prefs.setString(_preference, value.name));
    } catch (_) {
      return BookAppearance(
          persist: (value) => prefs.setString(_preference, value.name));
    }
  }

  Future<void> setMode(ThemeMode value) async {
    final previous = _mode;
    if (previous == value) return;
    _mode = value;
    notifyListeners();
    try {
      await _persist?.call(value);
    } catch (_) {
      if (_mode == value) {
        _mode = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  static BookAppearance of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<BookAppearanceScope>();
    assert(scope != null, 'BookAppearanceScope missing from app root.');
    return scope!.notifier!;
  }
}

class BookAppearanceScope extends InheritedNotifier<BookAppearance> {
  const BookAppearanceScope(
      {required BookAppearance appearance, required super.child, super.key})
      : super(notifier: appearance);
}
