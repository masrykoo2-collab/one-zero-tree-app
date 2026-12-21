import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPreferencesRepository {
  const OnboardingPreferencesRepository();

  static const String completionPreferenceKey = 'onboarding_completed_v1';

  Future<bool> hasCompletedOnboarding() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(completionPreferenceKey) ?? false;
  }

  Future<void> markCompleted() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(completionPreferenceKey, true);
    if (!saved) {
      throw StateError('Could not save onboarding completion.');
    }
  }
}
