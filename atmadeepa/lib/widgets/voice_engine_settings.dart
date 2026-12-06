import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../app_theme.dart';
import '../services/sanskrit_speech_service.dart';
import '../ui_components.dart';

/// Shared Voice Engine, Reciter, Vāgdhenu Voice, and Pace controls
/// used in both [SettingsScreen] and [ProfileScreen].
class VoiceEngineSettingsPanel extends StatelessWidget {
  const VoiceEngineSettingsPanel({
    super.key,
    required this.app,
    this.compact = false,
  });

  final AppController app;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sectionStyle = compact
        ? theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.titleMedium;
    final subtitleStyle = compact
        ? theme.textTheme.bodySmall?.copyWith(color: AtmaColors.muted(context))
        : const TextStyle(fontSize: 12);
    final tileRadius = compact ? 12.0 : 13.0;
    final chipSpacing = compact ? 7.0 : 8.0;
    final chipRunSpacing = compact ? 5.0 : 6.0;

    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final engine in const [
            (
              SanskritSpeechService.engineDevice,
              'Offline recitation using an installed device voice.',
              Icons.phone_android_rounded,
            ),
            (
              SanskritSpeechService.engineAi,
              'Generated recitation with a Sanskrit Acharya reciter.',
              Icons.auto_awesome_outlined,
            ),
            (
              SanskritSpeechService.engineVagdhenu,
              'Meter-aware Sanskrit chant synthesis (Vāgdhenu).',
              Icons.graphic_eq_rounded,
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  key: ValueKey('voice_engine_${engine.$1}'),
                  dense: true,
                  tileColor: SanskritSpeechService.isEngineSelected(
                        app.speechEngine,
                        engine.$1,
                      )
                      ? AtmaColors.tint(context)
                      : AtmaColors.subtleSurface(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tileRadius),
                  ),
                  leading: Icon(engine.$3, size: compact ? 19 : 24),
                  title: AtmaText(
                    engine.$1,
                    style: compact
                        ? theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          )
                        : null,
                  ),
                  subtitle: AtmaText(engine.$2, style: subtitleStyle),
                  trailing: Icon(
                    SanskritSpeechService.isEngineSelected(
                          app.speechEngine,
                          engine.$1,
                        )
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: compact ? theme.colorScheme.primary : null,
                    size: compact ? 19 : 24,
                  ),
                  onTap: () {
                    app.speechEngine = engine.$1;
                    app.changed();
                  },
                ),
              ),
            ),
          if (app.isAiVoiceSelected) ...[
            SizedBox(height: compact ? 8 : 12),
            AtmaText('Sanskrit Reciter', style: sectionStyle),
            SizedBox(height: compact ? 6 : 8),
            Wrap(
              spacing: chipSpacing,
              runSpacing: chipRunSpacing,
              children: [
                for (final reciter in SanskritReciterVoice.all)
                  ChoiceChip(
                    label: AtmaText(reciter.label, translate: false),
                    selected:
                        SanskritReciterVoice.normalizeId(app.speechVoice) ==
                        reciter.id,
                    onSelected: (_) {
                      app.speechVoice = reciter.id;
                      app.changed();
                    },
                  ),
              ],
            ),
            SizedBox(height: compact ? 5 : 6),
            AtmaText(
              SanskritReciterVoice.byId(app.speechVoice).subtitle,
              translate: false,
              style: TextStyle(fontSize: 12, color: AtmaColors.muted(context)),
            ),
          ],
          if (app.isVagdhenuSelected) ...[
            SizedBox(height: compact ? 8 : 12),
            AtmaText('Vāgdhenu Voice', style: sectionStyle),
            SizedBox(height: compact ? 6 : 8),
            Wrap(
              spacing: chipSpacing,
              runSpacing: chipRunSpacing,
              children: [
                for (final voice in VagdhenuVoice.all)
                  ChoiceChip(
                    label: AtmaText(voice.label, translate: false),
                    selected:
                        VagdhenuVoice.normalizeId(app.vagdhenuVoice) ==
                        voice.id,
                    onSelected: (_) {
                      app.vagdhenuVoice = voice.id;
                      app.changed();
                    },
                  ),
              ],
            ),
            SizedBox(height: compact ? 5 : 6),
            AtmaText(
              VagdhenuVoice.byId(app.vagdhenuVoice).subtitle,
              translate: false,
              style: TextStyle(fontSize: 12, color: AtmaColors.muted(context)),
            ),
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const ValueKey('vagdhenu_online_atmadeep_checkbox'),
                dense: compact,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: AtmaText(
                  SanskritSpeechService.sourceOnlineAtmadeep,
                  translate: false,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: AtmaText(
                  'Stream pre-generated Shloka Vaani .ogg directly from cloud storage without downloading onto phone.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AtmaColors.muted(context),
                  ),
                ),
                value: app.useOnlineAtmadeepAudio,
                onChanged: (value) {
                  app.useOnlineAtmadeepAudio = value ?? false;
                  app.changed();
                },
              ),
            ),
            if (app.showDeveloperSettings) ...[
              const SizedBox(height: 6),
              AtmaText(
                app.useOnlineAtmadeepAudio
                    ? 'Active source: ${SanskritSpeechService.sourceOnlineAtmadeep} (Cloud .ogg · Streamed) · Configure in Developer Options & AI.'
                    : 'Active host: ${app.effectiveVagdhenuBaseUrl} · Configure hosts in Developer Options & AI.',
                translate: false,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AtmaColors.muted(context),
                ),
              ),
            ],
          ],
          SizedBox(height: compact ? 10 : 14),
          AtmaText('Chanting Pace', style: sectionStyle),
          SizedBox(height: compact ? 6 : 8),
          Wrap(
            spacing: chipSpacing,
            runSpacing: chipRunSpacing,
            children: [
              for (final pace in const ['Slow', 'Balanced', 'Quick'])
                ChoiceChip(
                  label: AtmaText(pace == 'Quick' ? 'Quick (Default)' : pace),
                  selected: app.pace == pace,
                  onSelected: (_) {
                    app.pace = pace;
                    app.changed();
                  },
                ),
            ],
          ),
          SizedBox(height: compact ? 8 : 12),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              key: const ValueKey('tanpura_background_switch'),
              dense: compact,
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.music_note_rounded, size: compact ? 20 : 22),
              title: AtmaText(
                'Tanpura Background',
                style: compact
                    ? theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      )
                    : null,
              ),
              subtitle: AtmaText(
                'Play tanpura drone during AI chanting.',
                style: subtitleStyle,
              ),
              value: app.tanpuraEnabled,
              onChanged: (value) {
                app.tanpuraEnabled = value;
                app.changed();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom panel slider for TTS settings opened from the verse reader menu,
/// matching the glass bottom sheet pattern used by [NotificationInboxPopup].
class TtsSettingsBottomSheet extends StatelessWidget {
  const TtsSettingsBottomSheet({super.key, required this.app});

  final AppController app;

  static Future<void> show(BuildContext context, {required AppController app}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .48),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      builder: (_) => TtsSettingsBottomSheet(app: app),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glassTint = isDark
        ? AtmaColors.elevatedDark
        : AtmaColors.elevatedLight;

    return AtmaGlass(
      key: const ValueKey('tts_settings_bottom_sheet'),
      radius: 28,
      dense: true,
      includeGradient: false,
      tint: glassTint,
      fillOpacity: 1.0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 10),
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: .55,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: AtmaText(
                      'Chant Setting',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('tts_settings_sheet_close'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Flexible(
                child: SingleChildScrollView(
                  child: VoiceEngineSettingsPanel(app: app, compact: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
