# Sadhana sanctuary refinement

Updated 22 November 2026.

## Experience

The editorial directory and scripture introduction lead to an illustrated
preparation page, three readable inquiry stages, an optional meditation timer,
and a deliberate closing. Ordinary Continue/Previous controls replace the earlier
long-press, veil slider and forced breathing gestures. The library contains
35 practices, including five contemporary Vedanta applications added in this work:

| Practice | Canonical in-app anchor |
| --- | --- |
| The Listener in the City | Kena Upanishad 1.1 (`kena_1_1`) |
| One Quiet Interval | Bhagavad Gita 6.19 (`gita_6_19`) |
| Knowing in the Ordinary | Aitareya Upanishad 3.3 (`aitareya_3_3`) |
| An Offering in Ordinary Work | Bhagavad Gita 9.27 (`gita_9_27`) |
| Before You Reach for the Phone | Bhagavad Gita 2.14 (`gita_2_14`) |

These are contemporary applications, not claims that the exact modern routines
are historical rituals. Each has distinct guidance and translations in EN/HI/NE.
Existing practice IDs, completion history, Reader links and reflections remain.

## Preparing and sitting

- Comfortable cross-legged sitting on a cushion, or a chair with feet on the floor.
- Naturally upright back, relaxed shoulders, right hand over the left in the lap,
  palms up. The original illustration explicitly shows this hand placement.
- Natural breathing and gently closing the eyes when comfortable. No fasting or
  empty-stomach condition; no breath holds or mandatory lotus posture.
- Start meditation begins a separate five-second settling countdown. The bell is
  preloaded silently during preparation, rings at its end, and the full selected
  meditation duration begins then. The countdown itself does not consume it.
- Cancel, reset, exit, loss of access or backgrounding cancel pending preparation.
  Pause/resume during an actual sitting does not repeat the starting bell.
- A short closing bell and a gentle eye-opening reminder mark timer completion.
  Completion remains the seeker's deliberate action, never a timer side effect.
- Duration choices: 3, 5, 7, 10 minutes and the practice's original duration.
  A posture reminder can be reopened from the timer before starting.

The general comfortable cross-legged/chair guidance was checked against
[Art of Living's posture guide](https://www.artofliving.org/au-en/yoga/yoga-faqs/meditative-yoga-postures).
Right-over-left hand placement follows the user's requested illustration.

## Visuals

The Home practice card uses the same dark material in Light and Dark mode.
The library, introduction and guided reading follow the app theme. Tapping
Start meditation switches the countdown, timer and closing to the midnight
palette in either theme. The clock, sphere and main action share a center line,
with matching touch targets for Previous and Reset. Larger step titles and a
small diya distinguish the reading pages. Guided pages enter with a short
directional fade, and reduced motion skips the transition.

The ivory and midnight landscapes, distant ridgelines and restrained gold
accents remain. Reading and closing stages contain no sphere. Only the timer
has the luminous sphere, with continuously moving highlights and a 24-second
cycle through blue, violet, rose, gold and turquoise. Its paint animation has an
isolated repaint boundary; text is not rebuilt on each frame. Reduced motion and
inactive sessions stop animation. The music sheet has an opaque surface for
clear reading. App fonts and shared primary-button colors remain consistent.

The posture asset was created with the built-in image generation tool, inspected,
and copied into `atmadeepa/assets/illustrations/sadhana_posture.png` with alpha
preserved. Its exact prompt is in `atmadeepa/assets/illustrations/README.md`.

## Music and meditation bell

The sound picker groups six offline tracks into Indian classical and quiet
instrumental options. L. Ramakrishnan's Kīravāṇi veena is the default, with
a second veena recording of a composition by Muthuswami Dikshitar and an
optional tanpura sequence arranged from recorded Swar Sangam plucks. The
instrumental section offers ambient piano, flute with classical guitar,
and harp. The picker includes performer and source credits, license
links, Silence, volume, and a separate bell toggle.

Music settings persist between sittings. Two players blend four seconds
of a track at each loop boundary and 1.2 seconds when changing tracks.
The bell is an 8.2-second excerpt of a softly struck hanging gong by
Joseph Sardin. Music and bell play from bundled recordings and pause
when the session is interrupted. See `atmadeepa/assets/audio/sadhana/README.md`
for the source recordings, licenses and edits.

## Verification

- Full `flutter analyze --no-pub`: no issues.
- 44 focused tests pass, including two optional visual capture cases.
- Tests cover all 35 catalog anchors, preparation, five-second timing,
  cancellation/background interruption, completion, six music choices,
  persistence, audio failures, loop overlap and rapid selection/teardown races.
- EN/HI/NE, Light/Dark, 360 x 780 at 200% text: preparation, reading, timer,
  closing and music picker show no overflow. Pixel comparison verifies that
  the sphere changes visible color; reduced motion/inactivity stop its ticker.
- Android emulator integration passes for all six MP3s, bell preloading/playback,
  switching, pause and cleanup in the earlier audio integration run.
  iOS runtime playback has not been verified on this Windows machine.
- Full repository suite: 453 passed, 6 skipped, 52 failed in other suites
  (including Acharya, reader, rewards, account and palette tests).
  There are zero Sadhana test failures in that run. See the saved full-suite log.
- Modified code is formatted. The repository-wide formatting check is read-only
  so it does not rewrite other ongoing changes.
- The normal Android application builds with `flutter build apk --debug --no-pub`.
  The APK is `atmadeepa/build/app/outputs/flutter-apk/app-debug.apk`.

Screenshots and logs: `atmadeepa/artifacts/sadhana_sanctuary/`.
Use `flutter test --no-pub test/sadhana_redesign_test.dart --dart-define=SADHANA_CAPTURE=true`
to refresh the visual captures.
