#!/usr/bin/env python3
"""生成 GHStore 鸿蒙 7 风格图标。

设计：蓝色液态玻璃圆角方块 + 极简白色 G 形轨道。
保留 GitHub 的「连接/代码仓库」意象，但不使用 Octocat，也不做分叉节点与强高光。
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 4
SIZE = 256 * S
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "entry/src/main/resources/base/media/app_icon.png"
MIRROR = ROOT / "AppScope/resources/base/media/app_icon.png"


def mask_round(size: int, radius: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    return m


def vgradient(size: int, top, bottom) -> Image.Image:
    strip = Image.new("RGBA", (size, 1))
    px = strip.load()
    for x in range(size):
        t = x / max(1, size - 1)
        px[x, 0] = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
    return strip.resize((size, size))


# 蓝色主体：上方偏亮、下方沉稳，符合鸿蒙 7 的克制渐变
slab = vgradient(SIZE, (86, 150, 250), (24, 88, 210))
slab_mask = mask_round(SIZE, int(58 * S))
slab.putalpha(slab_mask)
img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
img = Image.alpha_composite(img, slab)

# 左上柔和的玻璃透光，仅一层，避免杂乱
light = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
ImageDraw.Draw(light).ellipse((-70 * S, -100 * S, 190 * S, 160 * S), fill=(255, 255, 255, 42))
light = light.filter(ImageFilter.GaussianBlur(46 * S))
light.putalpha(ImageChops.multiply(light.getchannel("A"), slab_mask))
img = Image.alpha_composite(img, light)

# 极简 G 形轨道：一笔圆弧 + 一横一竖，无箭头、无节点
mark = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
d = ImageDraw.Draw(mark)
d.arc((68 * S, 64 * S, 190 * S, 186 * S), start=42, end=318,
      fill=(255, 255, 255, 244), width=16 * S)
d.line((129 * S, 125 * S, 190 * S, 125 * S), fill=(255, 255, 255, 244), width=16 * S)
d.line((190 * S, 125 * S, 190 * S, 150 * S), fill=(255, 255, 255, 244), width=16 * S)
mark.putalpha(ImageChops.multiply(mark.getchannel("A"), slab_mask))
img = Image.alpha_composite(img, mark)

# 纤细玻璃描边
d = ImageDraw.Draw(img)
d.rounded_rectangle((3 * S, 3 * S, SIZE - 3 * S, SIZE - 3 * S), radius=int(58 * S),
                    outline=(255, 255, 255, 90), width=2 * S)

img = img.resize((256, 256), Image.Resampling.LANCZOS)
img.save(OUT)
img.save(MIRROR)
print(f"saved {OUT} and {MIRROR}, {img.size}")
