# 문어 버전 판의 움직이지 않는 부분: 판 뒤 판때기, 바닥 타일, 벽 (32×32 도트 격자).
# 콘셉트(F 픽셀 저녁): 큰 베이지 타일 + 짙은 줄눈, 청록 금속 벽판.
# 방(L)·칸 크기(S)·팔레트만 보고 그리므로 board 가 매 프레임 다시 그리지 않고
# static_layer.gd 가 바뀔 때만 한 번 그려 둔다. 물웅덩이·수조·배수구처럼 상태에 따라
# 바뀌는 것은 board._octo_tile_dynamic 이 그린다.
extends RefCounted

const Rules = preload("res://src/core/rules.gd")
const MarketTiles = preload("res://src/render/market_tiles.gd")
const GRID := 32.0


static func draw_static(ci: CanvasItem, L, S: float, pal: Dictionary) -> void:
	if MarketTiles.is_market(L):
		MarketTiles.draw_static(ci, L, S, pal)  # 어시장 챕터
		return
	var m := 8.0
	ci.draw_rect(Rect2(Vector2(-m, -m), Vector2(L.w * S + m * 2, L.h * S + m * 2)), pal["wall_dark"])
	for y in L.h:
		for x in L.w:
			var p0 := Vector2(x * S, y * S)
			if L.rows[y][x] == "#":
				_wall(ci, L, S, pal, x, y, p0)
			else:
				_floor(ci, L, S, pal, x, y, p0)


static func hash3(x: int, y: int, k: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663) ^ (k * 83492791)) % 1000


## 32 도트 격자 사각형 (타일 안 좌표)
static func _px2(ci: CanvasItem, S: float, p0: Vector2, x: int, y: int, w: int, h: int, col: Color) -> void:
	var q := S / GRID
	ci.draw_rect(Rect2(p0 + Vector2(x * q, y * q), Vector2(w * q, h * q)).abs(), col)


static func _floor(ci: CanvasItem, L, S: float, pal: Dictionary, x: int, y: int, p0: Vector2) -> void:
	var base: Color = pal["floor_a"] if (x + y) % 2 == 0 else pal["floor_b"]
	var hi := base.lightened(0.09)
	var lo := base.darkened(0.07)
	var grout: Color = pal["grout"]
	ci.draw_rect(Rect2(p0, Vector2(S, S)), base)
	# 타일 모서리: 위·왼쪽 밝은 테, 아래·오른쪽 줄눈 (한 칸이 한 장의 큰 타일)
	_px2(ci, S, p0, 1, 1, 30, 1, hi)
	_px2(ci, S, p0, 1, 1, 1, 30, hi)
	_px2(ci, S, p0, 1, 30, 30, 1, lo)
	_px2(ci, S, p0, 30, 1, 1, 30, lo)
	_px2(ci, S, p0, 0, 31, 32, 1, grout)
	_px2(ci, S, p0, 31, 0, 1, 32, grout)
	_px2(ci, S, p0, 0, 0, 32, 1, grout.lightened(0.05))
	_px2(ci, S, p0, 0, 0, 1, 32, grout.lightened(0.05))
	# 얼룩 점 몇 개 (칸마다 다른 자리)
	for k in 5:
		var h := hash3(x, y, k)
		_px2(ci, S, p0, 4 + h % 24, 4 + (h / 24) % 24, 1 + int(h % 3 == 0), 1, lo)
	if hash3(x, y, 9) % 7 == 0:
		# 금 간 타일
		var cx := 6 + hash3(x, y, 10) % 14
		for k in 6:
			_px2(ci, S, p0, cx + k, 8 + k + (k / 3), 1, 1, grout)
	if Rules.tile_at(L, x, y - 1) == "#":
		# 위쪽 벽 그림자: 4줄 진하게 + 1줄 체커 디더
		_px2(ci, S, p0, 0, 0, 32, 4, Color(0, 0, 0, 0.28))
		for k in 16:
			_px2(ci, S, p0, k * 2 + (y % 2), 4, 1, 1, Color(0, 0, 0, 0.28))
	if Rules.tile_at(L, x - 1, y) == "#":
		_px2(ci, S, p0, 0, 0, 2, 32, Color(0, 0, 0, 0.18))


## 벽: 위에서 본 청록 금속판. 아래가 바닥이면 앞면(어두운 판 + 밝은 턱)이 보인다
static func _wall(ci: CanvasItem, L, S: float, pal: Dictionary, x: int, y: int, p0: Vector2) -> void:
	var wall: Color = pal["wall"]
	var top: Color = pal["wall_top"]
	var dark: Color = pal["wall_dark"]
	var below_floor := Rules.tile_at(L, x, y + 1) != "#"
	var right_wall := Rules.tile_at(L, x + 1, y) == "#"
	var left_wall := Rules.tile_at(L, x - 1, y) == "#"
	ci.draw_rect(Rect2(p0, Vector2(S, S)), wall)
	var face := 10 if below_floor else 0
	var h := 32 - face
	# 윗면 판: 테두리 밝게/어둡게, 이웃 벽과 이어지는 쪽은 이음매만
	_px2(ci, S, p0, 0, 0, 32, 1, top)
	_px2(ci, S, p0, 0, 1, 32, 1, top.lerp(wall, 0.5))
	if not left_wall:
		_px2(ci, S, p0, 0, 0, 1, h, top)
	if not right_wall:
		_px2(ci, S, p0, 31, 0, 1, h, dark)
	else:
		_px2(ci, S, p0, 31, 2, 1, h - 3, dark.lerp(wall, 0.4))  # 판 이음매
	if not below_floor:
		_px2(ci, S, p0, 0, 31, 32, 1, dark.lerp(wall, 0.4))
	# 리벳 네 개 (2×2, 밝은 점 하나)
	for rv in [Vector2i(4, 4), Vector2i(26, 4), Vector2i(4, h - 6), Vector2i(26, h - 6)]:
		if rv.y < 3:
			continue
		_px2(ci, S, p0, rv.x, rv.y, 2, 2, dark)
		_px2(ci, S, p0, rv.x, rv.y, 1, 1, top)
	# 가끔 환기구 (짧은 가로줄 세 개)
	if hash3(x, y, 3) % 5 == 0 and h >= 20:
		for k in 3:
			_px2(ci, S, p0, 10, 8 + k * 3, 12, 1, dark)
			_px2(ci, S, p0, 10, 9 + k * 3, 12, 1, top.lerp(wall, 0.6))
	if below_floor:
		# 앞면: 턱(밝은 줄) + 어두운 판 + 아래 그림자 줄
		_px2(ci, S, p0, 0, h, 32, 1, top)
		_px2(ci, S, p0, 0, h + 1, 32, face - 1, dark)
		_px2(ci, S, p0, 0, h + 4, 32, 1, dark.darkened(0.25))
		_px2(ci, S, p0, 0, 31, 32, 1, Color(0, 0, 0, 0.45))
		if hash3(x, y, 5) % 3 == 0:
			_px2(ci, S, p0, 6, h + 2, 3, 1, Color(pal["red"], 0.9))  # 작은 경고등
