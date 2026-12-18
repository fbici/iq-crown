#!/usr/bin/env python3
"""Convert SVG logo to PNG using svglib + reportlab."""
import io
from svglib.svglib import svg2rlg
from reportlab.graphics import renderPM

svg_path = 'assets/images/logo/app_icon.svg'

# Convert SVG to ReportLab drawing
drawing = svg2rlg(svg_path)

if drawing is None:
    print("Failed to load SVG")
    exit(1)

print(f"SVG loaded: {drawing.width}x{drawing.height}")

# Generate app_icon.png (512x512)
scale = 512 / max(drawing.width, drawing.height)
drawing.width = int(drawing.width * scale)
drawing.height = int(drawing.height * scale)
drawing.scale(scale, scale)
renderPM.drawToFile(drawing, 'assets/images/logo/app_icon.png', fmt='PNG', dpi=150)
print(f"Generated app_icon.png ({drawing.width}x{drawing.height})")

# Reload for adaptive icon
drawing2 = svg2rlg(svg_path)
scale2 = 432 / max(drawing2.width, drawing2.height)
drawing2.width = int(drawing2.width * scale2)
drawing2.height = int(drawing2.height * scale2)
drawing2.scale(scale2, scale2)
renderPM.drawToFile(drawing2, 'assets/images/logo/app_icon_adaptive.png', fmt='PNG', dpi=150)
print(f"Generated app_icon_adaptive.png")

# Reload for splash
drawing3 = svg2rlg(svg_path)
scale3 = 400 / max(drawing3.width, drawing3.height)
drawing3.width = int(drawing3.width * scale3)
drawing3.height = int(drawing3.height * scale3)
drawing3.scale(scale3, scale3)
renderPM.drawToFile(drawing3, 'assets/images/logo/splash_logo.png', fmt='PNG', dpi=150)
print(f"Generated splash_logo.png")

print("\nAll logos generated from SVG!")
