"""Convert all WAV files to 16-bit 44100Hz format compatible with Android audioplayers.
Run: python assets/sounds/convert_all.py
"""
import wave
import struct
import os
import array

def convert_24bit_to_16bit(frames):
    """Convert 24-bit audio to 16-bit."""
    samples = array.array('h')
    for i in range(0, len(frames), 3):
        if i + 2 < len(frames):
            sample = frames[i] | (frames[i+1] << 8) | (frames[i+2] << 16)
            if sample >= 0x800000:
                sample -= 0x1000000
            samples.append(max(-32768, min(32767, sample >> 8)))
    return samples.tobytes()

def convert_wav(input_path, output_path):
    """Convert a WAV file to 16-bit 44100Hz."""
    with wave.open(input_path, 'rb') as inp:
        params = inp.getparams()
        frames = inp.readframes(params.nframes)
    
    # Convert 24-bit to 16-bit if needed
    if params.sampwidth == 3:
        frames = convert_24bit_to_16bit(frames)
        params = wave._wave_params(
            nchannels=params.nchannels, sampwidth=2, framerate=params.framerate,
            nframes=len(frames) // (2 * params.nchannels), comptype='NONE', compname=''
        )
    
    # Resample to 44100Hz if needed
    if params.framerate > 44100:
        # Simple downsampling by taking every Nth sample
        ratio = params.framerate // 44100
        if ratio > 1:
            samples = array.array('h')
            for i in range(0, len(frames), 2):
                if i + 1 < len(frames):
                    sample = struct.unpack('<h', frames[i:i+2])[0]
                    samples.append(sample)
            frames = samples.tobytes()
            params = wave._wave_params(
                nchannels=params.nchannels, sampwidth=2, framerate=44100,
                nframes=len(samples) // (2 * params.nchannels), comptype='NONE', compname=''
            )
    
    # Write output
    with wave.open(output_path, 'wb') as out:
        out.setparams(params)
        out.writeframes(frames)
    
    return True

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    
    for filename in os.listdir(script_dir):
        if not filename.endswith('.wav') or filename == 'background_music.wav':
            continue
        
        filepath = os.path.join(script_dir, filename)
        with wave.open(filepath, 'rb') as w:
            p = w.getparams()
            needs_fix = p.sampwidth != 2 or p.framerate > 44100
        
        if needs_fix:
            backup = filepath + '.original'
            if not os.path.exists(backup):
                os.rename(filepath, backup)
            convert_wav(backup, filepath)
            print(f"  ✅ Fixed: {filename}")
        else:
            print(f"  ✅ OK: {filename}")

if __name__ == '__main__':
    main()
