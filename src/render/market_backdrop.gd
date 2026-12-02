# 어시장 방의 판 둘레 배경 (판 밖 화면 전체): 젖은 콘크리트 바닥, 판 테두리 턱,
# 위쪽(HUD 뒤~판 위) 구역 장식, 아래쪽 소품과 부두·바다. 구역(level "floor")마다 다르게:
#   M1 활어 골목: 줄무늬 차양 + 전구 줄 + 가격표, 활어 수조 불빛, 상자 더미
#   M2 얼음 창고: 서리 낀 천장 + 고드름, 형광등, 얼음 통
#   M3 경매장: 갓 전등 세 개 + 경매 칠판, 스티로폼 상자 줄
#   그 밖(M4·M5 등)은 M1 모습.
#
# board 의 자식이지만 top_level 이라 판 흔들림·클리어 줌의 clip 을 타지 않는다. z_index -1 로
# UI 배경(main.gd 의 bg·grain, z -2)보다 위, HUD·버튼·판(z 0)보다 아래에 그려진다.
# 그리기 명령은 방·칸 크기·판 위치·화면 크기가 바뀔 때만 다시 만든다 (static_layer 처럼).
# 움직이는 것(전구 깜빡임, 물방울, 바다 물결)은 자식 _Ambient 가 12fps 로 조금만 그린다.
extends Node2D

const GRID := 32.0

const AREAS := {
	"M1": {"base": Color("#192023"), "slab": Color("#1d2427"), "seam": Color("#101517"), "speck": Color("#2a3236"),
		"sheen": Color("#ffcf6a"), "light": Color("#ffcf6a"), "ceiling": Color("#141a1c")},
	"M2": {"base": Color("#132029"), "slab": Color("#16252f"), "seam": Color("#0b151b"), "speck": Color("#24394a"),
		"sheen": Color("#bfe8ff"), "light": Color("#d8f4ff"), "ceiling": Color("#1b3140")},
	"M3": {"base": Color("#1f1b19"), "slab": Color("#24201d"), "seam": Color("#13100f"), "speck": Color("#332d29"),
		"sheen": Color("#ffe2a0"), "light": Color("#ffe2a0"), "ceiling": Color("#161210")},
}
const INK := Color("#0c0e10")
const AWN_RED := Color("#8e2a30")
const AWN_WHITE := Color("#b9b2a6")
const WOOD := [Color("#4a2f1c"), Color("#6e4828"), Color("#8f6236")]
const CRATE := [Color("#122e56"), Color("#1d4682"), Color("#2f62a6")]
const STYRO := [Color("#8f9aa4"), Color("#b9c3cb"), Color("#d6dde2")]
const ICE := [Color("#6f9fb4"), Color("#a6d4e4"), Color("#e2f5fb")]
const SEA := [Color("#06141c"), Color("#0b2431"), Color("#14394a")]
const DOCK := [Color("#2a2019"), Color("#3a2c21")]
const HUD_H := 112.0  # 화면 위 HUD 높이 (논리 px). 장식은 그 아래부터 판 위까지에

var L
var S := 40.0
var area := "M1"
var reduce_motion := false
var _key := []
var _q := 1.0
var _v := Rect2i()  # 화면 전체 (도트, 판 왼쪽 위 = 0,0)
var _bw := 0
var _bh := 0
# 움직이는 장식 자리 (도트). _Ambient 가 읽는다
var bulbs: Array = []  # Vector2i
var drips: Array = []  # Vector2i: 물방울이 떨어지기 시작하는 곳
var lamps: Array = []  # Vector2i: 갓 전등 아래 끝
var sea := Rect2i()
var _amb: Node2D


class _Ambient:
	extends Node2D
	var bd  # 부모 (market_backdrop)
	var _acc := 0.0
	var tick := 0

	func _process(delta: float) -> void:
		if bd.reduce_motion or not is_visible_in_tree():
			return
		_acc += delta
		if _acc >= 1.0 / 12.0:
			_acc = 0.0
			tick += 1
			queue_redraw()

	func _draw() -> void:
		bd._draw_ambient(self, tick)


func _ready() -> void:
	top_level = true
	z_index = -1
	_amb = _Ambient.new()
	_amb.bd = self
	add_child(_amb)


## 판 위치·크기와 방이 같으면 아무것도 안 한다. xf = 판 왼쪽 위(흔들림 없음)의 전역 변환
func sync(level, s: float, xf: Transform2D, view: Rect2, rm: bool) -> void:
	reduce_motion = rm
	global_transform = xf
	var key := [level, s, xf, view]
	if key == _key:
		return
	_key = key
	L = level
	S = s
	_q = S / GRID
	area = String(L.def.get("floor", "M1"))
	if not AREAS.has(area):
		area = "M1"
	var inv := xf.affine_inverse()
	var a := inv * view.position
	var b := inv * view.end
	_v = Rect2i(floori(a.x / _q) - 1, floori(a.y / _q) - 1, ceili((b.x - a.x) / _q) + 3, ceili((b.y - a.y) / _q) + 3)
	_bw = L.w * 32
	_bh = L.h * 32
	queue_redraw()
	_amb.queue_redraw()


func _r(ci: CanvasItem, x: int, y: int, w: int, h: int, col: Color) -> void:
	if w > 0 and h > 0:
		ci.draw_rect(Rect2(x * _q, y * _q, w * _q, h * _q), col)


static func _h(x: int, y: int, k: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) % 1000


## 반투명은 체커 디더 (도트 그림이 뭉개지지 않게)
func _dither(ci: CanvasItem, x: int, y: int, w: int, h: int, col: Color, phase := 0) -> void:
	for yy in h:
		var off := (yy + y + phase) % 2
		var xx := off
		while xx < w:
			_r(ci, x + xx, y + yy, 1, 1, col)
			xx += 2


func _draw() -> void:
	if L == null:
		return
	var A: Dictionary = AREAS[area]
	var top := int(_v.position.y)
	var bot := int(_v.end.y)
	var lft := int(_v.position.x)
	var rgt := int(_v.end.x)
	draw_rect(Rect2(Vector2(lft, top) * _q, Vector2(rgt - lft, bot - top) * _q), A["base"])
	_floor(A, lft, top, rgt, bot)
	var m := ceili(8.0 / _q)  # static_layer 가 판 둘레에 칠하는 8px 여백
	var hud := top + ceili(HUD_H / _q)
	var gap_top := -m - 6  # 판 위 테두리 바깥
	var gap_bot := _bh + m + 6
	bulbs.clear()
	drips.clear()
	lamps.clear()
	match area:
		"M2":
			_top_m2(A, lft, rgt, top, hud, gap_top)
		"M3":
			_top_m3(A, lft, rgt, top, hud, gap_top)
		_:
			_top_m1(A, lft, rgt, top, hud, gap_top)
	_bottom(A, lft, rgt, gap_bot, bot)
	_frame(m)


## 판 테두리 턱: 판 여백(8px) 바깥에 검은 선 + 콘크리트 턱(윗면 밝게) + 아래쪽 그림자
func _frame(m: int) -> void:
	var x0 := -m - 3
	var y0 := -m - 3
	var w := _bw + (m + 3) * 2
	var h := _bh + (m + 3) * 2
	_dither(self, x0 + 2, y0 + h, w, 4, Color(0, 0, 0, 1))  # 아래 그림자
	_r(self, x0 + 2, y0 + h, w, 2, Color("#07090a"))
	_r(self, x0 - 1, y0 - 1, w + 2, h + 2, INK)
	_r(self, x0, y0, w, h, Color("#3c4448"))
	_r(self, x0, y0, w, 1, Color("#5d686d"))
	_r(self, x0, y0, 1, h, Color("#4f595e"))
	_r(self, x0, y0 + h - 1, w, 1, Color("#272d30"))
	_r(self, x0 + w - 1, y0, 1, h, Color("#2c3336"))
	# 턱 안쪽 이음매 (칸마다 짧은 금)
	for k in range(0, w, 32):
		_r(self, x0 + k, y0, 1, 3, Color("#2c3336"))
		_r(self, x0 + k, y0 + h - 3, 1, 3, Color("#2c3336"))
	for k in range(0, h, 32):
		_r(self, x0, y0 + k, 3, 1, Color("#2c3336"))
		_r(self, x0 + w - 3, y0 + k, 3, 1, Color("#2c3336"))


## 판 밖 바닥: 판 격자에 맞춘 2×2 칸 콘크리트 판 + 골재 점 + 젖은 반사
func _floor(A: Dictionary, lft: int, top: int, rgt: int, bot: int) -> void:
	var sx := floori(float(lft) / 64.0) * 64
	var sy := floori(float(top) / 64.0) * 64
	for y in range(sy, bot, 64):
		for x in range(sx, rgt, 64):
			if (x / 64 + y / 64) % 2 == 0:
				_r(self, x, y, 64, 64, A["slab"])
			_r(self, x, y, 64, 1, A["seam"])
			_r(self, x, y, 1, 64, A["seam"])
			for k in 6:
				var hh := _h(x, y, k)
				_r(self, x + 3 + hh % 58, y + 3 + (hh / 58) % 58, 1 + int(k % 3 == 0), 1, A["speck"])
			if _h(x, y, 9) % 3 == 0:
				# 물 고인 자리: 짙은 덩어리 + 위 조명 반사 한 줄
				var cx := x + 8 + _h(x, y, 10) % 30
				var cy := y + 10 + _h(x, y, 11) % 36
				var w := 14 + _h(x, y, 12) % 14
				var wet: Color = A["seam"].lerp(A["base"], 0.4)
				_r(self, cx + 3, cy, w - 6, 1, wet)
				_r(self, cx, cy + 1, w, 3, wet)
				_r(self, cx + 2, cy + 4, w - 4, 1, wet)
				_r(self, cx + 3, cy + 2, 4, 1, Color(A["sheen"], 0.55))
				_r(self, cx + w - 5, cy + 3, 2, 1, Color(A["sheen"], 0.35))


# ---------- 위쪽 장식 ----------

func _awning_band(lft: int, rgt: int, y0: int, h: int, dim: float) -> void:
	for x in range(lft - posmod(lft, 8), rgt, 8):
		var red := posmod(x / 8, 2) == 0
		var col: Color = (AWN_RED if red else AWN_WHITE).darkened(dim)
		_r(self, x, y0, 8, h, col)
		# 물결 끝단
		_r(self, x + 1, y0 + h, 6, 2, col.darkened(0.15))
		_r(self, x + 2, y0 + h + 2, 4, 1, col.darkened(0.3))
	_r(self, lft, y0 + h - 1, rgt - lft, 1, Color(0, 0, 0, 0.35))


## 늘어진 전선 위의 점들 (포물선). 반환: 전선 위 점 목록
func _wire(lft: int, rgt: int, y: int, sag: int, col: Color) -> Array:
	var pts: Array = []
	var w := float(rgt - lft)
	for x in range(lft, rgt):
		var t := (x - lft) / w
		var yy := y + int(round(4.0 * sag * t * (1.0 - t)))
		_r(self, x, yy, 1, 1, col)
		pts.append(Vector2i(x, yy))
	return pts


func _top_m1(A: Dictionary, lft: int, rgt: int, top: int, hud: int, gap_top: int) -> void:
	# HUD 뒤: 맞은편 좌판의 줄무늬 차양 (어둡게 눌러 글자가 잘 읽히게)
	_r(self, lft, top, rgt - lft, hud - top - 10, A["ceiling"])
	_awning_band(lft, rgt, hud - 26, 14, 0.55)
	# 판 위 빈자리: 전구 줄 + 매달린 가격표
	var wy := hud + maxi(6, (gap_top - hud) / 3)
	var pts := _wire(lft, rgt, wy, maxi(4, (gap_top - wy) / 3), Color("#0a0a0a"))
	var i := 0
	for x in range(lft + 12, rgt - 6, 22):
		var p: Vector2i = pts[clampi(x - lft, 0, pts.size() - 1)]
		if i % 2 == 0:
			bulbs.append(p + Vector2i(0, 2))
			_bulb(p + Vector2i(0, 2), A["light"], true)
		else:
			_tag(p, i)
		i += 1
	# 차양 끝에서 떨어지는 물방울 자리
	for k in 3:
		drips.append(Vector2i(lft + 30 + k * 97 % maxi(1, rgt - lft - 60), hud - 9))


func _bulb(p: Vector2i, col: Color, on: bool) -> void:
	_r(self, p.x - 1, p.y - 1, 3, 1, Color("#2a2a2a"))
	_r(self, p.x - 2, p.y, 5, 4, INK)
	_r(self, p.x - 1, p.y, 3, 3, col if on else col.darkened(0.6))
	_r(self, p.x - 1, p.y, 1, 1, Color.WHITE if on else col.darkened(0.3))
	if on:
		_dither(self, p.x - 4, p.y - 1, 9, 7, Color(col, 1.0), 1)
		_r(self, p.x - 1, p.y, 3, 3, col)
		_r(self, p.x - 1, p.y, 1, 1, Color.WHITE)


func _tag(p: Vector2i, i: int) -> void:
	# 줄에 매단 가격표: 끈 + 흰 종이 + 빨간 글씨 흉내
	_r(self, p.x, p.y, 1, 4, Color("#0a0a0a"))
	_r(self, p.x - 5, p.y + 4, 11, 8, INK)
	_r(self, p.x - 4, p.y + 5, 9, 6, Color("#e9e2d2"))
	_r(self, p.x - 3, p.y + 6, 2 + i % 3, 2, Color("#b8323a"))
	_r(self, p.x, p.y + 6, 3, 2, Color("#b8323a"))
	_r(self, p.x - 3, p.y + 9, 7, 1, Color("#8a8070"))


func _top_m2(A: Dictionary, lft: int, rgt: int, top: int, hud: int, gap_top: int) -> void:
	# 서리 낀 천장 + 고드름
	var cy := hud - 12
	_r(self, lft, top, rgt - lft, cy - top, A["ceiling"])
	_dither(self, lft, cy - 4, rgt - lft, 4, ICE[0])
	_r(self, lft, cy, rgt - lft, 2, ICE[1])
	for x in range(lft, rgt, 5):
		var hh := _h(x, 3, 1)
		var ln := 2 + hh % 9
		if hh % 3 == 0:
			continue
		_r(self, x, cy + 2, 2, ln, ICE[1])
		_r(self, x, cy + 2, 1, ln, ICE[2])
		_r(self, x + 1, cy + 2 + ln, 1, 1, ICE[0])
		if ln >= 8:
			drips.append(Vector2i(x + 1, cy + 3 + ln))
	# 형광등 (차가운 흰빛)
	var ty := hud + maxi(8, (gap_top - hud) / 2) - 2
	var tw := mini(rgt - lft - 40, 150)
	var tx := (lft + rgt) / 2 - tw / 2
	_r(self, tx + 6, cy + 2, 1, ty - cy - 2, Color("#0a0a0a"))
	_r(self, tx + tw - 7, cy + 2, 1, ty - cy - 2, Color("#0a0a0a"))
	_dither(self, tx - 6, ty - 3, tw + 12, 10, Color(A["light"], 1.0))
	_r(self, tx - 1, ty - 1, tw + 2, 5, INK)
	_r(self, tx, ty, tw, 3, A["light"])
	_r(self, tx, ty, tw, 1, Color.WHITE)
	bulbs.append(Vector2i(tx, ty))  # 깜빡임 자리 (형광등 왼쪽 끝)
	# 판 위 모서리 서리
	for k in 14:
		var hh2 := _h(k, 5, 2)
		_r(self, lft + hh2 % 26, gap_top - 2 - (hh2 / 26) % 10, 1, 1, ICE[1])
		_r(self, rgt - 1 - hh2 % 26, gap_top - 2 - (hh2 / 26) % 10, 1, 1, ICE[1])


func _top_m3(A: Dictionary, lft: int, rgt: int, top: int, hud: int, gap_top: int) -> void:
	_r(self, lft, top, rgt - lft, hud - top - 8, A["ceiling"])
	_r(self, lft, hud - 9, rgt - lft, 2, Color("#2c2520"))
	# 가운데 경매 칠판: 줄마다 생선 그림 + 노란 숫자 흉내
	var mid := (lft + rgt) / 2
	var bw := 64
	var bh := mini(30, maxi(18, gap_top - hud - 10))
	var by := hud - 4
	_r(self, mid - bw / 2 - 2, by - 2, bw + 4, bh + 4, Color("#5a3a22"))
	_r(self, mid - bw / 2 - 1, by - 1, bw + 2, bh + 2, INK)
	_r(self, mid - bw / 2, by, bw, bh, Color("#1e3a2c"))
	for row in range((bh - 4) / 7):
		var ry := by + 3 + row * 7
		_r(self, mid - bw / 2 + 4, ry + 1, 8, 3, Color("#b6ccde"))
		_r(self, mid - bw / 2 + 12, ry, 2, 5, Color("#6888aa"))
		for d in 4:
			if _h(row, d, 7) % 4 != 0:
				_r(self, mid + 2 + d * 6, ry, 4, 5, Color("#ffd166"))
				_r(self, mid + 3 + d * 6, ry + 1, 2, 3, Color("#1e3a2c"))
	# 갓 전등 두 개 (칠판 양옆) + 빛 고깔
	for lx in [lft + (mid - lft) / 2 - 8, mid + (rgt - mid) / 2 + 8]:
		var ly := hud + maxi(6, (gap_top - hud) / 2) - 6
		_r(self, lx, hud - 8, 1, ly - hud + 8, Color("#0a0a0a"))
		_r(self, lx - 7, ly, 15, 5, INK)
		_r(self, lx - 6, ly, 13, 4, Color("#2f5a3c"))
		_r(self, lx - 6, ly, 13, 1, Color("#4e8a5c"))
		_r(self, lx - 2, ly + 5, 5, 2, A["light"])
		lamps.append(Vector2i(lx, ly + 6))
		# 빛 고깔 (아래로 퍼지는 디더)
		var depth := mini(gap_top - ly - 6, 40)
		for k in range(2, depth, 2):
			var hw := 2 + k / 2
			_dither(self, lx - hw, ly + 6 + k, hw * 2 + 1, 1, Color(A["light"], 1.0), k / 2)


# ---------- 아래쪽 ----------

func _bottom(A: Dictionary, lft: int, rgt: int, gap_bot: int, bot: int) -> void:
	# 맨 아래: 부두 널빤지 + 어두운 바다
	var sea_h := 22
	var sy := bot - sea_h
	var dy := sy - 10
	if dy > gap_bot + 24:
		_r(self, lft, dy, rgt - lft, 10, DOCK[1])
		for x in range(lft - posmod(lft, 24), rgt, 24):
			_r(self, x, dy, 1, 10, DOCK[0])
		_r(self, lft, dy, rgt - lft, 1, Color("#56432f"))
		_r(self, lft, dy + 9, rgt - lft, 1, Color("#120d0a"))
		for x in range(lft - posmod(lft, 24) + 4, rgt, 24):
			_r(self, x, dy + 3, 1, 1, Color("#7a6a55"))  # 못
		_r(self, lft, sy, rgt - lft, sea_h, SEA[1])
		_r(self, lft, sy, rgt - lft, 3, SEA[0])
		sea = Rect2i(lft, sy, rgt - lft, sea_h)
	else:
		sea = Rect2i()
		dy = bot
	# 판 아래 양쪽 소품 (판과 부두 사이)
	var room := dy - gap_bot
	if room < 20:
		return
	var py := gap_bot + mini(room - 2, 34)  # 소품 바닥선
	match area:
		"M2":
			_ice_bin(lft + 6, py)
			_ice_bin(rgt - 40, py)
		"M3":
			_styro_row(lft + 4, py, 3)
			_styro_row(rgt - 4 - 3 * 24, py, 3)
		_:
			_fish_tank(lft + 6, py)
			_crates(rgt - 52, py)


func _fish_tank(x: int, base: int) -> void:
	var w := 40
	var h := 22
	var y := base - h
	_dither(self, x - 4, y - 4, w + 8, h + 8, Color("#1c6f8f"))  # 수조 불빛
	_r(self, x - 1, y - 1, w + 2, h + 2, INK)
	_r(self, x, y, w, h, Color("#596770"))
	_r(self, x + 2, y + 2, w - 4, h - 4, Color("#1a6a96"))
	_r(self, x + 2, y + 2, w - 4, 4, Color("#3aa0c8"))
	_r(self, x + 2, y + 2, w - 4, 1, Color("#9fe0f4"))
	for f in 2:
		var fx := x + 6 + f * 16
		var fy := y + 9 + f * 5
		_r(self, fx, fy, 9, 3, Color("#b6ccde"))
		_r(self, fx, fy, 9, 1, Color("#6888aa"))
		_r(self, fx + 9, fy - 1, 2, 5, Color("#344660"))
		_r(self, fx + 1, fy + 1, 1, 1, INK)
	drips.append(Vector2i(x + w + 1, y + 2))


func _crates(x: int, base: int) -> void:
	for i in 3:
		var cx := x + (i % 2) * 24
		var cy := base - 14 - (i / 2) * 14
		var blue := i != 1
		var c: Array = CRATE if blue else WOOD
		_r(self, cx - 1, cy - 1, 24, 15, INK)
		_r(self, cx, cy, 22, 13, c[1])
		_r(self, cx, cy, 22, 2, c[2])
		_r(self, cx, cy + 11, 22, 2, c[0])
		if blue:
			_r(self, cx + 7, cy + 5, 8, 3, Color("#081a33"))
		else:
			_r(self, cx, cy + 6, 22, 1, c[0])


func _ice_bin(x: int, base: int) -> void:
	var w := 34
	var h := 18
	var y := base - h
	_r(self, x - 1, y - 4, w + 2, h + 5, INK)
	_r(self, x, y, w, h, Color("#2b5f86"))
	_r(self, x, y + h - 3, w, 3, Color("#1d4566"))
	# 넘칠 듯 쌓인 얼음
	for k in 12:
		var hh := _h(x, k, 4)
		var ix := x + 1 + hh % (w - 4)
		var iy := y - 3 + (hh / w) % 4
		_r(self, ix, iy, 3, 2, ICE[1])
		_r(self, ix, iy, 1, 1, ICE[2])
	_r(self, x + 4, y + 7, w - 8, 1, Color("#3d7fae"))
	_dither(self, x - 3, base, w + 6, 2, ICE[0])  # 바닥 서리


func _styro_row(x: int, base: int, n: int) -> void:
	for i in n:
		var bx := x + i * 24
		var by := base - 16
		_r(self, bx - 1, by - 1, 24, 17, INK)
		_r(self, bx, by, 22, 15, STYRO[1])
		_r(self, bx, by, 22, 4, STYRO[2])
		_r(self, bx, by + 13, 22, 2, STYRO[0])
		_r(self, bx, by + 7, 22, 1, Color("#2f62a6"))
		# 낙찰 가격표
		_r(self, bx + 7, by - 5, 8, 6, INK)
		_r(self, bx + 8, by - 4, 6, 4, Color("#ffd166"))
		_r(self, bx + 9, by - 3, 1 + i % 3, 2, Color("#b8323a"))


# ---------- 움직이는 것 (12fps, _Ambient 가 부른다) ----------

func _draw_ambient(ci: CanvasItem, tick: int) -> void:
	if L == null or reduce_motion:
		return
	var A: Dictionary = AREAS[area]
	# 전구·형광등 깜빡임: 가끔 하나가 잠깐 어두워진다
	if not bulbs.is_empty() and tick % 40 < 3:
		var b: Vector2i = bulbs[(tick / 40) % bulbs.size()]
		if area == "M2":
			_r(ci, b.x, b.y, 18, 3, Color(A["ceiling"], 0.85))
		else:
			_r(ci, b.x - 1, b.y, 3, 3, Color("#6a5530"))
	# 물방울: 떨어지는 점 하나 + 바닥에 닿으면 작은 튐
	for i in drips.size():
		var d: Vector2i = drips[i]
		var t := (tick + i * 7) % 18
		if t < 8:
			_r(ci, d.x, d.y + t * 2, 1, 2, Color("#a6d4e4"))
		elif t < 10:
			_r(ci, d.x - 1, d.y + 17, 1, 1, Color("#a6d4e4"))
			_r(ci, d.x + 1, d.y + 17, 1, 1, Color("#a6d4e4"))
	# 경매장 전등: 빛이 살짝 일렁임
	for lp in lamps:
		if tick % 24 < 2:
			_r(ci, lp.x - 2, lp.y - 1, 5, 2, Color.WHITE)
	# 바다 물결: 짧은 밝은 줄이 오른쪽으로 흐른다
	if sea.size.x > 0:
		for k in range(0, sea.size.x, 18):
			for row in 3:
				var xx := sea.position.x + posmod(k + tick * (1 + row) + row * 7, sea.size.x)
				var yy := sea.position.y + 5 + row * 6
				_r(ci, xx, yy, 4 - row, 1, SEA[2])
