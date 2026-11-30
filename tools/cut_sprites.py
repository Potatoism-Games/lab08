"""Cut a 3x3 sprite sheet on a flat green (#00FF00) background into separate PNGs.

usage: python tools/cut_sprites.py sheet.png name1,name2,...,name9 out_dir [--max 256]

Cells are found by projecting the non-green pixels onto each axis and splitting at
the widest empty gaps, so figures do not have to sit exactly on a 1/3 grid.
Names go row by row; use "-" to skip a cell.
"""
import sys
import numpy as np
from PIL import Image


def key_green(img: np.ndarray) -> np.ndarray:
    rgb = img[..., :3].astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    spill = g - np.maximum(r, b)
    # 초록이 다른 채널보다 확실히 크면 배경
    alpha = 1.0 - np.clip((spill - 35.0) / 70.0, 0.0, 1.0)
    alpha[(g > 140) & (spill > 100)] = 0.0
    # 가장자리 초록 번짐 제거
    g2 = np.where(spill > 0, np.maximum(r, b) + spill * 0.15, g)
    out = np.dstack([r, g2, b, alpha * 255.0]).clip(0, 255).astype(np.uint8)
    return out


def runs(occupied: np.ndarray, n: int) -> list:
    """occupied 1D bool -> n (start, end) spans split at the n-1 widest gaps."""
    idx = np.where(occupied)[0]
    if len(idx) == 0:
        return []
    gaps = []
    for a, b in zip(idx[:-1], idx[1:]):
        if b - a > 1:
            gaps.append((b - a, a, b))
    gaps.sort(reverse=True)
    cuts = sorted(gaps[: n - 1], key=lambda t: t[1])
    spans, start = [], idx[0]
    for _, a, b in cuts:
        spans.append((start, a + 1))
        start = b
    spans.append((start, idx[-1] + 1))
    return spans


def main() -> None:
    src, names, out_dir = sys.argv[1], sys.argv[2].split(","), sys.argv[3]
    max_side = int(sys.argv[sys.argv.index("--max") + 1]) if "--max" in sys.argv else 256
    img = Image.open(src)
    if img.mode == "RGBA" and (np.array(img)[..., 3] < 10).mean() > 0.2:
        # 배경이 이미 투명하면(바르코가 배경 제거) 알파를 그대로 쓴다
        rgba = np.array(img)
        rgba[..., :3][rgba[..., 3] < 10] = 0
    else:
        rgba = key_green(np.array(img.convert("RGB")))
    solid = rgba[..., 3] > 128
    # 작은 얼룩은 무시: 열/행마다 픽셀이 몇 개 이상일 때만 차 있다고 본다
    col_occ = solid.sum(axis=0) > 3
    row_occ = solid.sum(axis=1) > 3
    cols, rows = runs(col_occ, 3), runs(row_occ, 3)
    print("cols", cols, "rows", rows)
    k = 0
    for (y0, y1) in rows:
        for (x0, x1) in cols:
            name = names[k] if k < len(names) else "-"
            k += 1
            if name == "-":
                continue
            cell = rgba[y0:y1, x0:x1]
            m = cell[..., 3] > 40
            ys, xs = np.where(m)
            if len(xs) == 0:
                print("empty", name)
                continue
            crop = cell[ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]
            im = Image.fromarray(crop, "RGBA")
            s = max_side / max(im.size)
            if s < 1:
                im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
            im.save(f"{out_dir}/{name}.png")
            print(name, im.size)


if __name__ == "__main__":
    main()
