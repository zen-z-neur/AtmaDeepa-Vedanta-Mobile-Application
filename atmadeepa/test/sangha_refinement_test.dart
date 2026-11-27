import 'package:atmadeepa/sangha/sangha_models.dart';
import 'package:atmadeepa/sangha/sangha_service.dart';
import 'package:atmadeepa/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/backend_fakes.dart';
import 'helpers/sangha_fake.dart';

import 'helpers/sangha_refinement_journey.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'word search preserves Devanagari marks and separates verse addresses',
    () {
      expect(sanghaSearchTokens('गीता ज्ञान 2.47 GITA gita'), [
        'गीता',
        'ज्ञान',
        '2',
        '47',
        'gita',
      ]);
      expect(validateSanghaProfileName("Ananya O'Connor"), isNull);
      expect(validateSanghaProfileName('明慧'), isNull);
      expect(validateSanghaProfileName('hello@private.example'), isNotNull);
    },
  );
  registerSanghaRefinementJourney();
  test(
    'Sangha identity always follows profile edits and survives list changes',
    () async {
      final identity = TestIdentity();
      await identity.signUp('name@example.com', 'password', 'Ananya Sharma');
      final auth = AuthService(identity: identity);
      final repo = TestSanghaRepository();
      final service = SanghaService(auth, repo)..start();
      await Future<void>.delayed(Duration.zero);
      await service.ensureMemberReady();
      await service.changeList('joined', 'gita', true);
      expect(service.member!.usesProfileName, isTrue);
      await auth.updateProfile(displayName: 'Ananya Rai');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(service.member!.nickname, 'Ananya Rai');
      expect(repo.profiles[service.uid]!.nickname, 'Ananya Rai');
      await auth.updateProfile(displayName: 'Ananya Sharma');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(service.member!.nickname, 'Ananya Sharma');
      expect(service.member!.usesProfileName, isTrue);
      service.dispose();
      auth.dispose();
      await repo.close();
    },
  );
}
