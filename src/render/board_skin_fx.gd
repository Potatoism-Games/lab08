# 좋은 스킨의 이펙트 색·맞춤 애니메이션·물웅덩이 무늬. 판과 상점(src/ui/skin_screen.gd)이 같이 쓴다 (Board.SKIN_FX 등).
extends "res://src/render/board_base.gd"


## 비싼·희귀 스킨의 이펙트 색 (skin_table.gd 의 fx). 표에 없는 스킨 = 기본 그대로.
## 새 이펙트를 더하지 않고 원래 있는 것의 색만 바꾼다: 물자국·착지 물방울·물 채우기·소용돌이·클리어 고리·폭죽·꽃가루
static var SKIN_FX: Dictionary = Skins.Table.column("fx")
static var GLINT: Dictionary = Skins.Table.column("glint")


func _fx(key: String, default):
	return SKIN_FX.get(skin, {}).get(key, default)


## 클리어 꽃가루 색 (UI 결과 창이 쓴다). 스킨 표에 없으면 빈 배열 = 기본 색
func confetti_colors() -> Array:
	var w = _fx("win", null)
	return w if w != null else []


## 가만히 있을 때 스킨 움직임: off = 도트 단위 이동, hide = 이 박자엔 몸을 안 그림. 상점 미리보기도 쓴다.
## 모든 스킨: 숨쉬기 + 멈춘 지 2초 뒤부터 스킨별 연기 (src/game/skin_idle.gd). still = 멈춘 뒤 지난 ms
## (-2 = 미리보기: ms 를 그대로, 음수 = 연기 없이 숨쉬기만)
static func idle_anim(id: String, ms: float, still := -2.0) -> Dictionary:
	return Skins.SkinIdle.body(id, ms, ms if still == -2.0 else still)


## 웅덩이 무늬 그리기 (판·상점 공용). img = 웅덩이 그림, pos·cell = 그려진 자리와 도트 크기
static func draw_puddle_fx(ci: CanvasItem, img: Image, pos: Vector2, cell: Vector2, style: String, water: Color, beat: int, seed: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var hi := water.lightened(0.6)
	var draw_at := func(x: int, y: int, col: Color) -> void:
		if x >= 0 and y >= 0 and x < w and y < h and img.get_pixel(x, y).a > 0.5 and img.get_pixel(x, y).v > 0.3:
			ci.draw_rect(Rect2(pos + Vector2(x, y) * cell, cell), col)
	match style:
		"glint":
			# 비스듬한 빛줄기가 웅덩이를 지나감 (칸마다 엇박) + 반짝 한 점
			var period := (w + h) + 18
			var d0 := (beat + seed) % period - 6
			var diag := diag_cells(img)
			for dd in range(maxi(d0, 0), mini(d0 + 3, diag.size())):
				var gc: Color = hi if dd != d0 + 1 else Color.WHITE
				for p in diag[dd]:
					ci.draw_rect(Rect2(pos + p * cell, cell), gc)
			var sp := (beat / 4 + seed) % 5
			draw_at.call(4 + sp * 4, 4 + (sp % 3) * 4, Color.WHITE)
		"glow", "rings", "bubbles", "confetti", "gems", "stars", "smoke":
			# 웅덩이 안 몇 자리에서 점이 박자마다 번갈아 켜진다 (자리는 칸마다 다르게)
			var cols: Array = {
				"glow": [Color("#e8ffff"), Color("#5af0ff")], "rings": [Color("#1f8bff"), Color("#16234a")],
				"bubbles": [Color("#ffffff"), hi], "confetti": [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2"), Color("#b06cff")],
				"gems": [Color("#ffd166"), Color("#ffffff"), Color("#e0453b")], "stars": [Color("#ffffff"), Color("#ffd166")],
				"smoke": [Color("#d4cee0"), Color("#6b6480")]}[style]
			for i in 7:
				var hx := (seed * 31 + i * 17) % maxi(1, w - 6) + 3
				var hy := (seed * 11 + i * 23) % maxi(1, h - 6) + 3
				var on := (beat / 2 + i * 3 + seed) % 5
				if on > 2:
					continue
				var col: Color = cols[(i + beat / 6) % cols.size()]
				draw_at.call(hx, hy, col)
				if on == 1:  # 십자로 커짐
					if style == "rings":
						for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							draw_at.call(hx + d.x, hy + d.y, col)
					else:
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							draw_at.call(hx + d.x, hy + d.y, col)
			if style == "bubbles":
				# 거품 하나가 위로 올라와 터짐
				var bp := (beat + seed) % 12
				if bp < 6:
					draw_at.call((seed * 5) % maxi(1, w - 4) + 2, h - 3 - bp, Color.WHITE)


## 그림의 보이는 도트(불투명하고 너무 어둡지 않은)를 대각선(x + 뒤집은 y)별로 모아 둔다.
## 빛줄기 연출이 매 프레임 그림 전체를 훑지 않게 (그림마다 한 번만 계산)
static func diag_cells(img: Image) -> Array:
	if img.has_meta("diag"):
		return img.get_meta("diag")
	var w := img.get_width()
	var h := img.get_height()
	var out: Array = []
	out.resize(w + h)
	for i in out.size():
		out[i] = PackedVector2Array()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.3:
				out[x + (h - 1 - y)].append(Vector2(x, y))
	img.set_meta("diag", out)
	return out


## 물 그림(물자국·웅덩이)을 다른 물 색으로: 밝기는 두고 색상·채도만, 어두운 외곽선은 그대로 (상점도 씀)
static func tint_texture(base: Texture2D, tc: Color) -> Texture2D:
	var img := Skins.SkinIdle.Bake.image_of(base)
	Skins.SkinIdle.Bake.tint(img, tc)
	return ImageTexture.create_from_image(img)


## 스킨 물 색으로 물들인 물 그림 (what = puddle·trail_big·trail_small). 구워 둔 것, 없으면 그 자리에서 만든다
static func skin_water(id: String, what: String, base: Texture2D) -> Texture2D:
	var t := Skins.baked(id, what)
	return t if t != null else tint_texture(base, SKIN_FX[id]["water"])
