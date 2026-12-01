"""컷씬 그림을 한 도트 격자로 맞춘다 (컷끼리 픽셀 크기가 다르지 않게).

AI가 그린 컷마다 도트 크기가 제각각이라, 모두 같은 해상도(GRID_W x GRID_H)로 줄이고
컷 전체가 함께 쓰는 팔레트 하나로 색을 줄인 뒤, 최근접으로 SCALE배 키운다.
원본은 docs/octopus/art-concepts/story/src/ 에 두고 결과를 assets/story/ 에 쓴다.

usage: python tools/pixelize_story.py
"""
from pathlib import Path
from PIL import Image

GRID_W, GRID_H = 170, 302   # 컷 한 장의 도트 수 (세로 9:16). 화면에서 도트 하나 = 2px 로 액자에 들어가는 크기 (2026-12-01)
SCALE = 4                   # 680 x 1208 로 키움 (cutscene.gd SRC_SCALE 와 같게)
COLORS = 64

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "docs/octopus/art-concepts/story/src"
OUT = ROOT / "assets/story"
NAMES = ["intro_1", "intro_2", "intro_3", "intro_4", "ending_1"]


def main() -> None:
    small = [Image.open(SRC / f"{n}.png").convert("RGB").resize((GRID_W, GRID_H), Image.BOX) for n in NAMES]
    # 공통 팔레트: 모든 컷을 이어 붙인 그림에서 뽑는다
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
