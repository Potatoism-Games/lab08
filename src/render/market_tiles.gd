# 어시장 챕터(레벨 "theme": "market", docs/octopus/02-RULES-SPEC.md 15절)의 움직이지 않는 칸:
# 젖은 콘크리트 바닥, 벽 = 나무 상자·파란 생선 상자·줄무늬 차양 좌판, 얼음 진열대 I.
# octo_tiles.gd 처럼 static_layer 에 한 번만 그린다 (방·칸 크기·팔레트가 바뀔 때만).
# 문어 버전은 어두운 테마 하나라 색은 여기 상수로 둔다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")
const GRID := 32.0

const CONC_A := Color("#3d4448")
const CONC_B := Color("#394045")
const CONC_SEAM := Color("#23292c")
const CONC_SPECK_HI := Color("#4f585d")
const CONC_SPECK_LO := Color("#30363a")
const WET := Color("#2b3338")
const WET_HI := Color("#7d97a3")
const WOOD := [Color("#5a3820"), Color("#8a5a30"), Color("#b07a44")]
const CRATE := [Color("#173a6c"), Color("#2456a0"), Color("#3e7cc8")]
const AWN_RED := Color("#b8323a")
const AWN_WHITE := Color("#e8e2d6")
const ICE := [Color("#8fbccc"), Color("#c4e4ee"), Color("#eef9fc")]
const FISH := [Color("#344660"), Color("#6888aa"), Color("#b6ccde")]
const MARGIN := Color("#1c1f22")


static func is_market(L) -> bool:
	return L != null and String(L.def.get("theme", "")) == "market"


static func draw_static(ci: CanvasItem, L, S: float, _pal: Dictionary) -> void:
	var m := 8.0
	ci.draw_rect(Rect2(Vector2(-m, -m), Vector2(L.w * S + m * 2, L.h * S + m * 2)), MARGIN)
	for y in L.h:
		for x in L.w:
			var p0 := Vector2(x * S, y * S)
			var t: String = L.rows[y][x]
			if t == "#":
				_wall(ci, L, S, x, y, p0)
			else:
				_floor(ci, L, S, x, y, p0)
				if t == "I":
					_ice(ci, S, x, y, p0)


static func hash3(x: int, y: int, k: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) % 1000


static func _px2(ci: CanvasItem, S: float, p0: Vector2, x: int, y: int, w: int, h: int, col: Color) -> void:
	var q := S / GRID
	ci.draw_rect(Rect2(p0 + Vector2(x * q, y * q), Vector2(w * q, h * q)).abs(), col)


## 젖은 콘크리트: 2×2 칸 한 판(이음매), 골재 점, 가끔 물 고인 얼룩 + 형광등 반사 한 줄
static func _floor(ci: CanvasItem, L, S: float, x: int, y: int, p0: Vector2) -> void:
	ci.draw_rect(Rect2(p0, Vector2(S, S)), CONC_A if (x / 2 + y / 2) % 2 == 0 else CONC_B)
	if x % 2 == 0:
		_px2(ci, S, p0, 0, 0, 1, 32, CONC_SEAM)
	if y % 2 == 0:
		_px2(ci, S, p0, 0, 0, 32, 1, CONC_SEAM)
	for k in 9:
		var h := hash3(x, y, k)
		_px2(ci, S, p0, 2 + h % 28, 2 + (h / 28) % 28, 1, 1, CONC_SPECK_HI if k % 3 == 0 else CONC_SPECK_LO)
	if hash3(x, y, 21) % 3 == 0:
		# 물 고인 얼룩: 가로로 긴 덩어리 세 줄 + 반사
		var cx := 6 + hash3(x, y, 22) % 12
		var cy := 8 + hash3(x, y, 23) % 14
		var w := 8 + hash3(x, y, 24) % 8
		_px2(ci, S, p0, cx + 2, cy, w - 4, 1, WET)
		_px2(ci, S, p0, cx, cy + 1, w, 2, WET)
		_px2(ci, S, p0, cx + 1, cy + 3, w - 3, 1, WET)
		_px2(ci, S, p0, cx + 2, cy + 1, 3, 1, WET_HI)
		_px2(ci, S, p0, cx + w - 3, cy + 2, 1, 1, WET_HI)
	if Rules.tile_at(L, x, y - 1) == "#":
		_px2(ci, S, p0, 0, 0, 32, 4, Color(0, 0, 0, 0.32))
		for k in 16:
			_px2(ci, S, p0, k * 2 + (y % 2), 4, 1, 1, Color(0, 0, 0, 0.32))
	if Rules.tile_at(L, x - 1, y) == "#":
		_px2(ci, S, p0, 0, 0, 2, 32, Color(0, 0, 0, 0.2))


## 벽 칸: 위에서 본 상자 더미·좌판. 아래가 바닥이면 앞면이 보인다 (상자 옆판, 차양은 물결 끝단)
static func _wall(ci: CanvasItem, L, S: float, x: int, y: int, p0: Vector2) -> void:
	var below_floor := Rules.tile_at(L, x, y + 1) != "#"
	var face := 10 if below_floor else 0
	var h := 32 - face
	var kind := hash3(x, y, 2) % 5  # 0·1 나무 상자, 2·3 파란 생선 상자, 4 차양
	if below_floor and y > 0 and hash3(x, y, 7) % 3 == 0:
		kind = 4  # 통로 쪽에 차양이 자주 보이게
	match kind:
		4:
			_awning(ci, S, p0, h, face, x)
		2, 3:
			_crate(ci, S, p0, h, face)
		_:
			_wood(ci, S, p0, h, face, x, y)
	_px2(ci, S, p0, 31, 0, 1, 32, Color(0, 0, 0, 0.55))  # 칸 사이 틈
	if below_floor:
		_px2(ci, S, p0, 0, 31, 32, 1, Color(0, 0, 0, 0.5))


static func _wood(ci: CanvasItem, S: float, p0: Vector2, h: int, face: int, x: int, y: int) -> void:
	ci.draw_rect(Rect2(p0, Vector2(S, S)), WOOD[1])
	# 윗면 널빤지 네 장 (짙은 틈 + 밝은 결 + 못)
	for k in 4:
		var py := k * 8
		if py >= h:
			break
		_px2(ci, S, p0, 0, py, 32, 1, Color(0, 0, 0, 0.6))
		_px2(ci, S, p0, 1, py + 1, 30, 1, WOOD[2])
		_px2(ci, S, p0, 3 + hash3(x, y, k) % 20, py + 4, 6, 1, WOOD[0])
		_px2(ci, S, p0, 2, py + 3, 1, 1, Color("#2a2420"))
		_px2(ci, S, p0, 29, py + 3, 1, 1, Color("#2a2420"))
	_px2(ci, S, p0, 0, 0, 1, h, WOOD[2])
	if face > 0:
		_px2(ci, S, p0, 0, h, 32, 1, WOOD[2])
		_px2(ci, S, p0, 0, h + 1, 32, face - 1, WOOD[0])
		_px2(ci, S, p0, 0, h + 5, 32, 1, Color(0, 0, 0, 0.5))
		_px2(ci, S, p0, 3, h + 1, 2, face - 1, WOOD[1])
		_px2(ci, S, p0, 27, h + 1, 2, face - 1, WOOD[1])


static func _crate(ci: CanvasItem, S: float, p0: Vector2, h: int, face: int) -> void:
	ci.draw_rect(Rect2(p0, Vector2(S, S)), CRATE[1])
	# 윗면: 테두리 + 격자 바닥 (구멍 = 짙은 칸) + 생선 한 마리 엿보임
	_px2(ci, S, p0, 0, 0, 32, 2, CRATE[2])
	_px2(ci, S, p0, 0, 0, 2, h, CRATE[2])
	_px2(ci, S, p0, 30, 0, 2, h, CRATE[0])
	for gy in range(5, h - 3, 5):
		for gx in range(5, 28, 5):
			_px2(ci, S, p0, gx, gy, 3, 2, CRATE[0])
	if h >= 20:
		_px2(ci, S, p0, 8, 10, 12, 3, FISH[1])
		_px2(ci, S, p0, 8, 12, 12, 1, FISH[2])
		_px2(ci, S, p0, 20, 9, 3, 5, FISH[0])
		_px2(ci, S, p0, 10, 10, 1, 1, Color.BLACK)
	if face > 0:
		_px2(ci, S, p0, 0, h, 32, 1, CRATE[2])
		_px2(ci, S, p0, 0, h + 1, 32, face - 1, CRATE[0])
		_px2(ci, S, p0, 11, h + 3, 10, 3, Color("#0c1e38"))  # 손잡이 구멍


static func _awning(ci: CanvasItem, S: float, p0: Vector2, h: int, face: int, x: int) -> void:
	# 위에서 본 줄무늬 천막 (칸마다 줄 위치를 이어지게 x 로 맞춘다)
	for k in 8:
		_px2(ci, S, p0, k * 4, 0, 4, h, AWN_RED if (k + x * 8) % 2 == 0 else AWN_WHITE)
	_px2(ci, S, p0, 0, 0, 32, 1, Color(1, 1, 1, 0.25))
	for k in 4:
		_px2(ci, S, p0, 0, 6 + k * 7, 32, 1, Color(0, 0, 0, 0.12))
	if face > 0:
		# 늘어진 끝단: 물결 모양으로 줄 4개, 아래는 그림자
		for k in 8:
			var col := AWN_RED if (k + x * 8) % 2 == 0 else AWN_WHITE
			_px2(ci, S, p0, k * 4, h, 4, face - 4, col.darkened(0.18))
			_px2(ci, S, p0, k * 4 + 1, h + face - 4, 2, 2, col.darkened(0.3))
		_px2(ci, S, p0, 0, h + face - 2, 32, 2, Color(0, 0, 0, 0.35))


## 얼음 진열대: 나무 틀 안 잘게 부순 얼음 + 생선 두 마리. 반짝임은 board_market 이 그린다
static func _ice(ci: CanvasItem, S: float, x: int, y: int, p0: Vector2) -> void:
	# 나무 틀 (검은 테두리 + 밝은 윗턱)
	_px2(ci, S, p0, 1, 2, 30, 29, Color.BLACK)
	_px2(ci, S, p0, 2, 3, 28, 27, WOOD[1])
	_px2(ci, S, p0, 2, 3, 28, 1, WOOD[2])
	# 잘게 부순 얼음: 파르스름한 바탕에 3×2 덩어리 (밝은 윗면 + 그늘 한 줄)
	_px2(ci, S, p0, 4, 5, 24, 21, ICE[0])
	for gy in 7:
		for gx in 6:
			var hh := hash3(x * 8 + gx, y * 8 + gy, 41)
			var bx := 4 + gx * 4 + (gy % 2) * 2 - hh % 2
			var by := 5 + gy * 3
			if bx > 25:
				continue
			_px2(ci, S, p0, bx, by, 3, 2, ICE[1])
			_px2(ci, S, p0, bx, by, 1 + hh % 2, 1, ICE[2])
	# 얼음 위 생선 한 마리 (비스듬히 누움): 등 짙게, 배 은색, 빨간 아가미, 꼬리
	var fy := 12 + hash3(x, y, 3) % 4
	_px2(ci, S, p0, 6, fy - 1, 15, 1, Color.BLACK)
	_px2(ci, S, p0, 5, fy, 17, 4, Color.BLACK)
	_px2(ci, S, p0, 6, fy + 4, 15, 1, Color.BLACK)
	_px2(ci, S, p0, 6, fy, 15, 2, FISH[1])
	_px2(ci, S, p0, 6, fy + 2, 15, 2, FISH[2])
	_px2(ci, S, p0, 9, fy, 10, 1, FISH[0])
	_px2(ci, S, p0, 8, fy + 1, 1, 2, Color("#c8404a"))
	_px2(ci, S, p0, 7, fy + 1, 1, 1, Color.BLACK)
	_px2(ci, S, p0, 22, fy - 2, 2, 3, Color.BLACK)
	_px2(ci, S, p0, 22, fy + 3, 2, 3, Color.BLACK)
	_px2(ci, S, p0, 21, fy - 1, 2, 2, FISH[0])
	_px2(ci, S, p0, 21, fy + 3, 2, 2, FISH[0])
	# 앞 턱
	_px2(ci, S, p0, 2, 26, 28, 4, WOOD[0])
	_px2(ci, S, p0, 2, 26, 28, 1, WOOD[2])
