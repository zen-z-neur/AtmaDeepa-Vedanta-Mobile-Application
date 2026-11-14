/// Central AI configuration for AtmaDeepa managed AI services.
///
/// When seekers use the built-in Dīpti Credit System, the application
/// routes requests through the developer-provided managed API key pool so seekers
/// don't need to manually configure external AI accounts.
abstract final class AtmaAiConfig {
  /// Optional build-time managed API key passed via `--dart-define=ATMADEEPA_MANAGED_AI_KEY=...`.
  /// Can also be overridden in code or by the developer in Settings during testing.
  static const String compileTimeKey = String.fromEnvironment(
    'ATMADEEPA_MANAGED_AI_KEY',
    defaultValue: '',
  );

  /// Default provider used by the Dīpti managed service.
  static const String managedProvider = 'Gemini';

  /// Stable Gemini Flash model for every managed text-AI feature.
  ///
  /// Keep this as one canonical value so dialogue, verse study, concept
  /// dissection, and inner-state guidance cannot silently drift to different
  /// model generations.
  static const String managedModel = 'gemini-3.6-flash';

  /// Speech model used for divine Sanskrit recitation chanting.
  static const String managedSpeechModel = 'gemini-3.8-flash-tts';

  /// Default initial gift of Dīpti granted to new seekers upon first login.
  static const int initialDiptiGift = 48;

  /// Built-in pool of 5 verified Gemini API keys for seamless quota balancing
  /// and automated 429/503 rate-limit failover across projects.
  static const List<String> managedKeyPool = [
    'AQ.Ab8RN6Lt-3gMTgRjBdeEk2dGChq9SNQQozv_g5fkBqbcLHrDwQ',
    'AQ.Ab8RN6ImHNJWGVl1lCO7Om1kssqGR5TZtAkbcPuOhzJ4f1wi-Q',
    'AQ.Ab8RN6I7oTARaPTm98cRAt9wZRgc5dIW-tlQ4LDUZJjhSaJ-Jw',
    'AQ.Ab8RN6J5KV5V3Rd6n57Sq5QPCxT2bHI6gGukITuRQNKOoCpPYg',
    'AQ.Ab8RN6KQA0tT0d_I66itX7kABbYLTL2rERxt4kjgXT_gyIZbWw',
  ];

  /// Whether managed keys are available.
  static bool get hasManagedKeys =>
      managedKeyPool.isNotEmpty || compileTimeKey.isNotEmpty;
}
