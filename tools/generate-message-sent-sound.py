#!/usr/bin/env python3
"""Generate the deterministic, lightweight message-sent system sound."""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "Sources" / "xingyan_message_sent.wav"
SAMPLE_RATE = 44_100
DURATION = 0.18


def smoothstep(value: float) -> float:
    value = max(0.0, min(1.0, value))
    return value * value * (3.0 - 2.0 * value)


def generate() -> tuple[list[int], float]:
    random.seed(0x51A7)
    count = int(SAMPLE_RATE * DURATION)
    samples: list[int] = []
    phase = 0.0
    previous_noise = 0.0
    peak = 0.0

    for index in range(count):
        time = index / SAMPLE_RATE
        progress = time / DURATION

        # A restrained 1.52 kHz -> 1.21 kHz downward sparkle.
        frequency = 1_520.0 - 310.0 * smoothstep(progress)
        phase += math.tau * frequency / SAMPLE_RATE
        attack = smoothstep(time / 0.0025)
        body = math.exp(-time / 0.056)
        fade_out = 1.0 - smoothstep((progress - 0.72) / 0.28)
        tone = (
            math.sin(phase)
            + 0.16 * math.sin(phase * 2.0 + 0.35)
            + 0.05 * math.sin(phase * 3.0 + 0.8)
        )

        # A very short, high-passed air transient keeps it from sounding like
        # a generic notification chime.
        white = random.uniform(-1.0, 1.0)
        air = white - previous_noise * 0.92
        previous_noise = white
        air *= math.exp(-time / 0.016) * 0.22

        value = (0.82 * tone * body + air) * attack * fade_out
        peak = max(peak, abs(value))
        samples.append(round(value * 32767.0))

    gain = 0.24 / max(peak, 1e-9)
    normalized = [
        max(-32768, min(32767, round(sample * gain)))
        for sample in samples
    ]
    return normalized, 20.0 * math.log10(0.24)


def write_wav(samples: list[int]) -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as audio:
        audio.setnchannels(1)
        audio.setsampwidth(2)
        audio.setframerate(SAMPLE_RATE)
        audio.writeframes(
            b"".join(struct.pack("<h", sample) for sample in samples)
        )


def main() -> None:
    samples, peak_dbfs = generate()
    write_wav(samples)
    print(
        f"wrote {OUTPUT.name}: {DURATION:.3f}s, "
        f"{SAMPLE_RATE} Hz mono, peak {peak_dbfs:.1f} dBFS"
    )


if __name__ == "__main__":
    main()
