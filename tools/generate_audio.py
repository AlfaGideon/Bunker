"""Original procedural prototype sounds, no third-party recordings or broadcasts."""
import math, random, struct, sys, wave
from pathlib import Path
RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio'
OUT.mkdir(exist_ok=True)

def save(name, samples):
    values = [max(-0.95, min(0.95, x)) for x in samples]
    with wave.open(str(OUT / name), 'wb') as w:
        w.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        w.writeframes(b''.join(struct.pack('<h', int(x * 32767)) for x in values))

rng = random.Random(517)
noise = 0.0
wind = []
for i in range(RATE * 4):
    noise = noise * 0.97 + rng.uniform(-1, 1) * 0.03
    wind.append(noise * 0.4 * (0.7 + 0.3 * math.sin(2 * math.pi * i / (RATE * 4))))
save('air_loop.wav', wind)
for name, length, frequency in [('click.wav', 0.08, 660), ('step.wav', 0.12, 95), ('door.wav', 0.6, 160)]:
    samples = []
    for i in range(int(RATE * length)):
        t = i / RATE
        env = math.exp(-t * (35 if name != 'door.wav' else 6))
        samples.append(env * (math.sin(2 * math.pi * frequency * t) * 0.18 + rng.uniform(-1, 1) * 0.05))
    save(name, samples)
# --- Radio receiver -------------------------------------------------------
# Every station sound below is synthesised from scratch: a slow minor drone
# with a sparse melody (the surviving civil station), band-limited static and
# a formant "voice" used for transmissions from other bunkers. No recordings.

def loop_fade(values, fade=0.25):
    """Crossfade the tail into the head so the loop point is inaudible."""
    n = int(RATE * fade)
    head = values[:n]
    tail = values[-n:]
    return [head[i] * (i / n) + tail[i] * (1 - i / n) for i in range(n)] + values[n:-n]


def radio_static():
    """4 s band-limited static bed for an untuned or noisy receiver."""
    values = []
    low = 0.0
    high = 0.0
    for i in range(RATE * 4):
        sample = rng.uniform(-1, 1)
        low = low * 0.82 + sample * 0.18
        high = sample - low
        gate = 0.75 + 0.25 * math.sin(2 * math.pi * i / (RATE * 4))
        values.append((low * 0.55 + high * 0.12) * gate * 0.7)
    save('radio_static.wav', loop_fade(values, 0.12))


def radio_voice():
    """5 s muffled formant chatter — a transmission, deliberately wordless."""
    values = []
    syllable = 0.0
    f1 = 520.0
    f2 = 1500.0
    for i in range(int(RATE * 5)):
        t = i / RATE
        cycle = t % 0.22
        if cycle < 0.001:
            f1 = rng.uniform(320, 700)
            f2 = rng.uniform(1050, 2100)
            syllable = rng.uniform(0.6, 1.0)
        age = cycle
        env = math.exp(-age * 9.5) * syllable
        # carrier far below the formants keeps it speech-like, not tonal
        carrier = math.sin(2 * math.pi * 128.0 * t) + 0.5 * math.sin(2 * math.pi * 256.0 * t)
        body = (math.sin(2 * math.pi * f1 * t) * 0.6 + math.sin(2 * math.pi * f2 * t) * 0.4) * carrier
        values.append(env * body * 0.34 + rng.uniform(-1, 1) * 0.012)
    # one-pole low pass: transmissions are narrow-band and muffled
    smoothed = []
    state = 0.0
    for value in values:
        state = state * 0.72 + value * 0.28
        smoothed.append(state * 1.6)
    save('radio_voice.wav', smoothed)


# --- Gameplay cues --------------------------------------------------------
# One-shots for states the prototype used to announce with text only: a new
# round, an open ballot, a heavy hatch, a flipped card and an opened lock.
# They share their own generator and loudness helper, so the levels of the
# ambience and music above never shift when a cue changes.

cue_rng = random.Random(90210)


def cue(values, target_peak):
    """Match the loudness of the older one-shots instead of guessing gains."""
    peak = max(abs(value) for value in values) or 1.0
    return [value * target_peak / peak for value in values]


def alert():
    """1.2 s two-tone announcement chime: C5 then G5 with a soft fifth."""
    values = []
    for i in range(int(RATE * 1.2)):
        t = i / RATE
        sample = 0.0
        for start, frequency in ((0.0, 523.25), (0.34, 783.99)):
            age = t - start
            if age < 0.0:
                continue
            attack = min(1.0, age / 0.012)
            env = attack * math.exp(-age * 4.2)
            sample += env * (math.sin(2 * math.pi * frequency * age)
                             + 0.28 * math.sin(2 * math.pi * frequency * 1.5 * age)
                             + 0.12 * math.sin(2 * math.pi * frequency * 2.0 * age))
        values.append(sample * 0.16 + cue_rng.uniform(-1, 1) * 0.004)
    save('alert.wav', cue(values, 0.22))


def vote():
    """0.55 s paper ballot: a clipped clack and a low wooden knock."""
    values = []
    low = 0.0
    for i in range(int(RATE * 0.55)):
        t = i / RATE
        burst = cue_rng.uniform(-1, 1)
        low = low * 0.62 + burst * 0.38
        clack = math.exp(-t * 55.0) * (low * 0.55 + burst * 0.18)
        knock = math.exp(-t * 22.0) * math.sin(2 * math.pi * 178.0 * t) * 0.30
        second = 0.0
        if t >= 0.18:
            age = t - 0.18
            second = math.exp(-age * 70.0) * cue_rng.uniform(-1, 1) * 0.22
        values.append((clack + knock + second) * 0.62)
    save('vote.wav', cue(values, 0.24))


def hatch():
    """1.4 s hydraulic hatch: a diving drone, scraping metal and a final thud."""
    values = []
    low = 0.0
    for i in range(int(RATE * 1.4)):
        t = i / RATE
        sweep = 62.0 - 26.0 * min(1.0, t / 1.1)
        drone = math.sin(2 * math.pi * sweep * t) * math.exp(-t * 1.6) * 0.42
        scrape_noise = cue_rng.uniform(-1, 1)
        low = low * 0.90 + scrape_noise * 0.10
        gate = 0.45 + 0.55 * abs(math.sin(2 * math.pi * 3.1 * t))
        scrape = (scrape_noise - low) * gate * math.exp(-t * 2.3) * 0.16
        thud = 0.0
        if t >= 0.92:
            age = t - 0.92
            thud = math.sin(2 * math.pi * 74.0 * age) * math.exp(-age * 13.0) * 0.55
            thud += cue_rng.uniform(-1, 1) * math.exp(-age * 40.0) * 0.12
        values.append(drone + scrape + thud)
    save('hatch.wav', cue(values, 0.30))


def flip():
    """0.24 s card flip: a short band-limited paper swoosh."""
    values = []
    low = 0.0
    for i in range(int(RATE * 0.24)):
        t = i / RATE
        sample = cue_rng.uniform(-1, 1)
        low = low * 0.86 + sample * 0.14
        band = sample - low
        # the card passes the ear once: swell in, fall out
        env = math.sin(math.pi * min(1.0, t / 0.24)) ** 2
        values.append(band * env * 0.9 + low * env * 0.5)
    save('flip.wav', cue(values, 0.18))


def unlock():
    """0.36 s lock opening: the latch ticks, then the bolt drops."""
    values = []
    for i in range(int(RATE * 0.36)):
        t = i / RATE
        tick = math.sin(2 * math.pi * 1400.0 * t) * math.exp(-t * 90.0) * 0.30
        tick += cue_rng.uniform(-1, 1) * math.exp(-t * 120.0) * 0.18
        bolt = 0.0
        if t >= 0.09:
            age = t - 0.09
            bolt = math.sin(2 * math.pi * 210.0 * age) * math.exp(-age * 26.0) * 0.55
            bolt += cue_rng.uniform(-1, 1) * math.exp(-age * 60.0) * 0.14
        values.append(tick + bolt)
    save('unlock.wav', cue(values, 0.24))


def render_cues():
    alert()
    vote()
    hatch()
    flip()
    unlock()


radio_static()
radio_voice()
render_cues()

sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_music  # noqa: E402

generate_music.render()
print('Generated original WAV loops, effects, cues and music')
