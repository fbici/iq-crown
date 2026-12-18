"""Generate placeholder WAV files for IQ Arena sound effects.

Run this script to create simple beep/tone placeholder sounds:
    python assets/sounds/generate_placeholders.py

Replace these with proper sound effects before production release.
"""

import struct
import math
import os

def generate_wav(filename, frequency=440, duration_ms=200, volume=0.5, sample_rate=22050):
    """Generate a simple sine wave WAV file."""
    num_samples = int(sample_rate * duration_ms / 1000)
    num_channels = 1
    bits_per_sample = 16
    byte_rate = sample_rate * num_channels * bits_per_sample // 8
    block_align = num_channels * bits_per_sample // 8
    data_size = num_samples * block_align

    with open(filename, 'wb') as f:
        # RIFF header
        f.write(b'RIFF')
        f.write(struct.pack('<I', 36 + data_size))
        f.write(b'WAVE')

        # fmt chunk
        f.write(b'fmt ')
        f.write(struct.pack('<I', 16))  # chunk size
        f.write(struct.pack('<H', 1))  # PCM format
        f.write(struct.pack('<H', num_channels))
        f.write(struct.pack('<I', sample_rate))
        f.write(struct.pack('<I', byte_rate))
        f.write(struct.pack('<H', block_align))
        f.write(struct.pack('<H', bits_per_sample))

        # data chunk
        f.write(b'data')
        f.write(struct.pack('<I', data_size))

        for i in range(num_samples):
            t = i / sample_rate
            value = volume * math.sin(2 * math.pi * frequency * t)
            # Apply envelope (fade out)
            envelope = max(0, 1 - (i / num_samples) * 2)
            sample = int(value * envelope * 32767)
            f.write(struct.pack('<h', max(-32768, min(32767, sample))))

    print(f"  Created: {filename}")

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))

    sounds = [
        # (filename, frequency Hz, duration ms, volume)
        ('timer_warning.wav', 880, 150, 0.6),   # High-pitched alert
        ('countdown.wav', 660, 100, 0.4),        # Medium tick
    ]

    print("Generating placeholder sound files...")
    for filename, freq, dur, vol in sounds:
        filepath = os.path.join(script_dir, filename)
        generate_wav(filepath, freq, dur, vol)

    print("\nDone! These are simple placeholder sounds.")
    print("Replace them with proper sound effects before production release.")

if __name__ == '__main__':
    main()
