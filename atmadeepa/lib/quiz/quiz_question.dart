import '../app_localizations.dart';

/// Original study questions. References follow the cited text's enumeration;
/// prose works use named sections rather than invented shloka numbers.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.scriptureId,
    required this.location,
    required this.english,
    required this.hindi,
    required this.nepali,
  });

  final String id, scriptureId, location;
  final QuizText english, hindi, nepali;

  String locationFor(AppLanguage language) {
    if (language == AppLanguage.english) return location;
    return const {
          'Sadhana-chatushtaya: viveka': 'साधनचतुष्टय: विवेक',
          'Sadhana-chatushtaya: vairagya': 'साधनचतुष्टय: वैराग्य',
          'Shama-adi-shatka-sampatti: uparama': 'शमादिषट्कसम्पत्ति: उपरम',
          'Atma-viveka': 'आत्मविवेक',
          'Sthula-sharira': 'स्थूलशरीर',
          'Sukshma-sharira': 'सूक्ष्मशरीर',
          'Karana-sharira': 'कारणशरीर',
          'Avastha-traya: sushupti': 'अवस्थात्रय: सुषुप्ति',
        }[location] ??
        location;
  }

  QuizText textFor(AppLanguage language) => switch (language) {
    AppLanguage.english => english,
    AppLanguage.hindi => hindi,
    AppLanguage.nepali => nepali,
  };
}

class QuizText {
  const QuizText(this.question, this.options, this.explanation);
  final String question;

  /// Index zero is the authored answer. Presentation order is shuffled daily.
  final List<String> options;
  final String explanation;

  factory QuizText.fromFields(List<String> fields) {
    if (fields.length != 6 || fields.any((v) => v.trim().isEmpty)) {
      throw FormatException(
        'A quiz translation must have six non-empty fields.',
      );
    }
    return QuizText(
      fields[0],
      List.unmodifiable(fields.sublist(1, 5)),
      fields[5],
    );
  }
}
