import '../app_localizations.dart';
import '../content_catalog.dart';
import 'quiz_bank.dart';
import 'quiz_copy.dart';

/// Four fields only: question, selected answer/status, correct answer, reference.
String? quizAiPrompt(
  String? routeId,
  AppLanguage language, {
  ContentCatalog? catalog,
}) {
  if (routeId == null || !routeId.startsWith('quiz:')) return null;
  final parts = routeId.split(':');
  if (parts.length != 3) return null;
  final question = QuizBank.byId[parts[1]];
  final selected = int.tryParse(parts[2]);
  if (question == null || selected == null || selected < 0 || selected > 3) {
    return null;
  }
  final text = question.textFor(language);
  String copy(String value) => quizCopy(language, value);
  final scripture =
      catalog?.scripture(question.scriptureId).titleFor(language) ??
      question.scriptureId;
  return '${copy('Question')}: ${text.question}\n'
      '${copy('Your answer')} (${copy(selected == 0 ? 'Correct' : 'Wrong')}): ${text.options[selected]}\n'
      '${copy('Correct answer')}: ${text.options[0]}\n'
      '${copy('Reference')}: $scripture · ${question.locationFor(language)}';
}
