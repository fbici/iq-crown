#!/usr/bin/env python3
"""Generate IQ Arena logo PNGs matching the SVG brand identity."""
from PIL import Image, ImageDraw, ImageFont
import os, math

def draw_logo(draw, cx, cy, size):
    """Draw the IQ Arena logo: brain icon with lightning bolt on dark background."""
    r = size // 2
    gold = (255, 193, 7, 255)
    gold_light = (255, 215, 80, 255)
    gold_dark = (218, 165, 32, 255)
    line_w = max(2, size // 50)

    # Outer ring
    draw.ellipse([cx-r, cy-r, cx+r, cy+r], outline=gold, width=line_w)

    # Brain - left hemisphere
    br = int(r * 0.6)
    draw.arc([cx-br-8, cy-br, cx+8, cy+br], start=90, end=270, fill=gold, width=line_w)
    # Brain - right hemisphere
    draw.arc([cx-8, cy-br, cx+br+8, cy+br], start=270, end=90, fill=gold, width=line_w)
    # Center line
    draw.line([cx, cy-br+4, cx, cy+br-4], fill=gold, width=max(1, line_w-1))

    # Brain folds left
    for i in range(-1, 2):
        y = cy + i * (br // 2)
        draw.arc([cx-br+8, y-10, cx-6, y+10], start=180, end=0, fill=gold_dark, width=max(1, line_w-1))
    # Brain folds right
    for i in range(-1, 2):
        y = cy + i * (br // 2)
        draw.arc([cx+6, y-10, cx+br-8, y+10], start=0, end=180, fill=gold_dark, width=max(1, line_w-1))

    # Lightning bolt
    ly = cy + int(r * 0.35)
    s = size // 12
    pts = [
        (cx - s, ly - s*3), (cx + s*2, ly - s),
        (cx, ly - s//2), (cx + s, ly + s*3),
        (cx - s*2, ly + s), (cx, ly + s//2),
    ]
    draw.polygon(pts, fill=gold_light)

    # Glow rings
    for i in range(3):
        gr = int(r * (0.82 + i * 0.08))
        alpha = max(15, 50 - i * 18)
        draw.ellipse([cx-gr, cy-gr, cx+gr, cy+gr], outline=(255, 193, 7, alpha), width=1)


def generate(size, output_path):
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    pad = int(size * 0.05)
    draw.rounded_rectangle([pad, pad, size-pad, size-pad], radius=size//6, fill=(10, 14, 33, 255))
    draw_logo(draw, size//2, size//2, size)
    img.save(output_path, 'PNG')
    print(f"Generated: {output_path} ({size}x{size})")


def generate_splash(w, h, output_path):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    s = min(w, h)
    draw_logo(draw, w//2, h//2 - s//10, int(s * 0.35))
    try:
        font = ImageFont.truetype("arialbd.ttf", max(16, h // 8))
    except (OSError, IOError):
        try:
            font = ImageFont.truetype("arial.ttf", max(16, h // 8))
        except (OSError, IOError):
            font = ImageFont.load_default()
    gold = (255, 193, 7, 255)
    text = "IQ Arena"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    draw.text((w//2 - tw//2, h - h//4), text, fill=gold, font=font)
    img.save(output_path, 'PNG')
    print(f"Generated: {output_path} ({w}x{h})")


if __name__ == '__main__':
    os.makedirs('assets/images/logo', exist_ok=True)
    generate(512, 'assets/images/logo/app_icon.png')
    generate(432, 'assets/images/logo/app_icon_adaptive.png')
    generate_splash(400, 200, 'assets/images/logo/splash_logo.png')
    print("\nAll logos generated!")
