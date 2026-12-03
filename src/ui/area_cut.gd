extends Control

## 구역을 다 깨고 "다음 방"을 누르면 나오는 짧은(약 3.8초) 도트 컷: 08이 지금 구역에서 다음 구역으로 건너간다.
## 1부는 배수관으로 한 층 아래로 떨어지고(way "drop"), 2부는 문발을 지나 옆 칸으로 기어간다(way "walk").
## 도착하면 다음 구역에서 배울 것을 슬쩍 보여 주고(hint) 08이 한마디 한다. 장면 데이터는 src/game/story.gd 의 AREA_CUTS.
## 탭·키로 건너뛴다. reduce_motion이면 도착한 그림을 멈춘 채로 보여 준다.
##
## 그림: 장면 도트 하나 = _k px (정수). _world 를 _k 배로 늘려 두고 모두 도트 좌표로 그린다.
## 배경(_back)은 한 번만 그리고, 움직이는 것(_act)만 매 프레임 그린다.

const Skins = preload("res://src/game/skins.gd")
const PX := "res://assets/sprites/octo_px/"
const W := 114            # 패널 크기 (도트)
const H := 150
const FLOOR := 86         # 방 안에서 바닥이 시작하는 높이
const UP_H := 104         # way "drop": 위층 방 높이
const SLAB := 24          # 위층 바닥과 아래층 천장 사이
const GAP := 20           # way "walk": 두 칸 사이 벽
const OX := 34            # 도착한 08의 발 자리 (다음 방 안 좌표)
const OY := 120
const ARRIVE := 1.4       # 다음 구역에 닿는 때 (초)
const DUR := 3.8
const STILL_DUR := 2.6    # reduce_motion
const TAP_LOCK := 0.25    # "다음 방"을 두 번 누른 탭이 컷을 바로 닫지 않게

const INK := Color("#0c0e10")
const ICE := [Color("#6f9fb4"), Color("#a6d4e4"), Color("#e2f5fb")]
const STEEL := [Color("#3b4448"), Color("#8a9499"), Color("#c9d1d6")]
const WATER := [Color("#1795c4"), Color("#5ad6f2"), Color("#d8f7ff")]

## 구역마다 벽·바닥 색: 벽, 벽 이음매, 걸레받이, 바닥 두 색
const LOOK := {
	"B1": ["#1d4f50", "#163d3e", "#102a2b", "#7f7763", "#756d5a"],
	"B2": ["#2b5b55", "#214944", "#17332f", "#8a7f6a", "#7d735f"],
	"B3": ["#24506a", "#1c4056", "#132c3c", "#7a7a70", "#6f6f66"],
	"B4": ["#4b5548", "#3d463b", "#2a3129", "#857a63", "#786d58"],
	"B5": ["#3a3a5c", "#2e2e4b", "#1f1f34", "#6d6876", "#625d6b"],
	"B6": ["#39434a", "#2d363c", "#1d2428", "#6a6f72", "#5f6467"],
	"M1": ["#1f3a40", "#182e33", "#101f23", "#3b5157", "#334850"],
	"M2": ["#2a5268", "#214357", "#162f3e", "#56788a", "#4c6c7d"],
	"M3": ["#4a3527", "#3b2a1f", "#271b14", "#5b5049", "#50463f"],
	"M4": ["#5f7f8f", "#4f6c7b", "#37505d", "#7f9aa6", "#748e9a"],
	"M5": ["#2c4a63", "#233c51", "#172938", "#5c5348", "#52493f"],
}

var font: Font
var skin := "classic"     # 08에 입힐 스킨 (main 이 _apply_skin 에서 넣어 준다)
var sfx: Node
var reduce_motion := false

var _c: Dictionary = {}   # 지금 컷: from, to, from_name, to_name, way, hint, text
var _t := 0.0
var _left := 0.0
var _done_cb: Callable
var _landed := false
var _k := 3.0
var _panel: Control
var _world: Control
var _back: Control
var _act: Control
var _ci: CanvasItem       # 지금 그리는 곳 (_back 또는 _act)
var _tex := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	_panel = Control.new()
	_panel.clip_contents = true
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_world)
	_back = Control.new()
	_act = Control.new()
	for n in [_back, _act]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(n)
	for n in [_world, _back, _act]:
		n.size = Vector2(W * 2 + GAP, UP_H + SLAB + H)  # 크기가 0이면 그려지지 않는다
	_back.draw.connect(_draw_back)
	_act.draw.connect(_draw_act)
	resized.connect(_place)


func play(cut: Dictionary, on_done: Callable) -> void:
	_open(cut)
	_done_cb = on_done
	_t = DUR if reduce_motion else 0.0
	_left = STILL_DUR if reduce_motion else DUR
	set_process(true)
	if sfx:
		sfx.play("sting_in")
	_step()


## 개발용: t초에서 멈춘 그림 (스크린샷)
func show_at(cut: Dictionary, t: float) -> void:
	_open(cut)
	_done_cb = Callable()
	_t = t
	set_process(false)
	_step()


func _open(cut: Dictionary) -> void:
	_c = cut
	_landed = false
	visible = true
	_place()
	_back.queue_redraw()


## 다른 화면으로 가면 조용히 닫는다 (끝났을 때 할 일은 부르지 않음)
func cancel() -> void:
	_done_cb = Callable()
	_close()


func _close() -> void:
	visible = false
	set_process(false)
	_tex.clear()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_finish()
		return
	if reduce_motion:
		return
	_t += delta
	if not _landed and _t >= ARRIVE:
		_landed = true
		if sfx:
			sfx.play("bump" if _drop() else "step")
	_step()


func _step() -> void:
	_world.position = -(_cam() * _k)
	_act.queue_redraw()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if not (tap or key):
		return
	accept_event()
	if reduce_motion and STILL_DUR - _left < TAP_LOCK or not reduce_motion and _t < TAP_LOCK:
		return
	_finish()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		_gui_input(event)
		get_viewport().set_input_as_handled()


func _finish() -> void:
	if not visible:
		return
	var cb := _done_cb
	cancel()
	if cb.is_valid():
		cb.call()


# ---------- 자리와 카메라 ----------

func _place() -> void:
	if _panel == null:
		return
	_k = maxf(1.0, floorf(minf((size.x - 36.0) / W, (size.y - 190.0) / H)))
	_k = minf(_k, 5.0)
	_panel.size = Vector2(W, H) * _k
	_panel.position = Vector2(roundf((size.x - _panel.size.x) / 2.0), roundf(size.y * 0.44 - _panel.size.y / 2.0))
	_world.scale = Vector2(_k, _k)
	queue_redraw()


func _drop() -> bool:
	return _c.get("way", "drop") == "drop"


## 다음 구역 방의 왼쪽 위 (도트)
func _next_o() -> Vector2:
	return Vector2(0, UP_H + SLAB) if _drop() else Vector2(W + GAP, 0)


static func _ease(a: float, b: float, t: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


func _cam() -> Vector2:
	var p := _ease(0.6, 1.35, _t) if _drop() else _ease(0.15, ARRIVE, _t)
	return (_next_o() * p * p * (3.0 - 2.0 * p)).round()


func _hop(t: float) -> int:
	return 1 if int(t * 10.0) % 2 == 0 else 0


# ---------- 액자와 자막 ----------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1416"))
	var r := Rect2(_panel.position, _panel.size)
	var u := 3.0
	draw_rect(Rect2(r.position + Vector2(u * 2, u * 2), r.size + Vector2(u * 2, u * 2)), Color(0, 0, 0, 0.5))
	var o := r.grow(u * 2)
	var rim := Color("#e8dcc0")
	draw_rect(Rect2(o.position + Vector2(u, 0), Vector2(o.size.x - u * 2, o.size.y)), rim)
	draw_rect(Rect2(o.position + Vector2(0, u), Vector2(o.size.x, o.size.y - u * 2)), rim)
	draw_rect(r.grow(u), Color("#1a1410"))
	var text := String(_c.get("text", ""))
	if font == null or text == "" or _t < ARRIVE - 0.2:
		return
	var fs := 20
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > size.x - 24.0:
		fs = 15
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var n := text.length() if reduce_motion else int((_t - ARRIVE + 0.2) * 26.0)
	var p := Vector2(roundf((size.x - w) / 2.0), r.end.y + 50.0)
	draw_string(font, p + Vector2(2, 2), text.left(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6))
	draw_string(font, p, text.left(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


# ---------- 도트 도구 ----------

func _r(x: float, y: float, w: float, h: float, col: Color) -> void:
	_ci.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), col)


## 검은 테를 두른 사각형
func _b(x: float, y: float, w: float, h: float, col: Color) -> void:
	_r(x - 1, y - 1, w + 2, h + 2, INK)
	_r(x, y, w, h, col)


func _tx(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(PX + name + ".png")
	return _tex[name]


## 스프라이트: (x, y) = 발끝 가운데
func _spr(name: String, x: float, y: float, flip := false) -> void:
	var t := _tx(name)
	var s := t.get_size()
	var p := Vector2(roundf(x - s.x / 2.0), roundf(y - s.y))
	_ci.draw_texture_rect(t, Rect2(p + Vector2(s.x if flip else 0.0, 0), Vector2(-s.x if flip else s.x, s.y)), false)


## 08 (고른 스킨). sq = 납작한 정도 (1 = 그대로)
func _octo(view: String, x: float, y: float, flip := false, sq := 1.0) -> void:
	var name := "octo/octo_" + view
	var t := Skins.tex(name, skin)
	var s := (t.get_size() * Vector2(1.0 + (1.0 - sq) * 0.6, sq)).round()
	var foot := Vector2(roundf(x), roundf(y))
	var left := roundf(foot.x - s.x / 2.0)
	_ci.draw_texture_rect(t, Rect2(left + (s.x if flip else 0.0), foot.y - s.y, -s.x if flip else s.x, s.y), false)
	if sq == 1.0:
		Skins.draw_props(_ci, skin, name, s.y, s.x, flip, 0.0, 1.0, Vector2(left + s.x / 2.0, foot.y), -1.0)


## 바닥 그림자
func _shadow(x: float, y: float, w: float) -> void:
	_r(x - w / 2.0 + 2, y - 2, w - 4, 4, Color(0, 0, 0, 0.3))
	_r(x - w / 2.0, y - 1, w, 2, Color(0, 0, 0, 0.3))


func _bubble(x: float, y: float, mark: String) -> void:
	_b(x - 4, y - 11, 9, 10, Color("#fff6e0"))
	_r(x, y - 1, 1, 2, INK)
	var red := Color("#d63a32")
	if mark == "!":
		_r(x - 0, y - 9, 2, 4, red)
		_r(x - 0, y - 4, 2, 2, red)
	else:
		_r(x - 2, y - 9, 4, 1, red)
		_r(x + 1, y - 8, 2, 2, red)
		_r(x, y - 6, 1, 1, red)
		_r(x, y - 4, 1, 1, red)


static func _h(x: int, k: int) -> int:
	return absi((x * 73856093) ^ (k * 19349663)) % 9973


# ---------- 배경 (컷마다 한 번) ----------

func _draw_back() -> void:
	if _c.is_empty():
		return
	_ci = _back
	var n := _next_o()
	if _drop():
		_room(Vector2.ZERO, UP_H, 60, _c["from"], _c["from_name"])
		_spr("drain", OX, 100)
		# 두 층 사이: 콘크리트 + 배수관 (안이 보이게 자른 모습)
		_r(0, UP_H, W, SLAB, Color("#1a1f21"))
		_r(0, UP_H, W, 2, Color("#4c4639"))
		for i in 26:
			_r(_h(i, 1) % W, UP_H + 4 + _h(i, 2) % (SLAB - 6), 2 + i % 3, 1, Color("#2a3134"))
		_room(n, H, FLOOR, _c["to"], _c["to_name"])
		_r(OX - 18, UP_H, 36, SLAB + 8, INK)
		_r(OX - 17, UP_H, 34, SLAB + 7, Color("#4e7a6f"))
		_r(OX - 17, UP_H, 2, SLAB + 7, Color("#7fb0a3"))
		_r(OX - 14, UP_H, 28, SLAB + 8, Color("#0e1b1d"))
		_r(OX - 19, UP_H + SLAB + 4, 38, 5, INK)
		_r(OX - 18, UP_H + SLAB + 5, 36, 3, Color("#7fb0a3"))
		_r(OX - 14, UP_H + SLAB + 4, 28, 5, Color("#0e1b1d"))
	else:
		_room(Vector2.ZERO, H, FLOOR, _c["from"], _c["from_name"])
		_room(n, H, FLOOR, _c["to"], _c["to_name"])
		# 두 칸 사이: 벽 위쪽과 문틀. 아래는 뚫려 있다 (문발은 _act 가 08 앞에 그린다)
		var f := LOOK.get(_c["from"], LOOK["M1"]) as Array
		_r(W, 0, GAP, H, Color(f[2]))
		_r(W, FLOOR, GAP, H - FLOOR, Color(f[4]))
		_r(W, 0, GAP, 60, Color("#2a3236"))
		_r(W, 0, 2, FLOOR, INK)
		_r(W + GAP - 2, 0, 2, FLOOR, INK)
		_r(W + 2, 58, GAP - 4, 3, STEEL[1])


func _room(o: Vector2, h: int, fl: int, id: String, title: String) -> void:
	_ci.draw_set_transform(o)
	var c := LOOK.get(id, LOOK["B1"]) as Array
	_r(0, 0, W, fl, Color(c[0]))
	for x in range(8, W, 18):
		_r(x, 6, 1, fl - 12, Color(c[1]))
	_r(0, 0, W, 5, Color(c[2]))
	_r(0, fl - 5, W, 5, Color(c[2]))
	_r(0, fl - 6, W, 1, Color(c[1]))
	for y in range(fl, h, 13):
		for x in range(0, W, 19):
			_r(x, y, 19, mini(13, h - y), Color(c[3] if (x / 19 + (y - fl) / 13) % 2 == 0 else c[4]))
	_r(0, fl, W, 2, Color(0, 0, 0, 0.25))
	_deco(id, fl)
	_sign(title)
	_ci.draw_set_transform(Vector2.ZERO)


## 구역 이름판
func _sign(title: String) -> void:
	if font == null or title == "":
		return
	var w := ceilf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x)
	var x := W - w - 13
	_r(x, 5, 1, 5, INK)
	_r(x + w + 5, 5, 1, 5, INK)
	_b(x - 2, 10, w + 10, 15, Color("#e8dcc0"))
	_r(x - 2, 23, w + 10, 2, Color("#b8a888"))
	_ci.draw_string(font, Vector2(x + 3, 21), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#24403f"))


## 구역마다 벽에 붙은 것
func _deco(id: String, fl: int) -> void:
	match id:
		"B1":
			for x in [74, 98]:
				_spr("tank", x, fl + 5)
		"B2":
			_b(66, fl - 48, 26, 44, Color("#3a4a46"))
			_b(72, fl - 42, 14, 14, Color("#ffd98a"))
			_r(87, fl - 22, 2, 4, Color("#c9a24a"))
		"B3":
			_r(0, fl - 34, W, 4, INK)
			_r(0, fl - 33, W, 2, Color("#4e7a6f"))
			for x in [64, 96]:
				_r(x, fl - 35, 5, 6, INK)
				_r(x + 1, fl - 34, 3, 4, Color("#7fb0a3"))
				_r(x + 2, fl - 27, 1, 3, WATER[1])
		"B4":
			_b(60, fl - 30, 50, 3, Color("#8f6236"))
			for x in [64, 80, 95]:
				_b(x, fl - 42, 11, 11, Color("#b08a5c"))
				_r(x + 4, fl - 42, 3, 11, Color("#d2b07c"))
		"B5":
			_b(62, fl - 24, 48, 3, STEEL[1])
			for x in [66, 78, 90, 101]:
				_b(x, fl - 37, 6, 12, Color("#8fb3c4"))
				_r(x, fl - 33, 6, 8, Color("#2a1f3d"))
				_r(x + 1, fl - 40, 4, 2, STEEL[2])
		"B6":
			_r(0, 28, W, 6, INK)
			_r(0, 29, W, 4, STEEL[1])
			for x in range(0, W, 12):
				_r(x, fl - 5, 6, 5, Color("#e6a92c"))
				_r(x + 6, fl - 5, 6, 5, INK)
		"M1":
			for x in range(0, W, 10):
				_r(x, 28, 10, 11, Color("#c2413f") if (x / 10) % 2 == 0 else Color("#e6dccb"))
				_r(x + 2, 39, 6, 2, Color("#8e2a30") if (x / 10) % 2 == 0 else Color("#b9b2a6"))
			for x in [64, 92]:
				_spr("market/styro", x, fl + 5)
		"M2":
			for x in range(0, W, 5):
				var ln := 3 + _h(x, 3) % 10
				_r(x, 5, 3, ln, ICE[1])
				_r(x, 5, 1, ln, ICE[2])
			for p in [[64, 0], [84, 0], [74, -13]]:
				_ice_block(p[0], fl - 14 + p[1])
		"M3":
			_b(60, fl - 52, 50, 32, Color("#8f6236"))
			_r(63, fl - 49, 44, 26, Color("#1e3a2c"))
			for row in 3:
				_r(67, fl - 45 + row * 8, 9, 3, Color("#b6ccde"))
				_r(76, fl - 46 + row * 8, 2, 5, Color("#6888aa"))
				for d in 3:
					_r(85 + d * 6, fl - 46 + row * 8, 4, 5, Color("#ffd166"))
					_r(86 + d * 6, fl - 45 + row * 8, 2, 2, Color("#1e3a2c"))
		"M4":
			for y in range(10, fl - 6, 14):
				_r(0, y, W, 1, Color("#4f6c7b"))
			for i in 30:
				_r(_h(i, 4) % W, fl - 6 - _h(i, 5) % 12, 2, 1, ICE[2])
			for x in range(0, W, 7):
				_r(x, 5, 2, 2 + _h(x, 7) % 6, ICE[2])
		"M5":
			# 부두 쪽으로 열린 큰 문: 새벽 바다와 통통배
			_b(50, fl - 50, 58, 44, Color("#f0a36a"))
			_r(50, fl - 40, 58, 12, Color("#f6c98c"))
			_r(50, fl - 26, 58, 20, Color("#1f6f8c"))
			for i in 9:
				_r(52 + _h(i, 8) % 50, fl - 24 + i * 2, 5, 1, Color("#7fd3e0"))
			_r(82, fl - 31, 18, 5, Color("#8e2a30"))
			_r(85, fl - 26, 12, 2, Color("#5c1a20"))
			_r(87, fl - 38, 8, 7, Color("#e6dccb"))
			_r(89, fl - 36, 2, 2, INK)


func _ice_block(x: float, y: float) -> void:
	_b(x, y, 18, 12, ICE[1])
	_r(x, y, 18, 3, ICE[2])
	_r(x + 2, y + 5, 1, 4, ICE[2])
	_r(x, y + 10, 18, 2, ICE[0])
	_r(x + 12, y + 6, 3, 1, ICE[2])


# ---------- 움직이는 것 ----------

func _draw_act() -> void:
	if _c.is_empty():
		return
	_ci = _act
	var n := _next_o()
	var u := _t - ARRIVE  # 도착한 뒤 지난 시간
	_ci.draw_set_transform(n)
	if u > 0.0:
		_hint_back(u)
	_ci.draw_set_transform(Vector2.ZERO)
	if _drop():
		_move_drop(u)
	else:
		_move_walk(u)
	_ci.draw_set_transform(n)
	if u > 0.0:
		_hint_front(u)
	_ci.draw_set_transform(Vector2.ZERO)


## 물자국 + 배수구로 쏙 → 관 속 → 아래층에 철퍽
func _move_drop(u: float) -> void:
	var foot := _next_o() + Vector2(OX, OY)
	if _t < 0.45:
		var x := lerpf(92, OX, _ease(0.0, 0.42, _t))
		for wx in range(int(x) + 14, 98, 12):
			_r(wx, 95, 7, 2, WATER[1])
		_octo("side", x, 96 - _hop(_t), true)
	elif _t < 0.62:
		_octo("front", OX, 97, false, lerpf(1.0, 0.3, _ease(0.45, 0.62, _t)))
	elif u < 0.0:
		var q := _ease(0.62, ARRIVE, _t)
		var y := lerpf(UP_H + 26, foot.y, q * q)
		for i in 3:
			_r(OX - 8 + i * 7, y - 34 - i * 5, 2, 6, WATER[1])
		_octo("front", OX, y)
	else:
		_shadow(foot.x, foot.y, 26)
		if u < 0.5:
			for i in 6:  # 철퍽 튀는 물
				var a := PI + PI * (i + 0.5) / 6.0
				var d := 12.0 + u * 34.0
				_r(foot.x + cos(a) * d, foot.y - 4 + sin(a) * d * 0.5 + u * u * 40.0, 3, 2, WATER[1])
		_land(foot, u)


func _move_walk(u: float) -> void:
	var foot := _next_o() + Vector2(OX, OY)
	if u < 0.0:
		var x := lerpf(26, foot.x, _ease(0.0, ARRIVE, _t))
		for wx in range(26, int(x) - 16, 14):
			_r(wx, OY - 2 + (wx / 14) % 2 * 2, 7, 2, WATER[1])
		_shadow(x, foot.y, 26)
		_octo("side", x, foot.y - _hop(_t))
	else:
		_shadow(foot.x, foot.y, 26)
		_land(foot, u)
	# 문발: 08이 지나갈 때 살짝 밀린다
	var ox := lerpf(26, foot.x, _ease(0.0, ARRIVE, _t))
	for i in 4:
		var sx := W + 2 + i * 4
		var push := 2.0 if absf(ox - sx) < 18.0 else 0.0
		_r(sx + push, 61, 3, 44, Color("#bfe8f2", 0.55))
		_r(sx + push, 61, 1, 44, Color("#ffffff", 0.5))


func _land(foot: Vector2, u: float) -> void:
	var sq := 1.0
	if _drop() and u < 0.1:
		sq = 0.62
	elif _drop() and u < 0.2:
		sq = 0.85
	var dx := 0.0
	if _c["hint"] in ["claw", "ice", "freezer"] and u > 0.5 and not reduce_motion:
		dx = float(int(u * 14.0) % 2)  # 덜덜
	if _c["hint"] in ["cart"]:
		dx = 4.0 * _ease(0.5, 0.7, u)
	_octo("side" if _c["hint"] in ["cart", "ink", "hose"] else "front", foot.x + dx, foot.y, false, sq)


## 다음 구역에서 배울 것. 좌표는 다음 방 안 도트, u = 도착한 뒤 초
func _hint_back(u: float) -> void:
	match _c["hint"]:
		"researcher":  # 순찰하는 연구원이 지나간다
			var x := lerpf(64, 94, _ease(0.0, 2.2, u))
			_shadow(x, 110, 18)
			_spr("researcher_side", x, 110 - _hop(u * 0.6))
		"trail":  # 물자국을 따라 멀어지는 연구원
			for i in 4:
				var wx := 54 + i * 15
				_r(wx + 1, 113 + i % 2 * 2, 8, 5, WATER[0])
				_r(wx, 114 + i % 2 * 2, 10, 3, WATER[0])
				_r(wx + 2, 114 + i % 2 * 2, 3, 1, WATER[2])
			var x := lerpf(62, 84, _ease(0.2, 2.2, u))
			_shadow(x, 116, 18)
			_spr("researcher_side", x, 116 - _hop(u * 0.6))
			if u > 0.4:
				_bubble(x, 79, "?")
		"cart":
			var x := 64.0 + 8.0 * _ease(0.55, 0.8, u)
			_shadow(x, OY, 20)
			_spr("cart", x, OY)
			_spr("cart", 100, 108)
			if u > 0.55 and u < 1.1:
				_r(x - 14, OY - 4, 4, 1, Color.WHITE)
				_r(x - 16, OY - 8, 5, 1, Color.WHITE)
		"ink":  # 먹물 한 방
			if u > 0.5:
				var q := _ease(0.5, 0.75, u)
				if q < 1.0:
					_r(50 + 34 * q, 106 - sin(q * PI) * 12.0, 6, 5, Color("#2a1f3d"))
				else:
					_spr("ink", 88, 122)
					_r(66, 112, 3, 2, Color("#2a1f3d"))
		"claw":
			_claw(u)
		"ice":
			for i in 3:
				_ice_block(60 + i * 19, 108 + (i % 2) * 8)
		"hose":
			_hose(u)
		"freezer":
			_freezer(u)
		"crowd":
			_spr("market/stall_front", 98, 106)
			_spr("market/merchant_back", 78, 110 - _hop(u * 0.5))
			_spr("market/merchant_side", lerpf(58, 68, _ease(0.0, 2.2, u)), 128 - _hop(u * 0.6))
			_spr("market/cat_front", 98, 134)
			if u > 0.4:
				_bubble(98, 73, "!")


func _hint_front(u: float) -> void:
	match _c["hint"]:
		"researcher":
			if u > 0.35:
				_bubble(OX, OY - 30, "!")
		"ice", "freezer":  # 하얀 입김
			var q := fmod(u, 1.0)
			_r(OX + 14 + q * 7, OY - 14 - q * 6, 4, 2, Color(1, 1, 1, 0.7 * (1.0 - q)))
			_r(OX + 16 + q * 9, OY - 17 - q * 6, 3, 2, Color(1, 1, 1, 0.6 * (1.0 - q)))


## 천장 레일에서 내려오는 큰 집게와 바닥 그림자
func _claw(u: float) -> void:
	var q := _ease(0.1, 0.9, u)
	var y := lerpf(22, 62, q)
	var x := 82.0
	var sw := lerpf(14, 44, q)
	_r(x - sw / 2.0, 118, sw, 8, Color(0, 0, 0, 0.45))
	_r(x - sw / 2.0 + 4, 116, sw - 8, 12, Color(0, 0, 0, 0.45))
	_b(x - 2, 32, 4, y - 32, STEEL[0])
	_b(x - 13, y, 26, 14, STEEL[1])
	_r(x - 13, y, 26, 3, STEEL[2])
	_b(x - 3, y + 5, 6, 5, Color("#ff5a54") if int(u * 6.0) % 2 == 0 else Color("#7a1f1f"))
	for s in [-1, 1]:
		for i in 14:  # 휘어진 집게발
			var bx: float = x + s * (9.0 + sin(i / 13.0 * PI) * 9.0) - 3.0
			_r(bx - 1, y + 14 + i * 2, 8, 2, INK)
			_r(bx, y + 14 + i * 2, 6, 2, STEEL[1])
			_r(bx + 1, y + 14 + i * 2, 2, 2, STEEL[2])


## 벽에 걸린 호스가 물을 뿜는다
func _hose(u: float) -> void:
	_b(100, 70, 12, 12, Color("#2f8a4e"))
	_r(103, 73, 6, 6, Color("#1c5a32"))
	_b(93, 74, 8, 4, Color("#e6a92c"))
	var q := _ease(0.15, 0.4, u)
	for i in int(44 * q):
		var x := 91 - i
		var y := 74.0 + i * i * 0.016
		_r(x, y, 1, 5, WATER[0])
		_r(x, y + 1, 1, 2, WATER[2] if (i + int(u * 30.0)) % 7 < 3 else WATER[1])
	if q >= 1.0:
		for i in 5:
			var d := fmod(u * 2.0 + i * 0.2, 1.0)
			_r(OX + 10 + (i - 2) * 4 * d, 108 - sin(d * PI) * 9.0, 2, 2, WATER[2])


## 냉동고 철문: 조금 열리며 하얀 김이 샌다
func _freezer(u: float) -> void:
	var gap := roundf(9.0 * _ease(0.2, 0.7, u))
	_b(62, 34, 44, 54, Color("#0f2a38"))
	_b(62 + gap, 34, 44 - gap, 54, STEEL[2])
	_r(62 + gap, 34, 44 - gap, 2, Color.WHITE)
	_r(66 + gap, 56, 3, 12, STEEL[0])
	var c := Vector2(86 + gap / 2.0, 60)  # 눈송이
	var blue := Color("#2f8fc0")
	_r(c.x - 7, c.y, 15, 1, blue)
	_r(c.x, c.y - 7, 1, 15, blue)
	for i in range(-5, 6):
		_r(c.x + i, c.y + i, 1, 1, blue)
		_r(c.x + i, c.y - i, 1, 1, blue)
	if gap > 2.0:
		for i in 7:
			var d := fmod(u * 0.6 + i / 7.0, 1.0)
			var w := 5.0 + d * 10.0
			_r(64 - d * 18.0 + i % 3 * 4, 92 + i % 4 * 5 - d * 3.0, w, 4, Color(1, 1, 1, 0.65 * (1.0 - d)))
