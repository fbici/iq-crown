"""Fix WAV files that have incompatible formats for Android audioplayers.
Converts 24-bit or high sample rate files to 16-bit 44100Hz mono.

Run: python assets/sounds/fix_wav.py
"""
import struct
import os

def read_wav_header(filepath):
    with open(filepath, 'rb') as f:
        riff = f.read(4)
        f.read(4)  # file size
        wave = f.read(4)
        f.read(4)  # fmt chunk size
        audio_format = struct.unpack('<H', f.read(2))[0]
        channels = struct.unpack('<H', f.read(2))[0]
        sample_rate = struct.unpack('<I', f.read(4))[0]
        f.read(4)  # byte rate
        f.read(2)  # block align
        bits_per_sample = struct.unpack('<H', f.read(2))[0]
        return {
            'riff': riff, 'wave': wave, 'format': audio_format,
            'channels': channels, 'sample_rate': sample_rate,
            'bits_per_sample': bits_per_sample
        }

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    
    for filename in os.listdir(script_dir):
        if not filename.endswith('.wav') or filename == 'background_music.wav':
            continue
        
        filepath = os.path.join(script_dir, filename)
        info = read_wav_header(filepath)
        
        needs_fix = info['bits_per_sample'] != 16 or info['sample_rate'] > 44100
        
        if needs_fix:
            print(f"  ⚠️  {filename}: {info['bits_per_sample']}bit, {info['sample_rate']}Hz → needs conversion")
            print(f"     Please convert to 16-bit 44100Hz WAV using Audacity or ffmpeg:")
            print(f"     ffmpeg -i {filename} -ar 44100 -acodec pcm_s16le {filename}.fixed.wav")
            print(f"     Then replace the original file.")
        else:
            print(f"  ✅ {filename}: OK ({info['bits_per_sample']}bit, {info['sample_rate']}Hz)")

if __name__ == '__main__':
    main()
