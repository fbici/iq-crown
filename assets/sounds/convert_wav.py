"""Convert incompatible WAV files to 16-bit 44100Hz format for Android.
Run: python assets/sounds/convert_wav.py
"""
import wave
import struct
import os
import array

def convert_wav(input_path, output_path):
    """Convert a WAV file to 16-bit 44100Hz mono."""
    with wave.open(input_path, 'rb') as inp:
        params = inp.getparams()
        frames = inp.readframes(params.nframes)
    
    # Convert to 16-bit if needed
    if params.sampwidth == 3:  # 24-bit
        # Convert 24-bit to 16-bit
        samples = array.array('h')
        for i in range(0, len(frames), 3):
            if i + 2 < len(frames):
                sample = (frames[i] | (frames[i+1] << 8) | (frames[i+2] << 16))
                if sample >= 0x800000:
                    sample -= 0x1000000
                samples.append(max(-32768, min(32767, sample >> 8)))
        frames = samples.tobytes()
        params = wave._wave_params(
            nchannels=1, sampwidth=2, framerate=44100,
            nframes=len(samples), comptype='NONE', compname=''
        )
    
    # Write output
    with wave.open(output_path, 'wb') as out:
        out.setparams(params)
        out.writeframes(frames)
    
    print(f"  ✅ Converted: {os.path.basename(input_path)}")

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    
    files_to_fix = ['click.wav', 'timer_warning.wav']
    
    for filename in files_to_fix:
        filepath = os.path.join(script_dir, filename)
        if os.path.exists(filepath):
            backup = filepath + '.backup'
            if not os.path.exists(backup):
                os.rename(filepath, backup)
            convert_wav(backup, filepath)
            print(f"  Fixed: {filename}")
        else:
            print(f"  ⚠️ Not found: {filename}")

if __name__ == '__main__':
    main()
