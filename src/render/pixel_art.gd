# 픽셀 아트 스타일: 16x16 스프라이트를 텍스처로 만들어 캐시하고 확대해서 그린다 (prototype/pixel.js)
extends RefCounted

const N := 16

const SPR := {
	"player": [
		"................",
		".....kkkkkk.....",
		"....kbbbbbbk....",
		"...kbbbbbbbbk...",
		"...kkkkkkkkkk...",
		"....khsssshk....",
		"....ksessesk....",
		"....ksssssk.....",
		".....ksmmsk.....",
		"......kkkk......",
		"....kccccccck...",
		"...kccaccccack..",
		"...kcccccccck...",
		"....kcck.kcck...",
		"....kppk.kppk...",
		"....kkk...kkk...",
	],
	"body": [
		"................",
		".....kkkkkk.....",
		"....khhhhhhk....",
		"...khhhhhhhhk...",
		"...khssssssk....",
		"...kssssssssk...",
		"...kssssssssk...",
		"....ksssssk.....",
		".....kkkkk......",
		"...kuuuuuuuuk...",
		"..kuuuuuuuuuuk..",
		"..kuuuwuuwuuuk..",
		"..kuuuuuuuuuuk..",
		"...kuuk..kuuk...",
		"...kddk..kddk...",
		"...kkk....kkk...",
	],
	"cap": [
		"................",
		"....kkkkkkkk....",
		"...kuuuuyuuuk...",
		"..kuuuuuuuuuuk..",
		"..kkkkkkkkkkkk..",
	],
	"statue": [
		"................",
		"......gggg......",
		".....gwwwwg.....",
		"....gwwwwwwg....",
		"....gwwlwwlg....",
		"....gwwwwwwg....",
		".....gwwwwg.....",
		"......gwwg......",
		"....ggwwwwgg....",
		"...gwwwwwwwwg...",
		"..gwwwwwwwwwwg..",
		"..gwwwwwwwwwwg..",
		"...gggggggggg...",
		"...gllllllllg...",
		"...gggggggggg...",
		"................",
	],
	"door": [
		"................",
		"..kkkkkkkkkkkk..",
		"..kffffffffffk..",
		"..kfggggggggfk..",
		"..kfgllllllgfk..",
		"..kfgllllllgfk..",
		"..kfggggggggfk..",
		"..kfggggggggfk..",
		"..kfgggggggyfk..",
		"..kfggggggggfk..",
		"..kfggggggggfk..",
		"..kfgllllllgfk..",
		"..kfgllllllgfk..",
		"..kfggggggggfk..",
		"..kffffffffffk..",
		"..kkkkkkkkkkkk..",
	],
	"foot": [
		"................",
		"................",
		"....pp..........",
		"...pppp.........",
		"...pppp...pp....",
		"...pppp..pppp...",
		"....pp...pppp...",
		".........pppp...",
		"....pp....pp....",
		"...pppp.........",
		"...pppp...pp....",
		"....pp...pppp...",
		".........pppp...",
		"..........pp....",
		"................",
		"................",
	],
}

const PAL_PLAYER := {"k": "#1d1d1b", "b": "#2a2522", "h": "#3b2a1e", "s": "#f0c8a0", "e": "#111111", "m": "#c0614f", "c": "#f4f1ea", "a": "#efbd25"}
const PAL_AIDE := {"k": "#1d1d1b", "h": "#5a3b26", "s": "#f0c8a0", "u": "#4f8a68", "w": "#e8efe9", "d": "#2b2b2b"}
const PAL_GUARD := {"k": "#1d1d1b", "h": "#2b2b2b", "s": "#e9bd93", "u": "#2f4559", "w": "#f2c230", "d": "#1b1b1b", "y": "#f2c230"}

var _cache := {}


static func _pad(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append((String(r) + "................").substr(0, N))
	while out.size() < N:
		out.append("................")
	return out


static func _rotate(rows: Array, times: int) -> Array:
	var r := rows
	for t in times:
		var out: Array = []
		for x in N:
			var line := ""
			for y in range(N - 1, -1, -1):
				line += String(r[y])[x]
			out.append(line)
		r = out
	return r


func sprite(key: String, rows: Array, pal: Dictionary) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var pr := _pad(rows)
	for y in N:
		for x in N:
			var ch := String(pr[y])[x]
			if ch != "." and pal.has(ch):
				img.set_pixel(x, y, Color(pal[ch]))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


func procedural(key: String, fn: Callable) -> ImageTexture:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	fn.call(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < N and yy < N:
				img.set_pixel(xx, yy, c)


static func _blend(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= N or y >= N:
		return
	img.set_pixel(x, y, img.get_pixel(x, y).blend(c))


# ---------- 타일 ----------

func floor_tex(x: int, y: int, col: Color, dark: Color) -> ImageTexture:
	var sd := (x * 7 + y * 3) % 4
	return procedural("floor%s%s%d" % [col.to_html(), dark.to_html(), sd], func(img: Image):
		img.fill(col)
		for i in 6:
			img.set_pixel((i * 5 + sd * 3) % 15, (i * 7 + sd * 5) % 15, dark)
		_fill(img, 0, 15, 16, 1, dark)
		_fill(img, 15, 0, 1, 16, dark))


func wall_tex(x: int, y: int, col: Color, line: Color) -> ImageTexture:
	var par := (x + y) % 2
	return procedural("wall%s%s%d" % [col.to_html(), line.to_html(), par], func(img: Image):
		img.fill(col)
		for r in 4:
			_fill(img, 0, r * 4 + 3, N, 1, line)
			var off := 4 if (r + par) % 2 else 0
			_fill(img, off % N, r * 4, 1, 3, line)
			_fill(img, (off + 8) % N, r * 4, 1, 3, line))


func pool_tex(col: Color, frame: int) -> ImageTexture:
	return procedural("pool%s%d" % [col.to_html(), frame], func(img: Image):
		for yy in N:
			for xx in N:
				var dx := (xx - 7.5) / (6.5 + frame * 0.5)
				var dy := (yy - 8.0) / (5.0 - frame * 0.4)
				if dx * dx + dy * dy < 1.0:
					img.set_pixel(xx, yy, col)
		var hi := Color(1, 1, 1, 0.7)
		for p in [[5, 5], [6, 5], [7, 5], [4, 6], [5, 6]]:
			_blend(img, p[0], p[1], hi)
		for xx in range(3, 13):
			_blend(img, xx, 12, Color(0, 0, 0, 0.18)))


func wash_tex(bg: Color, blue: Color) -> ImageTexture:
	return procedural("wash%s%s" % [bg.to_html(), blue.to_html()], func(img: Image):
		_fill(img, 1, 1, 14, 14, bg)
		var drop := [".......b........", "......bbb.......", ".....bbbbb......", "....bbbbbbb.....", "....bbwbbbb.....", "....bwbbbbb.....", ".....bbbbb......", "......bbb......."]
		for yy in drop.size():
			for xx in 16:
				if String(drop[yy])[xx] == "b":
					img.set_pixel(xx, yy + 4, blue)
		_fill(img, 5, 8, 1, 2, Color.WHITE))


func door_tex() -> ImageTexture:
	return sprite("door", SPR["door"], {"k": "#1d2b23", "f": "#7a5a3a", "g": "#3d7d58", "l": "#55a077", "y": "#f2c230"})


func statue_tex() -> ImageTexture:
	return sprite("statue", SPR["statue"], {"g": "#6f6a62", "w": "#f3f1ea", "l": "#cfcac0"})


## 흰색 마스크. modulate 로 물감 색을 입힌다.
func foot_tex(dir: int) -> ImageTexture:
	var rot := clampi(dir, 0, 3)  # 스프라이트는 위쪽이 앞꿈치(큰 덩어리), 아래가 뒤꿈치
	return sprite("foot%d" % rot, _rotate(_pad(SPR["foot"]), rot), {"p": "#ffffff"})


func splat_tex() -> ImageTexture:
	return procedural("splat", func(img: Image):
		for yy in N:
			for xx in N:
				var dx := xx - 7.5
				var dy := yy - 7.5
				var d := sqrt(dx * dx + dy * dy)
				var ang := atan2(dy, dx)
				var rr := 4.2 + 2.2 * maxf(0.0, sin(ang * 5 + 1)) + 1.2 * maxf(0.0, cos(ang * 3))
				if d < rr:
					img.set_pixel(xx, yy, Color.WHITE)
		for p in [[1, 2], [14, 4], [2, 13], [13, 13], [8, 0]]:
			img.set_pixel(p[0], p[1], Color.WHITE)
		_fill(img, 6, 5, 2, 1, Color(0.85, 0.85, 0.85)))


func player_tex() -> ImageTexture:
	return sprite("player", SPR["player"], PAL_PLAYER)


func shoe_tex() -> ImageTexture:
	return sprite("shoe", SPR["player"], {"p": "#ffffff"})


func body_tex(kind: String) -> ImageTexture:
	return sprite("body" + kind, SPR["body"], PAL_AIDE if kind == "aide" else PAL_GUARD)


func cap_tex() -> ImageTexture:
	return sprite("cap", SPR["cap"], PAL_GUARD)
