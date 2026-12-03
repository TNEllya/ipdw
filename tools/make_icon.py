"""生成 ipdw 的 1024x1024 App 图标（无 alpha，RGB）。

设计（v0.2 平面版）：纯黑底 + 白色表圈 + 60 格刻度 + 10:10 指针 + 琥珀秒针。
不使用任何渐变或模糊辉光，4096 超采样后 LANCZOS 缩放，边缘更干净。
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 4096
OUT = Path(__file__).resolve().parent.parent / "ipdw" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"

WHITE = (247, 245, 240)
AMBER = (255, 184, 76)
DIM = (90, 90, 90)


def point(cx: float, cy: float, angle_deg: float, radius: float) -> tuple[float, float]:
    a = math.radians(angle_deg)
    return (cx + radius * math.sin(a), cy - radius * math.cos(a))


def draw_hand(
    draw: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    angle_deg: float,
    length: float,
    width: int,
    color: tuple[int, int, int],
    back: float = 0.0,
) -> None:
    x0, y0 = point(cx, cy, angle_deg + 180, back)
    x1, y1 = point(cx, cy, angle_deg, length)
    draw.line([(x0, y0), (x1, y1)], fill=color, width=width)
    r = width / 2
    draw.ellipse([x1 - r, y1 - r, x1 + r, y1 + r], fill=color)


def main() -> None:
    canvas = Image.new("RGB", (SIZE, SIZE), (0, 0, 0))
    cx = cy = SIZE / 2

    radius = SIZE * 0.330
    ring_width = int(SIZE * 0.0065)
    box = [cx - radius, cy - radius, cx + radius, cy + radius]

    d = ImageDraw.Draw(canvas)

    # 表圈
    d.ellipse(box, outline=WHITE, width=ring_width)

    # 60 格刻度
    for i in range(60):
        a = i * 6
        major = i % 5 == 0
        inner = radius * (0.865 if major else 0.912)
        outer = radius * 0.948
        x0, y0 = point(cx, cy, a, inner)
        x1, y1 = point(cx, cy, a, outer)
        d.line(
            [(x0, y0), (x1, y1)],
            fill=WHITE if major else DIM,
            width=int(SIZE * (0.0075 if major else 0.0028)),
        )

    # 时针 10 点、分针 10 分、秒针 33 秒
    draw_hand(d, cx, cy, 305, radius * 0.48, int(SIZE * 0.0155), WHITE, back=radius * 0.08)
    draw_hand(d, cx, cy, 60, radius * 0.70, int(SIZE * 0.0115), WHITE, back=radius * 0.10)
    draw_hand(d, cx, cy, 168, radius * 0.78, int(SIZE * 0.005), AMBER, back=radius * 0.16)

    r = radius * 0.026
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE)

    icon = canvas.resize((1024, 1024), Image.LANCZOS).convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    icon.save(OUT, format="PNG", optimize=True)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
