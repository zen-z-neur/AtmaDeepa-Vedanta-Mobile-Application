import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/sadhana_audio.dart';
import '../services/sadhana_music.dart';
import '../ui_components.dart';
import 'sadhana_atmosphere.dart';

class SadhanaSoundSheet extends StatefulWidget {
  const SadhanaSoundSheet({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.audio,
  });
  final SadhanaSoundSettings settings;
  final ValueChanged<SadhanaSoundSettings> onChanged;
  final SadhanaAudio audio;
  @override
  State<SadhanaSoundSheet> createState() => _SadhanaSoundSheetState();
}

class _SadhanaSoundSheetState extends State<SadhanaSoundSheet> {
  late SadhanaSoundSettings _value = widget.settings;

  void _change({
    SadhanaMusicTrack? track,
    bool? music,
    bool? bells,
    double? volume,
  }) {
    setState(
      () => _value = SadhanaSoundSettings(
        track: track ?? _value.track,
        music: music ?? _value.music,
        bells: bells ?? _value.bells,
        volume: volume ?? _value.volume,
      ),
    );
    widget.onChanged(_value);
  }

  Future<void> _source(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      /* Keep the credit and copyable URL accessible offline. */
    }
    if (mounted) {
      showDialog<void>(
        context: context,
        builder: (context) => SadhanaSanctuaryScope(
          child: AlertDialog(
            backgroundColor: SadhanaPalette.sheetSurface,
            title: const AtmaText('Music credits'),
            content: SelectableText(
              url,
              style: const TextStyle(color: SadhanaPalette.ink),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const AtmaText('Close'),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SadhanaSanctuaryScope(
    child: SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 12, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: AtmaText(
                      'The sound of stillness',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: SadhanaPalette.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Close'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: SadhanaPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('sadhana-sound-scroll'),
                physics: AtmaScrollPhysics.elastic,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: AtmaText(
                        'Choose a sound. Let it stay in the background.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: SadhanaPalette.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final category in SadhanaMusicCategory.values) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
                        child: Semantics(
                          header: true,
                          child: AtmaText(
                            category.label,
                            style: const TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                              color: SadhanaPalette.gold,
                            ),
                          ),
                        ),
                      ),
                      for (final track in SadhanaMusicTrack.values.where(
                        (track) => track.category == category,
                      ))
                        _choice(
                          track.title,
                          track.description,
                          'sadhana-music-${track.id}',
                          _value.music && _value.track == track,
                          () => _change(track: track, music: true),
                        ),
                    ],
                    const SizedBox(height: 6),
                    _choice(
                      'Silence',
                      'Only the bell, if you choose',
                      'sadhana-music-silence',
                      !_value.music,
                      () => _change(music: false),
                      silence: true,
                    ),
                    const Divider(
                      height: 28,
                      thickness: .6,
                      color: SadhanaPalette.hairline,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: AtmaText(
                              'Music volume',
                              style: TextStyle(
                                fontSize: 14,
                                color: SadhanaPalette.ink,
                              ),
                            ),
                          ),
                          Text(
                            context.localizeNumbers(
                              '${(_value.volume * 100).round()}%',
                            ),
                            style: const TextStyle(
                              color: SadhanaPalette.gold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: SadhanaPalette.gold,
                        thumbColor: SadhanaPalette.gold,
                        inactiveTrackColor: SadhanaPalette.hairline,
                      ),
                      child: Slider(
                        key: const ValueKey('sadhana-music-volume'),
                        value: _value.volume,
                        semanticFormatterCallback: (value) => context
                            .localizeNumbers('${(value * 100).round()}%'),
                        onChanged: _value.music
                            ? (value) => _change(volume: value)
                            : null,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      key: const ValueKey('sadhana-bell-switch'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      activeTrackColor: SadhanaPalette.amber,
                      title: const AtmaText(
                        'Meditation bell',
                        style: TextStyle(color: SadhanaPalette.ink),
                      ),
                      subtitle: const AtmaText(
                        'A gentle ring after settling, and at the end',
                        style: TextStyle(color: SadhanaPalette.muted),
                      ),
                      value: _value.bells,
                      onChanged: (value) => _change(bells: value),
                    ),
                    ListenableBuilder(
                      listenable: widget.audio,
                      builder: (context, _) => widget.audio.unavailable
                          ? const Padding(
                              padding: EdgeInsets.all(8),
                              child: AtmaText(
                                'Sound is unavailable. You can continue in silence.',
                                style: TextStyle(color: SadhanaPalette.muted),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: AtmaText(
                        'Available offline · gently looped',
                        style: TextStyle(
                          fontSize: 12,
                          color: SadhanaPalette.subtle,
                        ),
                      ),
                    ),
                    const Divider(
                      height: 28,
                      thickness: .6,
                      color: SadhanaPalette.hairline,
                    ),
                    ExpansionTile(
                      key: const ValueKey('sadhana-music-credits'),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                      iconColor: SadhanaPalette.gold,
                      collapsedIconColor: SadhanaPalette.muted,
                      title: const AtmaText(
                        'Music credits',
                        style: TextStyle(
                          fontSize: 13,
                          color: SadhanaPalette.muted,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                      ),
                      children: [
                        for (final track in SadhanaMusicTrack.values)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${track.originalTitle} — ${track.artist}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: SadhanaPalette.ink,
                              ),
                            ),
                            subtitle: Text(
                              track.license,
                              style: const TextStyle(
                                color: SadhanaPalette.muted,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.open_in_new_rounded,
                              size: 17,
                              color: SadhanaPalette.gold,
                            ),
                            onTap: () => _source(track.source),
                          ),
                        const AtmaText(
                          'Music excerpts are trimmed, softened and crossfaded for this practice.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: SadhanaPalette.muted,
                          ),
                        ),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () =>
                                  _source(SadhanaMusicTrack.ccBy4Url),
                              child: const Text('CC BY 4.0'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _source(SadhanaMusicTrack.ccBy3Url),
                              child: const Text('CC BY 3.0'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _source(SadhanaMusicTrack.freeCommercialUrl),
                              child: const Text('Free License'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _source(SadhanaMusicTrack.cc0Url),
                              child: const Text('CC0'),
                            ),
                          ],
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            '${SadhanaBellRecording.title} — ${SadhanaBellRecording.artist}',
                            style: TextStyle(
                              fontSize: 12,
                              color: SadhanaPalette.ink,
                            ),
                          ),
                          subtitle: const Text(
                            'CC0 · trimmed & softened',
                            style: TextStyle(color: SadhanaPalette.muted),
                          ),
                          onTap: () => _source(SadhanaBellRecording.source),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _choice(
    String title,
    String subtitle,
    String key,
    bool selected,
    VoidCallback choose, {
    bool silence = false,
  }) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: selected
            ? SadhanaPalette.gold.withValues(alpha: 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? SadhanaPalette.gold.withValues(alpha: 0.36)
              : Colors.transparent,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: ValueKey(key),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          leading: Icon(
            silence
                ? Icons.hearing_disabled_outlined
                : selected
                ? Icons.graphic_eq_rounded
                : Icons.music_note_outlined,
            size: 19,
            color: selected ? SadhanaPalette.gold : SadhanaPalette.subtle,
          ),
          title: AtmaText(
            title,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: SadhanaPalette.ink,
            ),
          ),
          subtitle: AtmaText(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              height: 1.45,
              color: SadhanaPalette.muted,
            ),
          ),
          trailing: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 20,
            color: selected ? SadhanaPalette.gold : SadhanaPalette.subtle,
          ),
          onTap: choose,
        ),
      ),
    ),
  );
}
