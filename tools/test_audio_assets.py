"""Every sound the game asks for exists, is a real WAV and sits inside the mix.

`blip("vote")` loads `res://assets/audio/vote.wav` at runtime, so a typo or a
missing file only shows up as a console error on a player's phone. This test
walks the GDScript sources, collects the cue names, and validates the files.
"""
import math
import re
import struct
import sys
import wave
from pathlib import Path

AUDIO = Path('assets/audio')
# One-shots are short; loops are longer. Both must stay inside these bounds.
MIN_SECONDS, MAX_SECONDS = 0.05, 60.0
MAX_PEAK = 0.95
MIN_RMS = 0.001

CUE_PATTERN = re.compile(r'blip\(\s*"([a-z0-9_]+)"')
FILE_PATTERN = re.compile(r'(?:load|_loop)\(\s*"?(?:res://assets/audio/)?([a-z0-9_]+)\.wav"?')


def sources() -> str:
    return '\n'.join(path.read_text(encoding='utf-8')
                     for path in sorted(Path('game').rglob('*.gd')))


def referenced(patterns) -> set:
    text = sources()
    names = set()
    for pattern in patterns:
        names.update(pattern.findall(text))
    # `blip()` defaults to the click cue: `func blip(kind: String = "click")`.
    if 'blip(' in text:
        names.add('click')
    return names


def check(name: str) -> str:
    path = AUDIO / f'{name}.wav'
    if not path.exists():
        return f'{path} is referenced by the game but missing'
    with wave.open(str(path)) as handle:
        frames = handle.getnframes()
        rate = handle.getframerate()
        channels = handle.getnchannels()
        width = handle.getsampwidth()
        if channels != 1 or width != 2:
            return f'{path} must be mono 16-bit, got {channels} ch / {width * 8} bit'
        if not 8000 <= rate <= 48000:
            return f'{path} has an odd sample rate: {rate}'
        duration = frames / rate
        if not MIN_SECONDS <= duration <= MAX_SECONDS:
            return f'{path} lasts {duration:.2f}s, outside {MIN_SECONDS}-{MAX_SECONDS}s'
        raw = handle.readframes(frames)
    samples = struct.unpack(f'<{frames}h', raw)
    peak = max(abs(value) for value in samples) / 32768
    rms = math.sqrt(sum(value * value for value in samples) / len(samples)) / 32768
    if peak > MAX_PEAK:
        return f'{path} clips at {peak:.2f}'
    if rms < MIN_RMS:
        return f'{path} is silent (rms {rms:.4f})'
    return ''


def main() -> int:
    problems = []
    names = referenced([CUE_PATTERN, FILE_PATTERN])
    for name in sorted(names):
        problem = check(name)
        if problem:
            problems.append(problem)
    # The 0.53 cues must exist and be long enough to be more than a click.
    for name, minimum in (('alert', 0.8), ('vote', 0.3), ('hatch', 1.0),
                          ('flip', 0.15), ('unlock', 0.25)):
        path = AUDIO / f'{name}.wav'
        if not path.exists():
            problems.append(f'{path} is a 0.53 cue and must exist')
            continue
        with wave.open(str(path)) as handle:
            duration = handle.getnframes() / handle.getframerate()
        if duration < minimum:
            problems.append(f'{path} lasts {duration:.2f}s, expected at least {minimum}s')
    for problem in problems:
        print(problem, file=sys.stderr)
    print(f'Audio assets checked: {len(names)} cues, {len(problems)} problems')
    return 1 if problems else 0


if __name__ == '__main__':
    raise SystemExit(main())
