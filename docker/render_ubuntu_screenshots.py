#!/usr/bin/env python3
"""Render real logs into authentic Ubuntu 22.04 GNOME Terminal PNG screenshots (controls on right)."""
import os
import textwrap
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOG_DIR = os.path.join(ROOT, "results_cluster", "logs")
SHOT_DIR = os.path.join(ROOT, "results_cluster", "screenshots")
os.makedirs(SHOT_DIR, exist_ok=True)


def load_font(paths, size):
    for p in paths:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


MONO = load_font([
    "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf",
    "C:/Windows/Fonts/consola.ttf",
], 15)
SANS_B = load_font([
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "C:/Windows/Fonts/segoeuib.ttf",
], 13)


def render_ubuntu_terminal(log_file, out_png, max_lines=52):
    src = os.path.join(LOG_DIR, log_file)
    if not os.path.exists(src):
        print(f"Skip missing: {src}")
        return
    with open(src, "r", encoding="utf-8", errors="replace") as f:
        raw_lines = [l.rstrip("\r\n") for l in f]

    wrapped = []
    for l in raw_lines:
        if not l:
            wrapped.append("")
        elif l.startswith("$ "):
            cmd = l[2:]
            chunks = textwrap.wrap(cmd, width=82, replace_whitespace=False, drop_whitespace=False) or [""]
            wrapped.append("$ " + chunks[0])
            for c in chunks[1:]:
                wrapped.append("  " + c)
        else:
            wrapped.extend(textwrap.wrap(l, width=106, replace_whitespace=False, drop_whitespace=False) or [""])

    if len(wrapped) > max_lines:
        wrapped = wrapped[: max_lines - 1] + ["..."]

    width = 1060
    header_h = 38
    pad_x = 16
    pad_y = 14
    line_h = 22
    height = max(280, header_h + pad_y * 2 + line_h * (len(wrapped) + 2))

    img = Image.new("RGB", (width, height), (48, 10, 36))  # Ubuntu GNOME Terminal #300A24
    draw = ImageDraw.Draw(img)

    draw.rectangle([0, 0, width - 1, height - 1], outline=(24, 24, 24), width=1)
    draw.rectangle([1, 1, width - 2, header_h], fill=(44, 44, 44))
    draw.line([1, header_h, width - 2, header_h], fill=(24, 24, 24), width=1)

    # Left "+" button
    draw.rounded_rectangle([10, 7, 36, 31], radius=4, fill=(58, 58, 58))
    draw.line([23, 13, 23, 25], fill=(220, 220, 220), width=2)
    draw.line([17, 19, 29, 19], fill=(220, 220, 220), width=2)

    title = "hadoopuser@localhost: ~"
    tb = draw.textbbox((0, 0), title, font=SANS_B)
    draw.text(((width - (tb[2] - tb[0])) // 2, 10), title, fill=(238, 238, 236), font=SANS_B)

    # Right window controls (hamburger, minimize, maximize, close)
    mx = width - 134
    for dy in (14, 19, 24):
        draw.line([mx, dy, mx + 12, dy], fill=(200, 200, 200), width=1)
    cx1 = width - 92
    draw.line([cx1 - 5, 21, cx1 + 5, 21], fill=(225, 225, 225), width=2)
    cx2 = width - 60
    draw.rectangle([cx2 - 5, 14, cx2 + 5, 24], outline=(225, 225, 225), width=1)
    cx3 = width - 26
    draw.ellipse([cx3 - 10, 9, cx3 + 10, 29], fill=(64, 64, 64))
    draw.line([cx3 - 4, 15, cx3 + 4, 23], fill=(238, 238, 236), width=2)
    draw.line([cx3 + 4, 15, cx3 - 4, 23], fill=(238, 238, 236), width=2)

    y = header_h + pad_y
    for line in wrapped:
        if line.startswith("$ "):
            x = pad_x
            for txt, col in [
                ("hadoopuser@localhost", (138, 226, 52)),
                (":", (238, 238, 236)),
                ("~", (114, 159, 207)),
                ("$ ", (238, 238, 236)),
                (line[2:], (238, 238, 236)),
            ]:
                draw.text((x, y), txt, fill=col, font=MONO)
                x += draw.textlength(txt, font=MONO)
        else:
            draw.text((pad_x, y), line, fill=(238, 238, 236), font=MONO)
        y += line_h

    x = pad_x
    for txt, col in [
        ("hadoopuser@localhost", (138, 226, 52)),
        (":", (238, 238, 236)),
        ("~", (114, 159, 207)),
        ("$ ", (238, 238, 236)),
    ]:
        draw.text((x, y), txt, fill=col, font=MONO)
        x += draw.textlength(txt, font=MONO)
    draw.rectangle([x, y + 2, x + 8, y + 17], fill=(238, 238, 236))

    out_path = os.path.join(SHOT_DIR, out_png)
    img.save(out_path)
    print(f"Rendered {out_path} ({os.path.getsize(out_path)} bytes)")


if __name__ == "__main__":
    for lf in os.listdir(LOG_DIR):
        if lf.endswith(".log"):
            render_ubuntu_terminal(lf, lf.replace(".log", ".png"))
