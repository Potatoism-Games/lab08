# GPT pixel-art image on #00FF00 -> sprite with its own dot grid, sized like octo_px sprite
import sys
from PIL import Image
sys.path.insert(0, 'assets/sprites/octo_px')
src, ref, dst = sys.argv[1], sys.argv[2], sys.argv[3]
im = Image.open(src).convert('RGBA')
px = im.load(); w, h = im.size
for y in range(h):
    for x in range(w):
        r, g, b, a = px[x, y]
        if g > 180 and r < 120 and b < 120:
            px[x, y] = (0, 0, 0, 0)
im = im.crop(im.getbbox())
refim = Image.open(ref)
# target height = reference sprite height (26 dots); width keeps aspect
th = refim.height
import importlib.util
spec = importlib.util.spec_from_file_location('pz', 'assets/sprites/octo_px/pixelize.py')
pz = importlib.util.module_from_spec(spec); spec.loader.exec_module(pz)
im.save(dst + '.tmp.png')
out = pz.pixelize(dst + '.tmp.png', im.height / th)
import os; os.remove(dst + '.tmp.png')
out.save(dst); print(dst, out.size)
