"""Minimal, dependency-free SVG path renderer for small stroke-based icons
(Tabler-icons style: viewBox 0 0 24 24, stroke="currentColor", only
M/L/H/V/C/S/Q/T/A/Z path commands, no fills). Supersamples then downsamples
for clean anti-aliasing at 16x16.

Written after cairosvg/svglib both turned out to need a native Cairo
library that isn't available on this Windows machine without a bigger
system install (GTK runtime etc).
"""
import re
import math
from PIL import Image, ImageDraw


def parse_path(d):
    """Returns a list of subpaths, each a list of (x, y) points."""
    tokens = re.findall(r'[MLHVCSQTAZmlhvcsqtaz]|-?\d*\.?\d+(?:e-?\d+)?', d)
    i = 0
    def next_num():
        nonlocal i
        v = float(tokens[i])
        i += 1
        return v

    subpaths = []
    cur = []
    x = y = 0.0
    start_x = start_y = 0.0
    cmd = None
    last_ctrl = None  # for S/T reflection

    while i < len(tokens):
        tok = tokens[i]
        if re.match(r'^[MLHVCSQTAZmlhvcsqtaz]$', tok):
            cmd = tok
            i += 1
        # else: repeat previous command (implicit)

        if cmd in ('M', 'm'):
            nx, ny = next_num(), next_num()
            if cmd == 'm':
                nx += x
                ny += y
            x, y = nx, ny
            start_x, start_y = x, y
            if cur:
                subpaths.append(cur)
            cur = [(x, y)]
            cmd = 'L' if cmd == 'M' else 'l'
        elif cmd in ('L', 'l'):
            nx, ny = next_num(), next_num()
            if cmd == 'l':
                nx += x
                ny += y
            x, y = nx, ny
            cur.append((x, y))
        elif cmd in ('H', 'h'):
            nx = next_num()
            if cmd == 'h':
                nx += x
            x = nx
            cur.append((x, y))
        elif cmd in ('V', 'v'):
            ny = next_num()
            if cmd == 'v':
                ny += y
            y = ny
            cur.append((x, y))
        elif cmd in ('C', 'c'):
            x1, y1, x2, y2, ex, ey = (next_num() for _ in range(6))
            if cmd == 'c':
                x1 += x; y1 += y; x2 += x; y2 += y; ex += x; ey += y
            cur.extend(flatten_cubic(x, y, x1, y1, x2, y2, ex, ey))
            x, y = ex, ey
            last_ctrl = (x2, y2)
        elif cmd in ('S', 's'):
            x2, y2, ex, ey = (next_num() for _ in range(4))
            if cmd == 's':
                x2 += x; y2 += y; ex += x; ey += y
            if last_ctrl:
                x1, y1 = 2 * x - last_ctrl[0], 2 * y - last_ctrl[1]
            else:
                x1, y1 = x, y
            cur.extend(flatten_cubic(x, y, x1, y1, x2, y2, ex, ey))
            x, y = ex, ey
            last_ctrl = (x2, y2)
        elif cmd in ('Q', 'q'):
            x1, y1, ex, ey = (next_num() for _ in range(4))
            if cmd == 'q':
                x1 += x; y1 += y; ex += x; ey += y
            cur.extend(flatten_quad(x, y, x1, y1, ex, ey))
            x, y = ex, ey
            last_ctrl = (x1, y1)
        elif cmd in ('T', 't'):
            ex, ey = next_num(), next_num()
            if cmd == 't':
                ex += x; ey += y
            if last_ctrl:
                x1, y1 = 2 * x - last_ctrl[0], 2 * y - last_ctrl[1]
            else:
                x1, y1 = x, y
            cur.extend(flatten_quad(x, y, x1, y1, ex, ey))
            x, y = ex, ey
            last_ctrl = (x1, y1)
        elif cmd in ('A', 'a'):
            rx, ry, rot, large, sweep, ex, ey = (next_num() for _ in range(7))
            if cmd == 'a':
                ex += x
                ey += y
            cur.extend(flatten_arc(x, y, rx, ry, rot, large, sweep, ex, ey))
            x, y = ex, ey
        elif cmd in ('Z', 'z'):
            cur.append((start_x, start_y))
            x, y = start_x, start_y
        else:
            i += 1

    if cur:
        subpaths.append(cur)
    return subpaths


def flatten_cubic(x0, y0, x1, y1, x2, y2, x3, y3, n=12):
    pts = []
    for k in range(1, n + 1):
        t = k / n
        mt = 1 - t
        x = mt**3 * x0 + 3 * mt**2 * t * x1 + 3 * mt * t**2 * x2 + t**3 * x3
        y = mt**3 * y0 + 3 * mt**2 * t * y1 + 3 * mt * t**2 * y2 + t**3 * y3
        pts.append((x, y))
    return pts


def flatten_quad(x0, y0, x1, y1, x2, y2, n=10):
    pts = []
    for k in range(1, n + 1):
        t = k / n
        mt = 1 - t
        x = mt**2 * x0 + 2 * mt * t * x1 + t**2 * x2
        y = mt**2 * y0 + 2 * mt * t * y1 + t**2 * y2
        pts.append((x, y))
    return pts


def flatten_arc(x0, y0, rx, ry, phi_deg, large_arc, sweep, x1, y1, n=16):
    """Standard SVG elliptical arc -> center parameterization -> points."""
    if rx == 0 or ry == 0:
        return [(x1, y1)]
    phi = math.radians(phi_deg)
    cos_phi, sin_phi = math.cos(phi), math.sin(phi)
    dx2, dy2 = (x0 - x1) / 2, (y0 - y1) / 2
    x1p = cos_phi * dx2 + sin_phi * dy2
    y1p = -sin_phi * dx2 + cos_phi * dy2

    rx, ry = abs(rx), abs(ry)
    lam = (x1p ** 2) / (rx ** 2) + (y1p ** 2) / (ry ** 2)
    if lam > 1:
        s = math.sqrt(lam)
        rx *= s
        ry *= s

    sign = -1 if large_arc == sweep else 1
    num = rx**2 * ry**2 - rx**2 * y1p**2 - ry**2 * x1p**2
    den = rx**2 * y1p**2 + ry**2 * x1p**2
    co = sign * math.sqrt(max(num / den, 0)) if den != 0 else 0
    cxp = co * (rx * y1p / ry)
    cyp = co * -(ry * x1p / rx)

    cx = cos_phi * cxp - sin_phi * cyp + (x0 + x1) / 2
    cy = sin_phi * cxp + cos_phi * cyp + (y0 + y1) / 2

    def angle(ux, uy, vx, vy):
        dot = ux * vx + uy * vy
        length = math.sqrt(ux**2 + uy**2) * math.sqrt(vx**2 + vy**2)
        a = math.acos(max(-1, min(1, dot / length))) if length else 0
        return a if (ux * vy - uy * vx) >= 0 else -a

    theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry)
    dtheta = angle((x1p - cxp) / rx, (y1p - cyp) / ry,
                   (-x1p - cxp) / rx, (-y1p - cyp) / ry)
    if sweep == 0 and dtheta > 0:
        dtheta -= 2 * math.pi
    elif sweep == 1 and dtheta < 0:
        dtheta += 2 * math.pi

    pts = []
    for k in range(1, n + 1):
        t = theta1 + dtheta * k / n
        ex = cx + rx * math.cos(t) * cos_phi - ry * math.sin(t) * sin_phi
        ey = cy + rx * math.cos(t) * sin_phi + ry * math.sin(t) * cos_phi
        pts.append((ex, ey))
    return pts


def render_svg_paths(paths, size=16, stroke_width=2.0, color=(0, 0, 0, 255),
                      viewbox=24.0, supersample=8):
    """paths: list of 'd' attribute strings. Returns an RGBA PIL Image."""
    ss = size * supersample
    scale = ss / viewbox
    img = Image.new('RGBA', (ss, ss), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    w = max(1, round(stroke_width * scale))
    for d in paths:
        for sub in parse_path(d):
            pts = [(px * scale, py * scale) for px, py in sub]
            if len(pts) == 1:
                r = w / 2
                x, y = pts[0]
                draw.ellipse([x - r, y - r, x + r, y + r], fill=color)
                continue
            draw.line(pts, fill=color, width=w, joint='curve')
            # round caps/joins: plug circles at each vertex
            rad = w / 2
            for (px, py) in pts:
                draw.ellipse([px - rad, py - rad, px + rad, py + rad], fill=color)
    return img.resize((size, size), Image.LANCZOS)
