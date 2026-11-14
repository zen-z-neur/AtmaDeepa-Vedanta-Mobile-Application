import '../app_localizations.dart';

String quizCopy(AppLanguage language, String source) {
  final copy = _copy[source];
  if (copy == null || language == AppLanguage.english) return source;
  return language == AppLanguage.hindi ? copy.$1 : copy.$2;
}

const _copy = <String, (String, String)>{
  'Question': ('प्रश्न', 'प्रश्न'),
  'Wrong': ('गलत', 'गलत'),
  'Reference': ('सन्दर्भ', 'सन्दर्भ'),
  'Daily quiz': ('दैनिक प्रश्नोत्तरी', 'दैनिक प्रश्नोत्तरी'),
  '3 questions': ('३ प्रश्न', '३ प्रश्न'),
  'Start': ('शुरू करें', 'सुरु गर्नुहोस्'),
  'Resume': ('जारी रखें', 'जारी राख्नुहोस्'),
  'Completed': ('पूर्ण', 'पूरा भयो'),
  'Practice': ('अभ्यास', 'अभ्यास'),
  'Correct': ('सही', 'सही'),
  'Not quite': ('सही नहीं', 'मिलेन'),
  'Correct answer': ('सही उत्तर', 'सही उत्तर'),
  'Your answer': ('आपका उत्तर', 'तपाईंको उत्तर'),
  'Next': ('अगला', 'अर्को'),
  'Results': ('परिणाम', 'नतिजा'),
  'Ask AI why': ('AI से कारण पूछें', 'AI लाई कारण सोध्नुहोस्'),
  'Read source': ('मूल पाठ पढ़ें', 'मूल पाठ पढ्नुहोस्'),
  'Perfect': ('सभी सही', 'सबै सही'),
  'Quiz complete': ('प्रश्नोत्तरी पूर्ण', 'प्रश्नोत्तरी पूरा भयो'),
  'Dipas earned': ('दीप प्राप्त', 'दीप प्राप्त'),
  'Claim reward': ('दीप पुरस्कार प्राप्त करें', 'दीप पुरस्कार लिनुहोस्'),
  'Claim +15 Dipas': ('+१५ दीप प्राप्त करें', '+१५ दीप लिनुहोस्'),
  'Reward claimed': ('पुरस्कार प्राप्त', 'पुरस्कार लिइयो'),
  'Ready to claim': ('प्राप्त करने के लिए तैयार', 'लिन तयार'),
  'All 3 correct': ('तीनों उत्तर सही', 'तीनै उत्तर सही'),
  '15 Dipas for 3/3': ('३/३ पर १५ दीप', '३/३ मा १५ दीप'),
  'New questions tomorrow': ('नए प्रश्न कल', 'नयाँ प्रश्न भोलि'),
  'Review answers': ('उत्तर देखें', 'उत्तर हेर्नुहोस्'),
  'Done': ('पूर्ण करें', 'सकियो'),
  'A new day': ('नया दिन', 'नयाँ दिन'),
  "Open today's quiz": (
    'आज की प्रश्नोत्तरी खोलें',
    'आजको प्रश्नोत्तरी खोल्नुहोस्',
  ),
  'Sign in to earn Dipas': (
    'दीप पाने के लिए साइन इन करें',
    'दीप पाउन साइन इन गर्नुहोस्',
  ),
  'Could not open source': ('मूल पाठ नहीं खुला', 'मूल पाठ खोल्न सकिएन'),
};
