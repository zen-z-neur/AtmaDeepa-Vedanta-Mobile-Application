# Sadhana audio credits

The sound picker shows the recording title, creator, license and source link.
All six options are stored locally for offline playback.

| App asset | Recording and credit | License |
| --- | --- | --- |
| `music/veena.mp3` | [Raga Kiravani](https://commons.wikimedia.org/wiki/File:Kiravani-L_Ramakrishnan.ogg), L. Ramakrishnan on veena. Recorded by Lars Nesbakken in 2004. The public-domain archive copy supplies the audio. | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `music/dikshitar.mp3` | [Shri Nilotpala Nayike](https://archive.org/details/shrInilotpalanayike), composed by Muthuswami Dikshitar and performed on veena by L. Ramakrishnan at Naada Inbam, Chennai. | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `music/tanpura.mp3` | Swar Sangam tanpura plucks by luckylittleraven. Original recordings: [Pa](https://freesound.org/people/luckylittleraven/sounds/416598/), [Sa](https://freesound.org/people/luckylittleraven/sounds/416605/) and [low Sa](https://freesound.org/people/luckylittleraven/sounds/416597/). | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `music/first_light.mp3` | [First Light Particles](https://opengameart.org/node/182244), Yoiyami. | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `music/morning.mp3` | [Morning](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN2300003), Kevin MacLeod (incompetech.com). | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `music/harp.mp3` | [Canon in D for Autoharp](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN2000016), Kevin MacLeod (incompetech.com). | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `meditation_bell.mp3` | [Gong, sweet](https://bigsoundbank.com/gong-sweet-s1482.html), Joseph SARDIN / BigSoundBank. | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |

The veena tracks are recent performances of traditional Carnatic music.
The tanpura option is a Pa–Sa–Sa–low Sa sequence assembled from three real
Swar Sangam string recordings. The public sample files are pinned to the
credited `SimardeepSG/tabla_app` repository revision in `music/sources.json`.

Music edits include excerpting, filtering low rumble, softening the upper
midrange, and matching loudness. The recorded plucks are arranged and
mixed to a lower level. The app blends four seconds of audio at loop
boundaries and blends track changes over 1.2 seconds.

The meditation bell is one soft strike of a small hanging gong with 8.2
seconds of decay. The asset has a gentler attack level and a short tail fade.

Run `python tool/prepare_sadhana_music.py` with NumPy and imageio-ffmpeg to
rebuild the assets. `music/sources.json` and `bell_source.json` contain download
URLs, edits, durations and hashes.
