# 좋은 스킨의 이펙트 색·맞춤 애니메이션·물웅덩이 무늬. 판과 상점(src/ui/skin_screen.gd)이 같이 쓴다 (Board.SKIN_FX 등).
extends "res://src/render/board_base.gd"


## 비싼·희귀 스킨의 이펙트 색 (2026-12-01 사용자: "희귀하고 좋은 스킨은 특성에 따라 이펙트가 살짝씩",
## 이어서 "물웅덩이도 바꾸고 좀 더 화려하게, 과해도 되니까 사고 싶게"). puddle = 물웅덩이 무늬 종류
## 새 이펙트를 더하지 않고 원래 있는 것의 색만 바꾼다: 물자국·착지 물방울·물 채우기·소용돌이·클리어 고리·폭죽·꽃가루,
## 그리고 spark 가 있으면 몸 둘레에 가끔 반짝 한 번. 무료·싼 스킨은 표에 없음 = 기본 그대로.
## water = 물자국·물방울 색, win = 클리어 폭죽 세 색, spark = 가끔 반짝이는 점 색 (없으면 반짝임 없음)
const SKIN_FX := {
	"golden": {"water": Color("#ffd166"), "win": [Color("#ffd166"), Color("#fff4c2"), Color("#e0952c")], "spark": Color("#fff4c2"), "puddle": "glint"},
	"patched": {"water": Color("#8fd06a"), "win": [Color("#8fd06a"), Color("#f4efe3"), Color("#b06cff")], "spark": Color("#b8f08f"), "puddle": "bubbles"},
	"king": {"water": Color("#c08cff"), "win": [Color("#ffd166"), Color("#b06cff"), Color("#e0453b")], "spark": Color("#ffd166"), "puddle": "gems"},
	"astronaut": {"water": Color("#7f9cff"), "win": [Color("#ffffff"), Color("#5ad6f2"), Color("#ffd166")], "spark": Color("#ffffff"), "puddle": "stars"},
	"ninja": {"water": Color("#8a8299"), "win": [Color("#c9c0d4"), Color("#e0453b"), Color("#4a4458")], "spark": Color("#e0453b"), "puddle": "smoke"},
	"glow": {"water": Color("#5af0ff"), "win": [Color("#5af0ff"), Color("#2a7fa0"), Color("#ffffff")], "spark": Color("#5af0ff"), "puddle": "glow"},
	"glass": {"water": Color("#eafcff"), "win": [Color("#ffffff"), Color("#bfe9f2"), Color("#f4a7b9")], "spark": Color("#ffffff"), "puddle": "glint"},
	"blue_ring": {"water": Color("#1f8bff"), "win": [Color("#1f8bff"), Color("#e8c97a"), Color("#16234a")], "spark": Color("#7ec3ff"), "puddle": "rings"},
	"mimic": {"water": Color("#d9b98a"), "win": [Color("#5a3a22"), Color("#f2e2c4"), Color("#d9b98a")], "puddle": "glint"},
	"pirate": {"water": Color("#2a9d8f"), "win": [Color("#ffd166"), Color("#e0453b"), Color("#f4efe3")], "spark": Color("#ffd166"), "puddle": "gems"},
	"takoyaki": {"water": Color("#a0602a"), "win": [Color("#b5702e"), Color("#fff6dc"), Color("#3f7a2a")], "spark": Color("#fff6dc"), "puddle": "glint"},
	"dumbo": {"water": Color("#f4a7b9"), "win": [Color("#f4a7b9"), Color("#ffffff"), Color("#b06cff")], "spark": Color("#ffe3ea"), "puddle": "bubbles"},
	"party": {"water": Color("#ff7ab6"), "win": [Color("#ff5a54"), Color("#ffd166"), Color("#5ad6f2")], "spark": Color("#ffd166"), "puddle": "confetti"},
	"chef": {"win": [Color("#ffffff"), Color("#b5702e"), Color("#ffd166")], "spark": Color("#ffffff")},
}


func _fx(key: String, default):
	return SKIN_FX.get(skin, {}).get(key, default)


## 클리어 꽃가루 색 (UI 결과 창이 쓴다). 스킨 표에 없으면 빈 배열 = 기본 색
func confetti_colors() -> Array:
	var w = _fx("win", null)
	return w if w != null else []


# 모두 12fps 계단, 도트 단위 이동만 (회전·확대 없음). 가만히 있을 때만 몇 초에 한 번, 아주 짧게.
#  astronaut · dumbo : 둥실 (한 도트 위로 떴다 내려옴, 2초 주기)
#  king    : 3.2초마다 뿌듯하게 두 번 깡총 (한 도트)
#  patched : 3초마다 움찔 (좌우 한 도트)
#  ninja   : 2.6초마다 한 박자 사라졌다가(연기 세 점) 나타남
#  golden · glass : 2.4초·3초마다 몸 위로 빛줄기가 비스듬히 지나감 (몸 도트 위에만)
#  glow    : 몸의 발광점이 박자마다 반씩 번갈아 하얗게
#  chef    : 움직일 때마다 머리 위로 타코야끼 하나가 퐁 튀었다 떨어짐
#  party   : 움직일 때마다 고깔 끝에서 꽃가루 네 점
const IDLE_ANIM := ["astronaut", "dumbo", "king", "patched", "ninja"]
const GLINT := {"golden": [2400.0, Color("#fff8dc")], "glass": [3000.0, Color("#ffffff")]}


## 가만히 있을 때 스킨 움직임: off = 도트 단위 이동, hide = 이 박자엔 몸을 안 그림. 상점 미리보기도 쓴다.
## 모든 스킨: 숨쉬기 + 멈춘 지 2초 뒤부터 스킨별 연기 (src/game/skin_idle.gd). still = 멈춘 뒤 지난 ms
## (-2 = 미리보기: ms 를 그대로, 음수 = 연기 없이 숨쉬기만)
static func idle_anim(id: String, ms: float, still := -2.0) -> Dictionary:
	return Skins.SkinIdle.body(id, ms, ms if still == -2.0 else still)


## 예전 맞춤 애니메이션 (2026-12-02 skin_idle.gd 로 옮김, 참고용으로 남김)
static func _old_idle_anim(id: String, ms: float) -> Dictionary:
	var off := Vector2i.ZERO
	var hide := false
	var beat := int(ms / FX_STEP)
	match id:
		"astronaut", "dumbo":
			var ph := int(fmod(ms, 2000.0) / 500.0)  # 0 1 2 3 → 0 -1 -1 0
			off.y = -1 if ph == 1 or ph == 2 else 0
		"king":
			var k := int(fmod(ms, 3200.0) / FX_STEP)
			if k in [0, 1, 3, 4]:
				off.y = -1
		"patched":
			var k2 := int(fmod(ms, 3000.0) / FX_STEP)
			off.x = 1 if k2 == 0 else (-1 if k2 == 1 else 0)
		"ninja":
			var k3 := int(fmod(ms, 2600.0) / FX_STEP)
			hide = k3 == 0 or k3 == 1
	return {"off": off, "hide": hide, "beat": beat}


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
static var _diag_cache := {}


static func diag_cells(img: Image) -> Array:
	var key := img.get_instance_id()
	if _diag_cache.has(key):
		return _diag_cache[key]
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
	_diag_cache[key] = out
	return out


## 물 그림(물자국·웅덩이)을 다른 물 색으로: 밝기는 두고 색상·채도만, 어두운 외곽선은 그대로 (상점도 씀)
static func tint_texture(base: Texture2D, tc: Color) -> Texture2D:
	var img := base.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			# 어두운 외곽선은 두고, 물 색 부분만 새 색으로 (밝기 비율 유지)
			if c.v < 0.25:
				continue
			img.set_pixel(x, y, Color.from_hsv(tc.h, tc.s * clampf(c.s * 1.3, 0.0, 1.0), clampf(tc.v * (c.v / 0.85), 0.0, 1.0), c.a))
	return ImageTexture.create_from_image(img)
