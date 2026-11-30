# 리소 판화 스타일용 텍스처: 망점(halftone)과 종이 결(grain). 흰색 마스크로 만들어 modulate로 잉크색을 입힌다.
extends RefCounted

const N := 48

var _cache := {}


## 망점 한 칸. cells = 한 변에 찍히는 점 수, radius = 점 반지름(칸 간격 대비 0~0.75)
func halftone(cells: int, radius: float) -> ImageTexture:
	var key := "ht%d_%.2f" % [cells, radius]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var step := float(N) / cells
	var r := radius * step
	for y in N:
		for x in N:
			var a := 0.0
			# 행마다 반 칸 어긋난 망점 (45도 망 각도처럼 보이게)
			var row := floori((y + 0.5) / step)
			for dy in [-1, 0, 1]:
				var cy: float = (row + dy + 0.5) * step
				var rox: float = step / 2.0 if (row + dy) % 2 else 0.0
				var col_i := floori((x + 0.5 - rox) / step)
				for dx in [-1, 0, 1]:
					var cx: float = (col_i + dx + 0.5) * step + rox
					var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
					a = maxf(a, clampf(r - d + 0.5, 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 잉크가 고르지 않게 묻은 종이 결
func grain() -> ImageTexture:
	if _cache.has("grain"):
		return _cache["grain"]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in N:
		for x in N:
			var v := rng.randf()
			img.set_pixel(x, y, Color(1, 1, 1, 0.0 if v < 0.82 else (v - 0.82) * 1.6))
	var tex := ImageTexture.create_from_image(img)
	_cache["grain"] = tex
	return tex
