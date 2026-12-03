import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum SadhanaMusicCategory {
  classicalIndian('Classical Indian', 'classical_indian'),
  modernAmbient('Modern ambient', 'modern_ambient'),
  modernInstrumental('Modern piano & strings', 'modern_instrumental');

  const SadhanaMusicCategory(this.label, this.folder);
  final String label;
  final String folder;
}

enum SadhanaMusicTrack {
  raagBhairav(
    'raag_bhairav',
    'Raag Bhairav',
    'Slow morning Rudra Veena alap for stillness',
    180,
    'Raag Bhairav',
    'Madhuvanti Pal',
    'https://www.youtube.com/watch?v=lOWlToiC2QA',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  bansuriPeace(
    'bansuri_peace',
    'Bansuri flute',
    'Gentle bamboo flute melody for quiet breathing',
    180,
    'Free Flute Background Music (Bansuri)',
    'Hits Nepal',
    'https://www.youtube.com/watch?v=5TStK8S_zFQ',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  sitarJaijaiwanti(
    'sitar_jaijaiwanti',
    'Raag Jaijaiwanti sitar',
    'Contemplative classical sitar recital',
    180,
    'Raag Jaijaiwanti (Sitar Recital)',
    'Ustad Ashraf Sharif Khan / Classic Instrumentals',
    'https://www.youtube.com/watch?v=vzXYv3TpcyA',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  santoorBairagi(
    'santoor_bairagi',
    'Raag Bairagi santoor',
    'Shimmering Himalayan santoor raga',
    180,
    'Raag Bairagi on Santoor',
    'Ninad Daithankar (Raaggiri)',
    'https://www.youtube.com/watch?v=2DKEQxhTLfk',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  raagBhoopali(
    'raag_bhoopali',
    'Raag Bhoopali veena',
    'Serene pentatonic raga on Rudra Veena',
    180,
    'Raag Bhoopali',
    'Madhuvanti Pal',
    'https://www.youtube.com/watch?v=MMraLrmKz1g',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  tanpuraDrone(
    'tanpura_drone',
    'Tanpura drone',
    'Steady acoustic C-scale tanpura resonance',
    120,
    'C Scale Tanpura Drone',
    'Priyanka Bhattacharjee',
    'https://www.youtube.com/watch?v=OIYoGETRLeE',
    category: SadhanaMusicCategory.classicalIndian,
    license: 'CC BY 3.0',
    licenseUrl: ccBy3Url,
  ),
  tibetanBowls(
    'tibetan_bowls',
    'Tibetan bowls',
    'Resonant singing bowls for deep meditation',
    180,
    'Tibetan Bowls Meditation',
    'Liborio Conti',
    'https://www.youtube.com/watch?v=Y-TJ9USyqi4',
    category: SadhanaMusicCategory.modernAmbient,
    license: 'Free Commercial License',
    licenseUrl: freeCommercialUrl,
  ),
  ambient432Hz(
    'ambient_432hz',
    '432 Hz stillness',
    'Warm modern ambient pads for deep calm',
    180,
    'Relaxing Music 432 Hz',
    'Liborio Conti',
    'https://www.youtube.com/watch?v=8Xw5f8CuQ5c',
    category: SadhanaMusicCategory.modernAmbient,
    license: 'Free Commercial License',
    licenseUrl: freeCommercialUrl,
  ),
  tranquilReflections(
    'tranquil_reflections',
    'Tranquil reflections',
    'Delicate piano and ethereal ambient layers',
    180,
    'Tranquil Reflections',
    'Liborio Conti',
    'https://www.youtube.com/watch?v=ltL4gf3faqM',
    category: SadhanaMusicCategory.modernAmbient,
    license: 'Free Commercial License',
    licenseUrl: freeCommercialUrl,
  ),
  solace(
    'solace',
    'Solace piano',
    'Calm piano, strings and glass marimba',
    180,
    'Solace',
    'Scott Buckley',
    'https://www.youtube.com/watch?v=nTtln5hekqw',
    category: SadhanaMusicCategory.modernInstrumental,
    license: 'CC BY 4.0',
    licenseUrl: ccBy4Url,
  ),
  moonlight(
    'moonlight',
    'Moonlight strings',
    'Peaceful neoclassical piano and warm strings',
    180,
    'Moonlight',
    'Scott Buckley',
    'https://www.youtube.com/watch?v=mHrZcb_mfWo',
    category: SadhanaMusicCategory.modernInstrumental,
    license: 'CC BY 4.0',
    licenseUrl: ccBy4Url,
  ),
  searchOfSolitude(
    'search_of_solitude',
    'In search of solitude',
    'Spacious modern instrumental for quiet inquiry',
    180,
    'In Search Of Solitude',
    'Scott Buckley',
    'https://www.youtube.com/watch?v=XifoyWDCzB0',
    category: SadhanaMusicCategory.modernInstrumental,
    license: 'CC BY 4.0',
    licenseUrl: ccBy4Url,
  );

  const SadhanaMusicTrack(
    this.id,
    this.title,
    this.description,
    this.seconds,
    this.originalTitle,
    this.artist,
    this.source, {
    required this.category,
    required this.license,
    required this.licenseUrl,
  });
  final String id;
  final String title;
  final String description;
  final int seconds;
  final String originalTitle;
  final String artist;
  final String source;
  final SadhanaMusicCategory category;
  final String license;
  final String licenseUrl;
  bool get indianClassical => category == SadhanaMusicCategory.classicalIndian;
  String get asset => 'audio/sadhana/music/${category.folder}/$id.mp3';
  static const ccBy4Url = 'https://creativecommons.org/licenses/by/4.0/';
  static const ccBy3Url = 'https://creativecommons.org/licenses/by/3.0/';
  static const freeCommercialUrl = 'https://www.no-copyright-music.com/';
  static const cc0Url = 'https://creativecommons.org/publicdomain/zero/1.0/';

  static const defaultTrack = raagBhairav;

  static SadhanaMusicTrack fromId(Object? id) =>
      values.where((track) => track.id == id).firstOrNull ??
      switch (id) {
        'veena' || 'dikshitar' => raagBhairav,
        'tanpura' || 'acoustic_tanpura' => tanpuraDrone,
        'morning' || 'healing_flute' || 'nu_flute' => bansuriPeace,
        'himalayan_atmosphere' => tibetanBowls,
        'meditation_impromptu' => ambient432Hz,
        'first_light' || 'quiet_piano' => solace,
        'harp' || 'evening_harp' => moonlight,
        'calmant' => tranquilReflections,
        _ => defaultTrack,
      };
}

abstract final class SadhanaBellRecording {
  static const asset = 'audio/sadhana/meditation_bell.mp3';
  static const title = 'Gong, sweet';
  static const artist = 'Joseph SARDIN / BigSoundBank';
  static const source = 'https://bigsoundbank.com/gong-sweet-s1482.html';
}

class SadhanaSoundSettings {
  const SadhanaSoundSettings({
    this.track = SadhanaMusicTrack.defaultTrack,
    this.music = true,
    this.bells = true,
    this.volume = .65,
  });
  final SadhanaMusicTrack track;
  final bool music;
  final bool bells;
  final double volume;

  bool get isDefault =>
      track == SadhanaMusicTrack.defaultTrack && music && bells && volume == .65;

  Map<String, Object> toJson() => {
    'track': track.id,
    'music': music,
    'bells': bells,
    'volume': volume,
  };
  factory SadhanaSoundSettings.fromJson(Map<String, dynamic> json) =>
      SadhanaSoundSettings(
        track: SadhanaMusicTrack.fromId(json['track']),
        music: json['music'] is bool ? json['music'] as bool : true,
        bells: json['bells'] is bool ? json['bells'] as bool : true,
        volume: json['volume'] is num
            ? (json['volume'] as num).toDouble().clamp(0, 1)
            : .65,
      );
}

/// Device-local sound preferences. A failed write never interrupts a sitting.
class SadhanaSoundStore {
  SadhanaSoundStore([this._injectedPreferences]);
  final SharedPreferencesAsync? _injectedPreferences;
  late final SharedPreferencesAsync _preferences =
      _injectedPreferences ?? SharedPreferencesAsync();
  Future<void> _pending = Future.value();
  static const _key = 'sadhana.sound.v2';
  Future<SadhanaSoundSettings> load() async {
    try {
      final value = await _preferences.getString(_key);
      if (value != null) {
        return SadhanaSoundSettings.fromJson(
          jsonDecode(value) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      /* Use gentle defaults if the local store is unavailable. */
    }
    return const SadhanaSoundSettings();
  }

  Future<void> save(SadhanaSoundSettings settings) {
    _pending = _pending.then((_) async {
      try {
        await _preferences.setString(_key, jsonEncode(settings.toJson()));
      } catch (_) {
        /* Playback remains available. */
      }
    });
    return _pending;
  }
}
