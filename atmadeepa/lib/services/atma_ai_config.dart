/// Central AI configuration for AtmaDeepa managed AI services.
///
/// When seekers use the built-in Dīpti Credit System, the application
/// routes requests through the developer-provided managed API key pool so seekers
/// don't need to manually configure external AI accounts.
abstract final class AtmaAiConfig {
  /// Master toggle for all Developer Settings across the entire application:
  /// - Notification preview simulator ("Send test notification")
  /// - Developer Options & AI section in Settings & Profile
  /// - Developer Sandbox & Diagnostics (Ritual resets, cache clear, startup stage testing)
  /// - Managed AI API Key configuration & debug panels
  /// - GPay Test Checkout Simulator
  ///
  /// Change this single boolean value to `true` to make developer settings visible,
  /// or `false` to hide them across the entire application.
  /// Defaults to `true` for development and testing as requested.
  static const bool enableDeveloperSettings = true;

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
  static const String managedModel = 'gemini-3-flash-preview';

  /// Priority list of Gemini models used for automatic retries when the
  /// primary model does not respond or fails.
  static const List<String> geminiFallbackPriority = [
    'gemini-3-flash-preview',
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
  ];

  /// Speech model used for divine Sanskrit recitation chanting.
  static const String managedSpeechModel = 'gemini-3.8-flash-tts';

  /// Default initial gift of Dīpa granted to new seekers upon first login.
  static const int initialDipaGift = 30;

  /// Backward-compatibility alias for [initialDipaGift].
  static const int initialDiptiGift = initialDipaGift;
  static const int initialdipaGift = initialDipaGift;

  /// Managed key pool for failover. For security reasons, live API keys
  /// must NEVER be hardcoded in client source code or checked into version control.
  /// Keys are supplied securely at build time via `--dart-define=ATMADEEPA_MANAGED_AI_KEY=...`,
  /// via the backend proxy (askGemini), or loaded dynamically from secure runtime config.
  static const List<String> managedKeyPool = [];

  /// Whether managed keys are available.
  static bool get hasManagedKeys =>
      managedKeyPool.isNotEmpty || compileTimeKey.isNotEmpty;
}
