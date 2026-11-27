import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../screens/login_screen.dart';
import '../ui_components.dart';

/// Features that are unavailable in Offline Mode and/or Guest Mode and are
/// limited to their Home screen preview (while Scripture Reading remains enabled).
enum RestrictedFeature {
  acharya,
  dipa,
  milestones,
  sadhana,
  concepts,
  sangha,
  dailyQuiz,
  sankalpa,
  innerState,
  saved,
  aiStudy,
}

enum _AccessModeState { full, offlineOnly, guestOnly, offlineAndGuest }

_AccessModeState _modeFor(AppController app, {bool requireOnline = true}) {
  final offline = requireOnline && app.isOffline;
  final guest = !app.auth.isAuthenticated;
  if (offline && guest) return _AccessModeState.offlineAndGuest;
  if (offline) return _AccessModeState.offlineOnly;
  if (guest) return _AccessModeState.guestOnly;
  return _AccessModeState.full;
}

String _copy(
  AppLanguage lang, {
  required String en,
  required String hi,
  required String ne,
}) => switch (lang) {
  AppLanguage.english => en,
  AppLanguage.hindi => hi,
  AppLanguage.nepali => ne,
};

extension RestrictedFeatureCopy on RestrictedFeature {
  IconData get icon => switch (this) {
    RestrictedFeature.acharya => Icons.auto_awesome_rounded,
    RestrictedFeature.dipa => Icons.local_fire_department_outlined,
    RestrictedFeature.milestones => Icons.workspace_premium_outlined,
    RestrictedFeature.sadhana => Icons.self_improvement_rounded,
    RestrictedFeature.concepts => Icons.lightbulb_outline_rounded,
    RestrictedFeature.sangha => Icons.groups_outlined,
    RestrictedFeature.dailyQuiz => Icons.quiz_outlined,
    RestrictedFeature.sankalpa => Icons.flag_outlined,
    RestrictedFeature.innerState => Icons.spa_outlined,
    RestrictedFeature.saved => Icons.bookmark_border_rounded,
    RestrictedFeature.aiStudy => Icons.auto_awesome_outlined,
  };

  /// Whether this feature requires an active internet connection (in addition
  /// to being signed in). All listed dedicated pages/extra features require
  /// online access except viewing already-cached Saved verses when signed in.
  bool get requiresOnline => this != RestrictedFeature.saved;

  String titleFor(AppLanguage lang) => switch (this) {
    RestrictedFeature.acharya => _copy(
      lang,
      en: 'AI Acharya',
      hi: 'AI आचार्य',
      ne: 'AI आचार्य',
    ),
    RestrictedFeature.dipa => _copy(
      lang,
      en: 'Dipa Offerings',
      hi: 'दीप अर्पण',
      ne: 'दीप अर्पण',
    ),
    RestrictedFeature.milestones => _copy(
      lang,
      en: 'Milestones',
      hi: 'उपलब्धियाँ',
      ne: 'उपलब्धीहरू',
    ),
    RestrictedFeature.sadhana => _copy(
      lang,
      en: 'Daily Sadhana',
      hi: 'दैनिक साधना',
      ne: 'दैनिक साधना',
    ),
    RestrictedFeature.concepts => _copy(
      lang,
      en: 'Concepts & Analogies',
      hi: 'सिद्धान्त एवं दृष्टान्त',
      ne: 'सिद्धान्त र दृष्टान्त',
    ),
    RestrictedFeature.sangha => _copy(
      lang,
      en: 'Sangha',
      hi: 'सङ्घ',
      ne: 'सङ्घ',
    ),
    RestrictedFeature.dailyQuiz => _copy(
      lang,
      en: 'Daily Quiz',
      hi: 'दैनिक प्रश्नोत्तरी',
      ne: 'दैनिक प्रश्नोत्तरी',
    ),
    RestrictedFeature.sankalpa => _copy(
      lang,
      en: 'Sankalpa Challenges',
      hi: 'सङ्कल्प अभ्यास',
      ne: 'सङ्कल्प अभ्यास',
    ),
    RestrictedFeature.innerState => _copy(
      lang,
      en: 'Inner State Guidance',
      hi: 'मनःस्थिति मार्गदर्शन',
      ne: 'मनस्थिति मार्गदर्शन',
    ),
    RestrictedFeature.saved => _copy(
      lang,
      en: 'Saved Verses & Notes',
      hi: 'सङ्ग्रहीत श्लोक व टिप्पणियाँ',
      ne: 'सङ्ग्रहीत श्लोक र टिप्पणी',
    ),
    RestrictedFeature.aiStudy => _copy(
      lang,
      en: 'AI Verse Study',
      hi: 'AI श्लोक व्याख्या',
      ne: 'AI श्लोक व्याख्या',
    ),
  };

  String _unavailableMessage(AppLanguage lang, _AccessModeState mode) {
    final name = titleFor(lang);
    return switch (mode) {
      _AccessModeState.offlineAndGuest => _copy(
        lang,
        en: '$name is unavailable in Offline & Guest Mode. Connect to the internet and sign in to unlock it. Scripture reading remains available offline.',
        hi: '$name ऑफ़लाइन और अतिथि मोड में उपलब्ध नहीं है। इसे उपयोग करने के लिए इंटरनेट से जुड़ें और साइन इन करें। शास्त्र पठन ऑफ़लाइन उपलब्ध है।',
        ne: '$name अफलाइन र अतिथि मोडमा उपलब्ध छैन। यसलाई खोल्न इन्टरनेट जोडेर साइन इन गर्नुहोस्। शास्त्र पठन अफलाइनमा उपलब्ध छ।',
      ),
      _AccessModeState.offlineOnly => _copy(
        lang,
        en: '$name requires an internet connection and is unavailable in Offline Mode. You can continue reading scriptures offline.',
        hi: '$name के लिए इंटरनेट आवश्यक है और यह ऑफ़लाइन मोड में उपलब्ध नहीं है। आप ऑफ़लाइन शास्त्र पठन जारी रख सकते हैं।',
        ne: '$name का लागि इन्टरनेट आवश्यक छ र यो अफलाइन मोडमा उपलब्ध छैन। तपाईं अफलाइनमा शास्त्र पठन जारी राख्न सक्नुहुन्छ।',
      ),
      _AccessModeState.guestOnly => _copy(
        lang,
        en: '$name requires a signed-in account. Sign in to unlock full features, or continue reading scriptures in Guest Mode.',
        hi: '$name के लिए साइन इन आवश्यक है। सभी सुविधाएँ खोलने के लिए साइन इन करें, या अतिथि मोड में शास्त्र पढ़ना जारी रखें।',
        ne: '$name का लागि साइन इन आवश्यक छ। सबै सुविधा खोल्न साइन इन गर्नुहोस्, वा अतिथि मोडमा शास्त्र पठन जारी राख्नुहोस्।',
      ),
      _AccessModeState.full => '',
    };
  }
}

/// Compact or standard notification banner shown on Home, Profile, Saved,
/// Login, and inline AI panels when in Offline Mode and/or Guest Mode.
class AccessRestrictionBanner extends StatelessWidget {
  const AccessRestrictionBanner({
    super.key,
    required this.app,
    this.compact = false,
    this.customMessage,
    this.showWhenOnlineGuest = true,
  });

  final AppController app;
  final bool compact;
  final String? customMessage;
  final bool showWhenOnlineGuest;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        final mode = _modeFor(app);
        if (mode == _AccessModeState.full) return const SizedBox.shrink();
        if (!showWhenOnlineGuest && mode == _AccessModeState.guestOnly) {
          return const SizedBox.shrink();
        }

        final lang = context.appLanguage;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = mode == _AccessModeState.guestOnly
            ? AtmaColors.accent(context)
            : (isDark ? const Color(0xFFFFB74D) : const Color(0xFFD97706));

        final IconData icon = switch (mode) {
          _AccessModeState.offlineAndGuest => Icons.cloud_off_rounded,
          _AccessModeState.offlineOnly => Icons.wifi_off_rounded,
          _AccessModeState.guestOnly => Icons.person_outline_rounded,
          _AccessModeState.full => Icons.check_circle_outline,
        };

        final String title = switch (mode) {
          _AccessModeState.offlineAndGuest => _copy(
            lang,
            en: 'Offline & Guest Mode',
            hi: 'ऑफ़लाइन व अतिथि मोड',
            ne: 'अफलाइन र अतिथि मोड',
          ),
          _AccessModeState.offlineOnly => _copy(
            lang,
            en: 'Offline Mode Active',
            hi: 'ऑफ़लाइन मोड सक्रिय',
            ne: 'अफलाइन मोड सक्रिय',
          ),
          _AccessModeState.guestOnly => _copy(
            lang,
            en: 'Guest Mode',
            hi: 'अतिथि मोड',
            ne: 'अतिथि मोड',
          ),
          _AccessModeState.full => '',
        };

        final String message =
            customMessage ??
            switch (mode) {
              _AccessModeState.offlineAndGuest => _copy(
                lang,
                en: 'Scripture reading is enabled offline. AI Acharya, Dipa, Milestones, Sadhana, Concepts & extra features require internet and sign-in.',
                hi: 'शास्त्र पठन ऑफ़लाइन उपलब्ध है। AI आचार्य, दीप, उपलब्धियाँ, साधना, सिद्धान्त व अतिरिक्त सुविधाएँ इंटरनेट और साइन-इन के बाद चलेंगी।',
                ne: 'शास्त्र पठन अफलाइनमा उपलब्ध छ। AI आचार्य, दीप, उपलब्धी, साधना, सिद्धान्त र अतिरिक्त सुविधाका लागि इन्टरनेट र साइन-इन चाहिन्छ।',
              ),
              _AccessModeState.offlineOnly => _copy(
                lang,
                en: 'Scripture reading works offline. AI Acharya, Dipa, Milestones, Sadhana, Concepts & online features are paused until reconnected.',
                hi: 'शास्त्र पठन ऑफ़लाइन उपलब्ध है। इंटरनेट जुड़ने तक AI आचार्य, दीप, उपलब्धियाँ, साधना, सिद्धान्त व ऑनलाइन सुविधाएँ सीमित हैं।',
                ne: 'शास्त्र पठन अफलाइनमा चल्छ। इन्टरनेट नजोडिएसम्म AI आचार्य, दीप, उपलब्धी, साधना, सिद्धान्त र अनलाइन सुविधा सीमित छन्।',
              ),
              _AccessModeState.guestOnly => _copy(
                lang,
                en: 'Scripture reading & Home preview are open. Sign in to unlock AI Acharya, Dipa, Milestones, Sadhana, Concepts & Sangha.',
                hi: 'शास्त्र पठन व मुख्य पृष्ठ खुला है। AI आचार्य, दीप, उपलब्धियाँ, साधना, सिद्धान्त व सङ्घ के लिए साइन इन करें।',
                ne: 'शास्त्र पठन र गृहपृष्ठ खुला छ। AI आचार्य, दीप, उपलब्धी, साधना, सिद्धान्त र सङ्घ खोल्न साइन इन गर्नुहोस्।',
              ),
              _AccessModeState.full => '',
            };

        final isChecking = app.connectivity.isChecking;

        return Container(
          key: ValueKey('access-banner-${mode.name}'),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 15,
            vertical: compact ? 10 : 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 14 : 18),
            color: isDark
                ? accent.withValues(alpha: 0.12)
                : accent.withValues(alpha: 0.08),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.34 : 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: compact ? 28 : 34,
                height: compact ? 28 : 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
                ),
                child: Icon(icon, size: compact ? 16 : 18, color: accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: compact ? 12.5 : 13.5,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: compact ? 11.5 : 12.2,
                        height: 1.4,
                        color: AtmaColors.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (mode == _AccessModeState.guestOnly)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    AtmaPageRoute<void>(
                      builder: (_) => LoginScreen(
                        app: app,
                        isPushed: true,
                        preserveRoute: true,
                      ),
                    ),
                  ),
                  child: Text(
                    _copy(lang, en: 'Sign In', hi: 'साइन इन', ne: 'साइन इन'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: isChecking
                      ? null
                      : () => app.connectivity.checkConnection(),
                  child: isChecking
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                          ),
                        )
                      : Text(
                          _copy(
                            lang,
                            en: 'Retry',
                            hi: 'पुनः प्रयास',
                            ne: 'पुनः प्रयास',
                          ),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Small inline badge used on Home cards/portals to communicate Offline / Sign-in
/// requirement cleanly before tapping.
class RestrictedBadge extends StatelessWidget {
  const RestrictedBadge({
    super.key,
    required this.app,
    this.requireOnline = true,
  });

  final AppController app;
  final bool requireOnline;

  @override
  Widget build(BuildContext context) {
    final mode = _modeFor(app, requireOnline: requireOnline);
    if (mode == _AccessModeState.full) return const SizedBox.shrink();

    final lang = context.appLanguage;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOfflineMode = mode != _AccessModeState.guestOnly;
    final label = isOfflineMode
        ? _copy(lang, en: 'Offline', hi: 'ऑफ़लाइन', ne: 'अफलाइन')
        : _copy(lang, en: 'Sign in', hi: 'साइन इन', ne: 'साइन इन');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOfflineMode
                ? Icons.cloud_off_rounded
                : Icons.lock_outline_rounded,
            size: 11,
            color: AtmaColors.muted(context),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AtmaColors.muted(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen scaffold displayed when a restricted page is opened in
/// Offline Mode or Guest Mode.
class FeatureUnavailableScaffold extends StatelessWidget {
  const FeatureUnavailableScaffold({
    super.key,
    required this.app,
    required this.feature,
    this.onBack,
  });

  final AppController app;
  final RestrictedFeature feature;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final lang = context.appLanguage;
    return Scaffold(
      appBar: PageHeader(
        title: feature.titleFor(lang),
        logo: false,
        onBack:
            onBack ??
            () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                app.back();
              }
            },
      ),
      body: FeatureUnavailableView(app: app, feature: feature),
    );
  }
}

/// Reusable centered notification body for gated screens.
class FeatureUnavailableView extends StatelessWidget {
  const FeatureUnavailableView({
    super.key,
    required this.app,
    required this.feature,
  });

  final AppController app;
  final RestrictedFeature feature;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        final mode = _modeFor(app, requireOnline: feature.requiresOnline);
        final lang = context.appLanguage;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = AtmaColors.accent(context);
        final isChecking = app.connectivity.isChecking;

        final heading = switch (mode) {
          _AccessModeState.guestOnly => 'Sign In Required',
          _AccessModeState.offlineAndGuest => _copy(
            lang,
            en: 'Offline & Guest Mode',
            hi: 'ऑफ़लाइन व अतिथि मोड',
            ne: 'अफलाइन र अतिथि मोड',
          ),
          _AccessModeState.offlineOnly => _copy(
            lang,
            en: 'Unavailable Offline',
            hi: 'ऑफ़लाइन उपलब्ध नहीं',
            ne: 'अफलाइनमा उपलब्ध छैन',
          ),
          _AccessModeState.full => feature.titleFor(lang),
        };

        final badgeLabel = switch (mode) {
          _AccessModeState.offlineAndGuest => _copy(
            lang,
            en: 'Internet & Sign-in Required',
            hi: 'इंटरनेट व साइन-इन आवश्यक',
            ne: 'इन्टरनेट र साइन-इन आवश्यक',
          ),
          _AccessModeState.offlineOnly => _copy(
            lang,
            en: 'Offline Mode',
            hi: 'ऑफ़लाइन मोड',
            ne: 'अफलाइन मोड',
          ),
          _AccessModeState.guestOnly => _copy(
            lang,
            en: 'Guest Mode',
            hi: 'अतिथि मोड',
            ne: 'अतिथि मोड',
          ),
          _AccessModeState.full => '',
        };

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
                    ),
                    child: Icon(
                      mode == _AccessModeState.guestOnly
                          ? Icons.lock_outline_rounded
                          : Icons.cloud_off_rounded,
                      size: 32,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (badgeLabel.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AtmaText(
                    heading,
                    textAlign: TextAlign.center,
                    translate: mode == _AccessModeState.guestOnly,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    feature._unavailableMessage(lang, mode),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AtmaColors.muted(context),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (mode == _AccessModeState.offlineOnly ||
                      mode == _AccessModeState.offlineAndGuest) ...[
                    SizedBox(
                      width: double.infinity,
                      child: AtmaFilledButton.icon(
                        onPressed: isChecking
                            ? null
                            : () => app.connectivity.checkConnection(),
                        icon: isChecking
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          isChecking
                              ? _copy(
                                  lang,
                                  en: 'Checking connection…',
                                  hi: 'कनेक्शन जाँच रहा है…',
                                  ne: 'जडान जाँचिँदैछ…',
                                )
                              : _copy(
                                  lang,
                                  en: 'Retry Connection',
                                  hi: 'कनेक्शन पुनः जाँचें',
                                  ne: 'जडान पुनः जाँच्नुहोस्',
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (mode == _AccessModeState.guestOnly) ...[
                    SizedBox(
                      width: double.infinity,
                      child: AtmaFilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          AtmaPageRoute<void>(
                            builder: (_) => LoginScreen(
                              app: app,
                              isPushed: true,
                              preserveRoute: true,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const AtmaText('Sign In / Register'),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                        app.go(Destination.darshanam);
                      },
                      icon: const Icon(Icons.auto_stories_outlined, size: 18),
                      label: Text(
                        _copy(
                          lang,
                          en: 'Read Scriptures Offline',
                          hi: 'ऑफ़लाइन शास्त्र पढ़ें',
                          ne: 'अफलाइनमा शास्त्र पढ्नुहोस्',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Shows a calm modal bottom sheet notifying the user why a feature cannot be
/// opened in Offline Mode and/or Guest Mode, keeping them on Home or Reader.
Future<void> showFeatureUnavailableSheet({
  required BuildContext context,
  required AppController app,
  required RestrictedFeature feature,
}) {
  return showGlassBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => ListenableBuilder(
      listenable: Listenable.merge([app, app.auth, app.connectivity]),
      builder: (context, _) {
        final mode = _modeFor(app, requireOnline: feature.requiresOnline);
        final lang = context.appLanguage;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final accent = AtmaColors.accent(context);
        final isChecking = app.connectivity.isChecking;

        final badge = switch (mode) {
          _AccessModeState.offlineAndGuest => _copy(
            lang,
            en: 'Offline & Guest Mode',
            hi: 'ऑफ़लाइन व अतिथि मोड',
            ne: 'अफलाइन र अतिथि मोड',
          ),
          _AccessModeState.offlineOnly => _copy(
            lang,
            en: 'Offline Mode',
            hi: 'ऑफ़लाइन मोड',
            ne: 'अफलाइन मोड',
          ),
          _AccessModeState.guestOnly => _copy(
            lang,
            en: 'Guest Mode · Sign In Required',
            hi: 'अतिथि मोड · साइन-इन आवश्यक',
            ne: 'अतिथि मोड · साइन-इन आवश्यक',
          ),
          _AccessModeState.full => _copy(
            lang,
            en: 'Available Now',
            hi: 'अब उपलब्ध है',
            ne: 'अहिले उपलब्ध छ',
          ),
        };

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                      ),
                      child: Icon(feature.icon, size: 22, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.titleFor(lang),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            badge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close'),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  mode == _AccessModeState.full
                      ? _copy(
                          lang,
                          en: '${feature.titleFor(lang)} is now unlocked and ready.',
                          hi: '${feature.titleFor(lang)} अब उपलब्ध और तैयार है।',
                          ne: '${feature.titleFor(lang)} अब खुला र तयार छ।',
                        )
                      : feature._unavailableMessage(lang, mode),
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AtmaColors.muted(context),
                  ),
                ),
                const SizedBox(height: 18),
                if (mode == _AccessModeState.offlineOnly ||
                    mode == _AccessModeState.offlineAndGuest) ...[
                  AtmaFilledButton.icon(
                    onPressed: isChecking
                        ? null
                        : () async {
                            final online = await app.connectivity
                                .checkConnection();
                            if (online &&
                                sheetContext.mounted &&
                                app.auth.isAuthenticated) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                    icon: isChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      isChecking
                          ? _copy(
                              lang,
                              en: 'Checking connection…',
                              hi: 'कनेक्शन जाँच रहा है…',
                              ne: 'जडान जाँचिँदैछ…',
                            )
                          : _copy(
                              lang,
                              en: 'Retry Connection',
                              hi: 'कनेक्शन पुनः जाँचें',
                              ne: 'जडान पुनः जाँच्नुहोस्',
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (mode == _AccessModeState.guestOnly) ...[
                  AtmaFilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        AtmaPageRoute<void>(
                          builder: (_) => LoginScreen(
                            app: app,
                            isPushed: true,
                            preserveRoute: true,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const AtmaText('Sign In / Register'),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          app.go(Destination.darshanam);
                        },
                        icon: const Icon(Icons.auto_stories_outlined, size: 17),
                        label: Text(
                          _copy(
                            lang,
                            en: 'Read Scriptures',
                            hi: 'शास्त्र पढ़ें',
                            ne: 'शास्त्र पढ्नुहोस्',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(
                          _copy(
                            lang,
                            en: 'Stay Here',
                            hi: 'यहीं रहें',
                            ne: 'यहीँ बस्नुहोस्',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
