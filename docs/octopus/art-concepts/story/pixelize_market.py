"""2부 어시장 컷씬 그림을 1부 컷과 같은 도트 격자로 맞춘다 (tools/pixelize_story.py 와 같은 방식).

원본(AI가 그린 컷, 864x1536)은 docs/octopus/art-concepts/story/src/market_*.png,
결과는 assets/story/market_*.png (170x302 도트, 64색 공통 팔레트, 최근접 4배 = 680x1208).
팔레트는 2부 컷끼리 함께 뽑는다 (1부와 색감이 달라서).

usage: python docs/octopus/art-concepts/story/pixelize_market.py
"""
from pathlib import Path
from PIL import Image

GRID_W, GRID_H = 170, 302
SCALE = 4
COLORS = 64

ROOT = Path(__file__).resolve().parents[4]
SRC = ROOT / "docs/octopus/art-concepts/story/src"
OUT = ROOT / "assets/story"
NAMES = ["market_1", "market_2", "market_3", "market_4", "market_end_1", "market_end_2"]


def main() -> None:
    small = [Image.open(SRC / f"{n}.png").convert("RGB").resize((GRID_W, GRID_H), Image.BOX) for n in NAMES]
    strip = Image.new("RGB", (GRID_W * len(small), GRID_H))
    for i, im in enumerate(small):
        strip.paste(im, (i * GRID_W, 0))
    pal = strip.quantize(colors=COLORS, method=Image.Quantize.MEDIANCUT)
    for n, im in zip(NAMES, small):
        q = im.quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
        q.resize((GRID_W * SCALE, GRID_H * SCALE), Image.NEAREST).save(OUT / f"{n}.png")
        print(n, "->", GRID_W, "x", GRID_H, "dots")


if __name__ == "__main__":
    main()
