import 'package:shared_preferences/shared_preferences.dart';

/// On-device preferences: onboarding seen, language, theme, notifications.
class PreferencesService {
  SharedPreferences? _prefs;

  Future<void> init() async => _prefs = await SharedPreferences.getInstance();

  bool get onboardingSeen => _prefs?.getBool('onboarding_seen') ?? false;
  Future<void> setOnboardingSeen() async =>
      _prefs?.setBool('onboarding_seen', true);

  String get language => _prefs?.getString('language') ?? 'en';
  Future<void> setLanguage(String v) async => _prefs?.setString('language', v);

  bool get darkMode => _prefs?.getBool('dark_mode') ?? false;
  Future<void> setDarkMode(bool v) async => _prefs?.setBool('dark_mode', v);

  bool get notifications => _prefs?.getBool('notifications') ?? true;
  Future<void> setNotifications(bool v) async =>
      _prefs?.setBool('notifications', v);
}
