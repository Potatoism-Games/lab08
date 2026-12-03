# 문어 스킨 그림. 값(이름·가격·이펙트 색 등)은 skin_table.gd, 가만히 있을 때 연기는 skin_idle.gd.
# 스킨 그림은 완성된 도트 그림 세 장(assets/sprites/octo_px/skins/<id>_<front|side|back>.png)이고,
# 그림이 없는 스킨(기본·해적)은 기본 문어 그림을 쓴다. 해적만 모자·안대를 코드로 얹는다.
# 수분이 마르는 표현, 늘어남·찌그러짐은 board 가 이 텍스처와 소품을 같은 변환 안에서 그린다.
#
# 스킨 수가 늘어도 느려지지 않게: 그림은 처음 쓸 때 불러오고(픽셀 계산 없음), 스킨 화면을 닫으면
# 고른 스킨 것만 남긴다 (keep_only). 새 스킨 넣는 법: docs/octopus/05-SKINS.md
extends RefCounted

const PX = preload("res://src/render/px_draw.gd")
const SkinIdle = preload("res://src/game/skin_idle.gd")
const Table = preload("res://src/game/skin_table.gd")
const LIST := Table.LIST
const ART := "res://assets/sprites/octo_px/"

const INK := Color("#1b1626")
const EYES := {"front": [Vector2(0.335, 0.42), Vector2(0.675, 0.42)], "side": [Vector2(0.67, 0.41)], "back": []}

static var _cache := {}  # id -> { 이름: Texture2D (없으면 null) }
static var _q := 1.0  # 소품 도트 한 칸 (= 문어 스프라이트 도트 한 칸, draw_props 가 정한다)


static func get_skin(id: String) -> Dictionary:
	for s in LIST:
		if s["id"] == id:
			return s
	return LIST[0]


static func _view(name: String) -> String:
	if name.ends_with("_side"):
		return "side"
	if name.ends_with("_back"):
		return "back"
	return "front"


## 스킨을 입힌 문어 텍스처 (name 예: "octo/octo_front"). 처음 한 번 불러오고 기억한다
static func tex(name: String, id: String) -> Texture2D:
	var mine: Dictionary = _cache.get_or_add(id, {})
	if not mine.has(name):
		var own := ART + "skins/%s_%s.png" % [id, _view(name)]
		mine[name] = load(own if ResourceLoader.exists(own) else ART + name.trim_prefix("octo/") + ".png")
	return mine[name]


## 미리 구워 둔 그림 (tools/bake_skins.gd): what = "front_dry", "puddle" 등. 아직 안 구웠으면 null
static func baked(id: String, what: String) -> Texture2D:
	var mine: Dictionary = _cache.get_or_add(id, {})
	if not mine.has(what):
		var p := ART + "skins_baked/%s_%s.png" % [id, what]
		mine[what] = load(p) if ResourceLoader.exists(p) else null
	return mine[what]


## 이 스킨 것만 남기고 그림을 놓아준다 (스킨 화면을 닫을 때)
static func keep_only(id: String) -> void:
	for k in _cache.keys():
		if k != id:
			_cache.erase(k)


# ---------- 소품 (코드로 그림) ----------

## 판 위 문어 소품과 연기. 발(아래 가운데)이 (0,0)인 지역 좌표에서 그린다 (board 가 _xf 로 늘이기·회전을 이미 걸었음).
## name = 스프라이트 이름, h = 그린 높이, w = 그린 너비, flip = 좌우 뒤집힘.
## still = 멈춘 뒤 지난 ms (가만히 있을 때 스킨 연기, skin_idle.gd). -2 = 미리보기 (시계 값으로 계속 되풀이), 음수 = 연기 없음
static func draw_props(ci: CanvasItem, id: String, name: String, h: float, w: float, flip: bool, ts: float, alpha := 1.0, origin := Vector2.ZERO, still := -2.0) -> void:
	# 소품도 문어 스프라이트와 같은 도트 격자: 도트 한 칸 = 그린 높이 / 스프라이트 도트 수
	var bt := tex(name, id)
	_q = h / float(bt.get_height()) if bt != null else maxf(1.0, h / 26.0)
	if id == "pirate":
		var fx := -1.0 if flip else 1.0
		var P := func(u: float, v: float) -> Vector2:
			return origin + Vector2((u - 0.5) * w * fx, -(1.0 - v) * h)
		_pirate(ci, _view(name), P, h, alpha)
	if alpha >= 1.0:
		SkinIdle.draw(ci, id, _view(name), bt, h, flip, origin, ts if still == -2.0 else still)


## 몸을 숨긴 박자(닌자 연기·흉내문어 변신)에 연기 그림만
static func draw_idle(ci: CanvasItem, id: String, name: String, h: float, flip: bool, origin: Vector2, still: float) -> void:
	var bt := tex(name, id)
	if bt != null:
		SkinIdle.draw(ci, id, _view(name), bt, h, flip, origin, still)


static func _pirate(ci: CanvasItem, view: String, P: Callable, s: float, alpha: float) -> void:
	var black := Color("#23202a", alpha)
	var gold := Color("#f2c14e", alpha)
	# 삼각 모자: 머리 꼭대기에 납작한 사다리꼴 + 가운데 솟은 부분
	var l: Vector2 = P.call(0.14, 0.12)
	var r: Vector2 = P.call(0.86, 0.12)
	var poly := PackedVector2Array([l, P.call(0.3, -0.12), P.call(0.5, -0.04), P.call(0.7, -0.12), r, P.call(0.5, 0.17)])
	_fill(ci, poly, black)
	var ring := poly.duplicate()
	ring.append(poly[0])
	_poly(ci, ring, gold, maxf(1.2, s * 0.022))
	if view != "back":
		# 해골 표시
		var sk: Vector2 = P.call(0.5 + (0.0 if view == "front" else 0.08), 0.04)
		_disc(ci, sk, s * 0.035, Color("#f7f5ef", alpha))
		_disc(ci, sk + Vector2(-s * 0.012, 0), s * 0.008, black)
		_disc(ci, sk + Vector2(s * 0.012, 0), s * 0.008, black)
	# 안대: 앞모습은 오른쪽 눈, 옆모습은 보이는 눈
	var eyes: Array = EYES[view]
	if not eyes.is_empty():
		var e: Vector2 = eyes[eyes.size() - 1]
		var ec: Vector2 = P.call(e.x, e.y)
		_line(ci, P.call(0.18, 0.3), P.call(0.86, 0.5) if view == "front" else P.call(0.9, 0.44), black, maxf(1.5, s * 0.025))
		_ellipse(ci, ec, s * 0.075, s * 0.065, black)
	elif view == "back":
		_line(ci, P.call(0.18, 0.3), P.call(0.82, 0.32), black, maxf(1.5, s * 0.025))


static func _ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	PX.ellipse(ci, _q, c, rx, ry, col)


# 격자 도구 (px_draw.gd). draw_* 와 같은 인자 순서, 도트 한 칸 = _q
static func _line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w := -1.0) -> void:
	PX.line(ci, _q, a, b, col, w)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := -1.0) -> void:
	PX.polyline(ci, _q, pts, col, w)


static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	PX.fill(ci, _q, pts, col)


static func _disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	PX.disc(ci, _q, c, r, col)


## 스킨 고르기 카드·결과 마스코트용 미리보기: 문어 앞모습을 center 에 size 크기로.
## dot > 0 이면 도트 한 칸을 dot 의 정수 배로 맞춘다 (판과 같은 도트 크기로 보이게)
static func draw_preview(ci: CanvasItem, id: String, center: Vector2, size: float, dot := 0.0) -> void:
	var name := "octo/octo_front"
	var t := tex(name, id)
	if t == null:
		return
	var ts := t.get_size()
	# 크기는 기본 문어 그림 기준으로 정한다 (모자·헬멧 때문에 높은 스킨 그림도 몸은 같은 크기로)
	var base := tex(name, "classic")
	var bs: Vector2 = base.get_size() if base != null else ts
	var hb := size * minf(1.0, bs.y / bs.x)
	var h := hb * ts.y / bs.y
	if dot > 0.0:
		h = ts.y * dot * maxf(1.0, roundf(hb / bs.y / dot))
	var w := h * ts.x / ts.y
	var foot := center + Vector2(0, h / 2.0)
	if dot > 0.0:
		var px := h / ts.y
		foot = ((foot - Vector2(w / 2.0, 0)) / px).round() * px + Vector2(w / 2.0, 0)
	ci.draw_texture_rect(t, Rect2(foot - Vector2(w / 2.0, h), Vector2(w, h)), false)
	# 소품은 지금 변환을 건드리지 않고 발 위치를 원점으로 넘겨 그린다 (결과 카드 마스코트는 회전 변환 안에서 부름)
	draw_props(ci, id, name, h, w, false, Time.get_ticks_msec(), 1.0, foot)
