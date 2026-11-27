"""Download licensed recordings and prepare quiet offline meditation excerpts.

Run with: python tool/prepare_sadhana_music.py
Dependencies: numpy, imageio-ffmpeg. Original downloads remain in the OS temp
cache, not the app bundle. Sources, licenses, modifications and checksums are
written beside the bundled audio. Playback supplies overlapping crossfades.
"""
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio/sadhana/music'
CACHE = Path(tempfile.gettempdir()) / 'atmadeepa-sadhana-music-v3'
OUT.mkdir(parents=True, exist_ok=True)
CACHE.mkdir(parents=True, exist_ok=True)
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
CC = 'https://creativecommons.org/licenses/by/4.0/'
CC0 = 'https://creativecommons.org/publicdomain/zero/1.0/'


def kevin(key, title, filename, isrc, start, duration):
    return dict(id=key, title=title, artist='Kevin MacLeod',
        source='https://incompetech.com/music/royalty-free/index.html?isrc='+isrc,
        download='https://incompetech.com/music/royalty-free/mp3-royaltyfree/'
                 + urllib.parse.quote(filename),
        license='CC BY 4.0', licenseUrl=CC, start=start, seconds=duration)


def open_game_art(key, title, artist, page, filename, start, duration):
    return dict(id=key, title=title, artist=artist,
        source='https://opengameart.org/' + page,
        download='https://opengameart.org/sites/default/files/' + urllib.parse.quote(filename),
        license='CC0', licenseUrl=CC0, start=start, seconds=duration)


TRACKS = [
    dict(id='veena', title='Raga Kiravani', artist='L. Ramakrishnan',
        source='https://commons.wikimedia.org/wiki/File:Kiravani-L_Ramakrishnan.ogg',
        download='https://archive.org/download/LR_kIravANI/kiravani_vbr.mp3',
        license='CC0', licenseUrl=CC0, start=3, seconds=176),
    dict(id='dikshitar', title='Shri Nilotpala Nayike',
        artist='L. Ramakrishnan (veena); Muthuswami Dikshitar (composer)',
        source='https://archive.org/details/shrInilotpalanayike',
        download='https://archive.org/download/shrInilotpalanayike/3AudioTrack.mp3',
        license='CC0', licenseUrl=CC0, start=14, seconds=134),
    open_game_art('first_light', 'First Light Particles', 'Yoiyami',
        'node/182244', 'first_light_particles_0.wav', 2, 116),
    kevin('morning', 'Morning', 'Morning.mp3', 'USUAN2300003', 2, 144),
    kevin('harp', 'Canon in D for Autoharp', 'Canon in D for Autoharp.mp3',
        'USUAN2000016', 3, 112),
]

TANPURA_MIRROR = ('https://raw.githubusercontent.com/SimardeepSG/tabla_app/'
    '87c60e89720d932c600699c1fea6fd387e5757eb/assets/samples/tanpura/')
TANPURA_SOURCES = {
    'pa': 416598,
    'sa': 416605,
    'sa_low': 416597,
}


def prepare_tanpura():
    """An original pluck sequence assembled from one recorded Swar Sangam."""
    sounds = {}
    for key in TANPURA_SOURCES:
        cached = CACHE / (key + '.mp3')
        if not cached.exists():
            cached.write_bytes(urllib.request.urlopen(
                TANPURA_MIRROR + key + '.mp3', timeout=60).read())
        raw = subprocess.check_output([FFMPEG, '-v', 'error', '-i', str(cached),
            '-t', '7.2', '-af', 'highpass=f=52,lowpass=f=4200,afade=t=out:st=5:d=2.2',
            '-ac', '2', '-ar', '44100', '-f', 'f32le', '-'])
        sample = np.frombuffer(raw, dtype='<f4').reshape(-1, 2)
        active = np.flatnonzero(np.max(np.abs(sample), axis=1) > .009)
        if not active.size:
            raise ValueError('Tanpura sample has no audible onset: ' + key)
        sample = sample[max(0, int(active[0]) - 220):].copy()
        sample *= .2 / np.max(np.abs(sample))
        sounds[key] = sample
    seconds = 60
    lead_in = 8 * 44100
    track = np.zeros((seconds * 44100 + lead_in + 8 * 44100, 2), dtype='<f4')
    for cycle in range(9):
        for offset, key, gain in [(0, 'pa', .72), (1.75, 'sa', .62),
                (3.5, 'sa', .53), (5.25, 'sa_low', .70)]:
            start = round((8 * cycle + offset) * 44100)
            sample = sounds[key][:len(track) - start]
            track[start:start + len(sample)] += sample * gain
    output = OUT / 'tanpura.mp3'
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-f', 'f32le', '-ar', '44100',
        '-ac', '2', '-i', '-', '-af', 'loudnorm=I=-28:TP=-8:LRA=7',
        '-ar', '44100', '-c:a', 'libmp3lame', '-b:a', '128k', str(output)],
        input=track[lead_in:lead_in + seconds * 44100].tobytes(), check=True)
    return dict(id='tanpura', title='Swar Sangam tanpura plucks',
        artist='luckylittleraven',
        source='https://freesound.org/people/luckylittleraven/sounds/416605/',
        recordings=[dict(
            source=f'https://freesound.org/people/luckylittleraven/sounds/{number}/',
            download=TANPURA_MIRROR + key + '.mp3',
            sha256=hashlib.sha256((CACHE / (key + '.mp3')).read_bytes()).hexdigest(),
        ) for key, number in TANPURA_SOURCES.items()],
        license='CC0', licenseUrl=CC0, seconds=seconds, asset=output.name,
        assetSha256=hashlib.sha256(output.read_bytes()).hexdigest(),
        modifications='Acoustic Pa-Sa-Sa-low Sa plucks arranged into a slow cycle, softened with EQ and normalized to -28 LUFS.')


def prepare(track):
    original = CACHE / (track['id'] + '.mp3')
    if not original.exists():
        with urllib.request.urlopen(track['download'], timeout=60) as response:
            content = response.read()
        if len(content) < 10000 or content[:1] == b'<':
            raise ValueError('Invalid audio download: ' + track['id'])
        original.write_bytes(content)
    output = OUT / (track['id'] + '.mp3')
    # Two-pass loudness normalization avoids the huge volume differences between
    # source recordings. No synthetic bed, retuning, or added continuous hum.
    base = [FFMPEG, '-hide_banner', '-nostdin', '-ss', str(track['start']),
            '-i', str(original), '-t', str(track['seconds'])]
    conditioning = 'highpass=f=62,equalizer=f=3000:t=o:w=1.4:g=-2'
    scan = subprocess.run(base + ['-af',
        conditioning + ',loudnorm=I=-26:TP=-5:LRA=8:print_format=json',
        '-f', 'null', '-'], capture_output=True, check=True).stderr.decode()
    measurement = json.loads(scan[scan.rfind('{'):scan.rfind('}')+1])
    normalizer = conditioning + ',loudnorm=I=-26:TP=-5:LRA=8:linear=true:' + ':'.join([
        'measured_I='+measurement['input_i'], 'measured_TP='+measurement['input_tp'],
        'measured_LRA='+measurement['input_lra'], 'measured_thresh='+measurement['input_thresh'],
        'offset='+measurement['target_offset']])
    subprocess.run(base + ['-af', normalizer, '-ar', '44100', '-ac', '2',
        '-c:a', 'libmp3lame', '-b:a', '128k', '-map_metadata', '-1', '-y', str(output)],
        capture_output=True, check=True)
    decoded = subprocess.run([FFMPEG, '-v', 'error', '-i', str(output),
        '-f', 'f32le', '-ac', '2', '-ar', '44100', '-'], capture_output=True, check=True).stdout
    pcm = np.frombuffer(decoded, dtype='<f4').reshape(-1, 2)
    track = dict(track, asset=output.name, seconds=round(len(pcm)/44100, 3),
        originalSha256=hashlib.sha256(original.read_bytes()).hexdigest(),
        assetSha256=hashlib.sha256(output.read_bytes()).hexdigest(),
        peak=round(float(np.max(np.abs(pcm))), 5),
        modifications='Excerpted, low-rumble and presence EQ, normalized to -26 LUFS. Encoded as 128 kbps MP3 and crossfaded during playback.')
    print(track['id'], track['seconds'], output.stat().st_size, flush=True)
    return track


def prepare_bell():
    url = 'https://bigsoundbank.com/UPLOAD/mp3/1482.mp3'
    original = CACHE / 'soft_gong.mp3'
    if not original.exists():
        original.write_bytes(urllib.request.urlopen(url, timeout=60).read())
    output = OUT.parent / 'meditation_bell.mp3'
    subprocess.run([FFMPEG, '-v', 'error', '-y', '-i', str(original),
        '-t', '8.2', '-af',
        'highpass=f=100,lowpass=f=4200,volume=-12dB,afade=t=out:st=6.8:d=1.4',
        '-ar', '44100', '-ac', '1', '-c:a', 'libmp3lame', '-b:a', '128k',
        str(output)], check=True)
    credit = dict(title='Gong, sweet', artist='Joseph SARDIN / BigSoundBank',
        source='https://bigsoundbank.com/gong-sweet-s1482.html', download=url,
        license='CC0', licenseUrl='https://creativecommons.org/publicdomain/zero/1.0/',
        seconds=8.2,
        modifications='Single soft strike with its decay, trimmed to 8.2 seconds. 100 Hz high-pass, 4.2 kHz low-pass, -12 dB gain, and 1.4-second tail fade.',
        assetSha256=hashlib.sha256(output.read_bytes()).hexdigest())
    (OUT.parent / 'bell_source.json').write_text(
        json.dumps(credit, indent=2)+'\n', encoding='utf-8')


if __name__ == '__main__':
    with ThreadPoolExecutor(max_workers=3) as pool:
        manifest = list(pool.map(prepare, TRACKS))
    manifest.insert(2, prepare_tanpura())
    (OUT / 'sources.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
    prepare_bell()
