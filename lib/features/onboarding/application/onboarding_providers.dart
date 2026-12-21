import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/onboarding_preferences_repository.dart';

final onboardingPreferencesRepositoryProvider =
    Provider<OnboardingPreferencesRepository>(
      (ref) => const OnboardingPreferencesRepository(),
    );
