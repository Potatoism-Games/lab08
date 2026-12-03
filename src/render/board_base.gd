# 게임판 렌더러의 바탕: 상태·배치(칸 크기), 연출 시계, 도트 격자 그리기 도구, 스프라이트 도구.
# board.gd 는 이 파일부터 차례로 이어받은 사슬의 끝이다 (class_name 대신 경로로 extends):
#   board_base → board_skin_fx → board_tiles → board_markers → board_market → board_actors → board_boss → board_teach → board_fx → board
# 아래 파일은 위 파일의 함수만 부를 수 있다 (거꾸로는 안 됨). 공용 도구는 board_base 에 둔다.
# 렌더러는 상태를 읽기만 한다 (규칙은 src/core 에만). 미대 버전 스타일(sketch·pixel·riso)도 main 에서 쓰므로 남겨 둔다.
extends Control


signal swiped(dir: int)
signal tapped  # 판을 짧게 한 번 톡: 대기 (먹물 조준 중엔 옆 칸이면 그쪽으로 뿜기)


const Rules = preload("res://src/core/rules.gd")
const Palette = preload("res://src/render/palette.gd")
const PX = preload("res://src/render/px_draw.gd")
const PixelArt = preload("res://src/render/pixel_art.gd")
const RisoArt = preload("res://src/render/riso_art.gd")
const Events = preload("res://src/game/events.gd")
const Skins = preload("res://src/game/skins.gd")
const StaticLayer = preload("res://src/render/static_layer.gd")
const OCTO_INK := Color("#1b1626")  # 먹물 (테마와 상관없이 짙게)
const SWIPE_MIN := 22.0
var sfx: Node
var font: Font
var pal: Dictionary = Palette.make(false)
var style := "sketch"
var skin := "classic":  # 문어 스킨 id (src/game/skins.gd). UI가 정해 준다
	set(v):
		if v != skin:
			skin = v
			_skin_changed()
var reduce_motion := false
var aiming := false
var L
var cur
var S := 40.0
var _origin := Vector2.ZERO
var _base := Transform2D.IDENTITY
var _px := PixelArt.new()
var _ri := RisoArt.new()
var _void := {}  # 리소: 방 바깥의 빈 벽 칸
var _rng := RandomNumberGenerator.new()


# 연출 상태
var _anim := {}
var _particles: Array = []
var _pops: Array = []
var _shake := 0.0
var _flash := 0.0
var _projectile := {}
var _stamp := {}
var _badge_pop := {}
var _claw_hit := -100000.0  # 집게가 맞은 시각 (흔들림·스파크)
var _claw_down := -100000.0  # 집게가 쓰러진 시각 (떨어짐)
var _shock := {}  # {"cells": [...], "start": ms} 감전 번개
var _eye_pop := {}  # 연구원 번호 -> 눈 표시가 튀어나온 시각
var _wipe := {}  # 연구원·카메라 번호 -> 먹물이 닦여 떨어지기 시작한 시각


# 새 요소 소개 (레벨 "teach" 키). 방에 들어오면 켜지고, 첫 행동을 하면 사라진다
# 게임 주스 (2026-12-01): 히트스톱용 연출 시계, 방향 있는 흔들림, 고리·임팩트·스파크·빨려 들어가기
var _vt := 1000.0  # 연출 시계 (ms). 히트스톱 동안 멈춘다. 모든 연출 시각은 이 시계로 잰다
var _freeze := 0.0  # 남은 히트스톱 (실제 ms)
var _kick := Vector2.ZERO  # 방향 있는 흔들림 (맞은 쪽으로 밀렸다 돌아옴)
var _zoom := {}  # {"at": 판 좌표, "start": ms} 짧은 줌
var _rings: Array = []  # 충격파 고리 {"p", "start", "dur", "col", "r0", "r1"}
var _impact := {}  # 먹물 명중 임팩트 프레임 {"p", "start"}
var _sparks := -100000.0  # 합선 큰 스파크 시작 시각
var _win_t := -1.0  # 배수구로 빨려 들어가기 시작 시각


## 힌트 1단계 표시: {"target": Vector2i, "key": String, "dir": int}. 비면 안 그린다 (main이 넣고 지운다)
var hint := {}
var _push := {}  # 카트 밀기 {"i", "d": Vector2, "start"}
var _bump := {}  # 벽에 부딪힘 {"d": Vector2, "start"}
var _last_dir := -1  # 마지막 스와이프 방향 (부딪힌 방향 추정)
var _last_dir_t := -100000.0
var _p_spin := 0.0  # 빨려 들어갈 때 문어 회전·크기
var _p_scale := 1.0
var _p_stretch := Vector2.ONE  # 빨려 들어갈 때 늘어남 (가로, 세로)
var _death := {}  # 보스에게 잡힌 순간 다시 보기: {"kind": "zap"|"grab", "start": ms, "path": [...]}
var _p_flash := Color(0, 0, 0, 0)  # 문어 몸에 겹칠 경고색 (a = 세기)
var _p_lift := 0.0  # 집게에 집혀 들린 높이
var _teach := ""
var _teach_t0 := 0.0
var _teach_out := -1.0  # 사라지기 시작한 시각 (-1 = 아직 보임)
var _gen := 0
var _static_layer: Node2D  # 문어 판의 바닥·벽 (바뀔 때만 다시 그림, static_layer.gd)


## 개발용 측정 (--bench): 프레임 간격과 _draw 시간(µs)을 모아 끝날 때 평균·최악을 출력한다
var _bench := {}
var _drag_from = null


func _skin_changed() -> void:
	pass  # board_actors.gd


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)
	_static_layer = StaticLayer.new()
	_static_layer.visible = false
	add_child(_static_layer)
	# 개발용: --skin=id 로 판 위 문어 스킨을 바로 본다
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--skin="):
			skin = a.trim_prefix("--skin=")
		elif a.begins_with("--drop-at="):
			_dev_drop_ms = float(a.trim_prefix("--drop-at="))
		elif a.begins_with("--idle-k="):
			_dev_idle_k = float(a.trim_prefix("--idle-k="))
		elif a == "--bench":
			_bench = {"draw": [], "frame": [], "t0": Time.get_ticks_msec()}
			tree_exiting.connect(_bench_report)
	# 부딪힌 방향을 알려고 스와이프만 엿듣는다 (입력 코드는 건드리지 않음)
	swiped.connect(func(d: int):
		_last_dir = d
		_last_dir_t = _now())


func _teach_arm() -> void:
	_teach_t0 = _now()
	_teach_out = -1.0


## 소개 연출이 지금 보이는지 (0..1, 사라지는 중이면 줄어듦)
func _teach_alpha(ts: float) -> float:
	if _teach == "" or cur == null or cur.status != "play":
		return 0.0
	var a := clampf((ts - _teach_t0) / 400.0, 0.0, 1.0)
	if _teach_out >= 0.0:
		a *= 1.0 - clampf((ts - _teach_out) / 250.0, 0.0, 1.0)
	return a


func set_style(s: String) -> void:
	style = s
	_layout()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if s == "pixel" or s == "octo" else CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()


func clear_fx() -> void:
	_gen += 1
	_busy_until = _now() + 1200.0
	_anim = {}
	_particles = []
	_pops = []
	_shake = 0.0
	_flash = 0.0
	_projectile = {}
	_stamp = {}
	_badge_pop = {}
	_claw_hit = -100000.0
	_claw_down = -100000.0
	_shock = {}
	_eye_pop = {}
	_wipe = {}
	_death = {}
	_freeze = 0.0
	_kick = Vector2.ZERO
	_zoom = {}
	_rings = []
	_impact = {}
	_sparks = -100000.0
	_win_t = -1.0
	clip_contents = false
	_push = {}
	_bump = {}
	_p_spin = 0.0
	_p_scale = 1.0
	_p_flash = Color(0, 0, 0, 0)
	_p_lift = 0.0
	queue_redraw()


func _layout() -> void:
	if L == null:
		return
	var pad := 32.0 if style == "riso" else (20.0 if style == "octo" else 0.0)  # 리소: 종이 여백과 맞춤표 자리
	S = floorf(minf(minf((size.x - pad) / L.w, (size.y - pad) / L.h), 64.0))
	S = maxf(S, 8.0)
	_origin = ((size - Vector2(L.w, L.h) * S) / 2.0).floor()
	if style == "octo":
		_layout_integer_dots()
	queue_redraw()


## 도트 한 칸이 실제 화면(물리 픽셀)에서 정수 픽셀이 되게 칸 크기 S 와 판 위치를 맞춘다.
## 화면은 canvas_items 로 늘어나므로(폰은 약 2.7배) 논리 좌표의 1.5px 도트는 화면에서 1px·2px 이 섞여 뭉개진다.
## 물리 도트가 2px 이상 나올 수 있으면 그 정수(내림)로 맞추고, 판 왼쪽 위도 물리 픽셀에 붙인다.
## 창이 작아 정수 2px 도 안 나오면(작은 데스크톱 창) 예전처럼 둔다.
func _layout_integer_dots() -> void:
	var sc := get_global_transform_with_canvas().get_scale().x * get_viewport().get_final_transform().get_scale().x
	if sc <= 0.0:
		return
	var dot_phys := floorf(S * sc / GRID)
	# 한 단계 큰 도트가 화면 폭 안에 들어가면 그걸 쓴다 (판이 양옆 여백까지 조금 넓어져도 됨).
	# 데스크톱 창(배율 약 1.15)에서 7칸 방이 1.5px 대신 정확히 2px 도트로 보이게
	var vp_w := get_viewport_rect().size.x
	var up := dot_phys + 1.0
	if up * GRID / sc * L.w <= vp_w - 8.0 and up * GRID / sc * L.h <= size.y:
		dot_phys = up
	if dot_phys < 2.0:
		return
	S = dot_phys * GRID / sc
	var gp := get_global_transform_with_canvas().origin * get_viewport().get_final_transform().get_scale().x
	var want := (size - Vector2(L.w, L.h) * S) / 2.0
	# 물리 픽셀 격자에 맞춘 판 원점 (전역 물리 좌표가 정수가 되게)
	_origin = (((gp + want * sc) ).round() - gp) / sc


func board_rect() -> Rect2:
	return Rect2(_origin, Vector2(L.w, L.h) * S) if L else Rect2()


## 연출 시계 (히트스톱 동안 멈춤). 규칙과는 상관없다
func _now() -> float:
	return _vt


## 히트스톱: 판 연출을 ms 동안 멈춘다 (움직임 줄이기면 안 멈춤)
func _hitstop(ms: float) -> void:
	if not reduce_motion:
		_freeze = maxf(_freeze, ms)


## 방향 있는 흔들림: d 쪽으로 판이 밀렸다가 돌아온다
func _punch(d: Vector2, amt: float) -> void:
	if d.length() < 0.001:
		return
	_kick += d.normalized() * amt * (0.3 if reduce_motion else 1.0)


func _ring(p: Vector2, col: Color, r0: float, r1: float, dur: float) -> void:
	_rings.append({"p": p, "col": col, "r0": r0, "r1": r1, "dur": dur, "start": _now()})


# 판의 그림은 16×16 픽셀 스프라이트인데 이펙트만 매끈한 원·선·반투명이라 따로 놀았다.
# 픽셀 게임(Celeste, Shovel Knight, Into the Breach 류)의 이펙트 원칙을 따른다:
#  1) 모든 이펙트는 판의 픽셀 격자(한 칸 = S/16) 위에만 찍는다. 안티에일리어싱 원·선 금지
#  2) 반투명으로 흐려지지 않고 4×4 바이어 디더(점 빼기)로 사라진다. 색은 늘 불투명 팔레트 색
#  3) 짧은 번쩍임은 1~2 프레임, 사라짐은 깜빡임으로. 크기·회전은 계단식(정수 칸, 90도)
#  4) 화면 흔들림도 칸 단위로
const BAYER4 := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const FX_STEP := 1000.0 / 12.0  # 이펙트 깜빡임 박자 (12fps)


## 판 한 칸 = 32 도트. 바닥·벽·스프라이트·이펙트가 모두 이 격자를 쓴다
const GRID := 32.0


func _q() -> float:
	return S / GRID


## 12fps 로 끊은 박자 번호 (깜빡임용)
func _fx_tick(ts: float) -> int:
	return int(ts / FX_STEP)


## 격자 한 칸. 색의 알파는 디더 문턱으로만 쓴다 (그려지면 불투명)
func _cell(ix: int, iy: int, col: Color) -> void:
	if col.a <= 0.0:
		return
	var q0 := _q()
	if ix < -16 or iy < -16 or ix * q0 > (L.w + 1) * S or iy * q0 > (L.h + 1) * S:
		return  # 판 밖 한 칸 넘게는 그리지 않는다 (큰 고리가 UI 위로 새지 않게)
	if col.a < 1.0 and col.a * 16.0 <= float(BAYER4[(iy & 3) * 4 + (ix & 3)]) + 0.5:
		return
	var q := _q()
	draw_rect(Rect2(Vector2(ix, iy) * q, Vector2(q, q)), Color(col, 1.0))


func _cells_w(w: float) -> int:
	return maxi(1, roundi(w / _q())) if w > 0.0 else 1


## 판 밖 한 칸 넘게는 그리지 않는다 (큰 고리가 UI 위로 새지 않게). _cell 과 같은 범위, 칸 단위
func _clip() -> Rect2i:
	return Rect2i(-16, -16, (L.w + 1) * int(GRID) + 17, (L.h + 1) * int(GRID) + 17)


## 픽셀 원 (꽉 찬)
func _pdisc(c: Vector2, r: float, col: Color, _filled := true, _w := -1.0, _aa := false) -> void:
	PX.disc(self, _q(), c, r, col, _clip())


## 픽셀 고리 (두께는 칸 수로 반올림)
func _pring(c: Vector2, r: float, w: float, col: Color) -> void:
	_parc(c, r, 0.0, TAU, 0, col, w)


## 픽셀 호. draw_arc 와 같은 인자 순서 (segs 무시). 각도 폭이 음수면 원 전체
func _parc(c: Vector2, r: float, a0: float, a1: float, _segs: int, col: Color, w := -1.0, _aa := false) -> void:
	PX.arc(self, _q(), c, r, a0, a1, col, w, _clip(), true)


## 픽셀 선. draw_line 과 같은 인자 순서
func _pline(a: Vector2, b: Vector2, col: Color, w := -1.0, _aa := false) -> void:
	PX.line(self, _q(), a, b, col, w, _clip())


func _ppoly(pts: PackedVector2Array, col: Color, w := -1.0, _aa := false) -> void:
	PX.polyline(self, _q(), pts, col, w, _clip())


## 픽셀 다각형 채우기 (칸 가운데가 안에 있으면)
func _pfill_poly(pts: PackedVector2Array, col: Color, _uvs := PackedVector2Array(), _tex = null) -> void:
	PX.fill(self, _q(), pts, col, _clip())


## 픽셀 타원 (그림자·웅덩이). 반투명 그림자는 디더 대신 그대로 반투명 칸으로
## 격자에 맞춘 사각형 (filled=false 면 한 칸 테두리)
func _prect(r: Rect2, col: Color, filled := true, _w := 1.0) -> void:
	PX.rect(self, _q(), r, col, filled)


func _pellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var q := _q()
	rx = maxf(rx, q * 0.5)
	ry = maxf(ry, q * 0.5)
	for iy in range(floori((c.y - ry) / q), floori((c.y + ry) / q) + 1):
		var cy := (iy + 0.5) * q - c.y
		var t := 1.0 - (cy * cy) / (ry * ry)
		if t < 0.0:
			continue
		var hx := rx * sqrt(t)
		var x0 := roundi((c.x - hx) / q)
		var x1 := roundi((c.x + hx) / q)
		if x1 > x0:
			draw_rect(Rect2(Vector2(x0, iy) * q, Vector2(x1 - x0, 1) * q), col)


## 픽셀 글자: 갈무리 글꼴 크기를 10의 배수로, 테두리는 글자 픽셀 한 칸짜리 딱딱한 외곽선
func _text_px(text: String, c: Vector2, sz: float, col: Color, edge: Color) -> void:
	var fs := PX.font_size(_q(), sz)  # 글자 도트 = 판 도트의 정수 배
	var u := fs / 10.0
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := (Vector2(c.x - w / 2.0, c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0) / u).round() * u
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2), Vector2(1, 2), Vector2(-1, 2)]:
		draw_string(font, pos + d * u, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


func _center(p: Vector2i) -> Vector2:
	return Vector2(p.x * S + S / 2.0, p.y * S + S / 2.0)


func _later(ms: float, fn: Callable) -> void:
	var g := _gen
	get_tree().create_timer(0.0 if reduce_motion else ms / 1000.0).timeout.connect(func():
		if g == _gen:
			fn.call())


func _sfx(name: String, v := -1) -> void:
	if sfx:
		sfx.play(name, v)


func _burst(at: Vector2, col: Color, n: int, speed: float, sz: float, grav := 900.0) -> void:
	if reduce_motion:
		n = ceili(n / 4.0)
	for i in n:
		var a := _rng.randf() * TAU
		var v := speed * (0.4 + _rng.randf() * 0.8)
		_particles.append({"p": at, "v": Vector2(cos(a) * v, sin(a) * v - speed * 0.3), "g": grav,
			"life": 0.0, "max": 0.35 + _rng.randf() * 0.35, "r": sz * (0.5 + _rng.randf() * 0.7), "col": col})


func pop(text: String, at: Vector2, col: Color, sz: float, dur := 900.0) -> void:
	_pops.append({"text": text, "p": at, "col": col, "size": sz, "start": _now(), "dur": dur})


func paint_col(c: String) -> Color:
	return Palette.paint(pal, c)


var _dev_drop_ms := -1.0  # 개발용 --drop-at=200: 등장 연출을 그 시각(떨어지기 시작부터 ms)에 멈춰 둔다
var _dev_idle_k := -1.0  # 개발용 --idle-k=0.5: 스킨 연기를 그 진행도에 멈춰 둔다 (스크린샷)
var _still_from := 0.0  # 연출 시계(ms): 문어가 마지막으로 움직인(한 수 둔) 때. 스킨 연기는 여기서 2초 뒤부터
var _busy_until := 0.0  # 연출 시계(ms): 이때까지는 매 프레임 다시 그린다 (한 수 연출·착지 등)
var _cur_xf := Transform2D.IDENTITY  # 지금 걸린 그리기 변환 (좌우 뒤집기에 씀)


func _xf(pos: Vector2, rot := 0.0, sc := Vector2.ONE) -> void:
	_cur_xf = _base * Transform2D(rot, sc, 0.0, pos)
	draw_set_transform_matrix(_cur_xf)


func _reset_xf() -> void:
	_cur_xf = _base
	draw_set_transform_matrix(_base)


func _ellipse_pts(c: Vector2, rx: float, ry: float, rot := 0.0, segs := 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * i / segs
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, rot := 0.0) -> void:
	if style == "octo" and rot == 0.0:
		_pellipse(c, rx, ry, col)
		return
	if rx <= 0.0 or ry <= 0.0:
		return
	draw_colored_polygon(_ellipse_pts(c, rx, ry, rot), col)


func _ellipse_line(c: Vector2, rx: float, ry: float, col: Color, w: float, rot := 0.0) -> void:
	var pts := _ellipse_pts(c, rx, ry, rot, 28)
	pts.append(pts[0])
	draw_polyline(pts, col, w, true)


func _text(text: String, c: Vector2, sz: float, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0.0, outline_col := Color.WHITE) -> void:
	if style == "octo":
		# 판 글자도 같은 도트: 갈무리 글자 도트 하나 = 판 도트(q)의 정수 배, 위치도 그 격자에
		var fs2 := PX.font_size(_q(), sz)
		var u2 := fs2 / 10.0
		var w2 := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		var x2 := c.x - w2 / 2.0 if align != HORIZONTAL_ALIGNMENT_RIGHT else c.x - w2
		var pos2 := (Vector2(x2, c.y + (font.get_ascent(fs2) - font.get_descent(fs2)) / 2.0) / u2).round() * u2
		if outline > 0.0:
			for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_string(font, pos2 + d * u2, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(outline_col, 1.0 if outline_col.a > 0.5 else outline_col.a))
		draw_string(font, pos2, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, col)
		return
	var fs := maxi(6, roundi(sz))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := c.x - w / 2.0
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		x = c.x - w
	var y := c.y + (font.get_ascent(fs) - font.get_descent(fs)) / 2.0
	if outline > 0.0:
		draw_string_outline(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, roundi(outline), outline_col)
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _tex(tex: Texture2D, pos: Vector2, sz: float, mod := Color.WHITE) -> void:
	draw_texture_rect(tex, Rect2(pos.round(), Vector2(ceilf(sz), ceilf(sz))), false, mod)


# 잉크 세 가지(빨강·노랑·파랑) + 종이. 망점, 판 어긋남(mis), 거친 종이 결.
func _mis() -> Vector2:
	return Vector2(S, S * 0.7) * 0.04


var _sprites := {}
var _player_facing := 2


func _sprite(name: String) -> Texture2D:
	if not _sprites.has(name):
		# 문어 스프라이트는 원래 도트 크기로 줄여 둔 octo_px 를 쓴다 (큰 원본을 최근접으로 줄이면 도트가 뭉개짐)
		var path := "res://assets/sprites/%s.png" % name
		if name.begins_with("octo/"):
			path = "res://assets/sprites/octo_px/%s.png" % name.trim_prefix("octo/")
		_sprites[name] = load(path)
	return _sprites[name]


## 가운데 기준, 긴 변을 max_side 에 맞춰 그린다
func _tex_c(tex: Texture2D, c: Vector2, max_side: float, mod: Color, flip := false) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var k := max_side / maxf(ts.x, ts.y)
	var sz := ts * k
	var r := Rect2(c - sz / 2.0, sz)
	if style == "octo":
		r = _px_snap_rect(ts, k, c - _px_size(ts, k) / 2.0)
	if flip:
		var keep := _cur_xf
		draw_set_transform_matrix(keep * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(c.x * 2.0, 0)))
		draw_texture_rect(tex, r, false, mod)
		draw_set_transform_matrix(keep)
		return
	draw_texture_rect(tex, r, false, mod)


## 발 기준(아래 가운데), 높이를 h 에 맞춰 그린다
func _tex_bottom(tex: Texture2D, bottom: Vector2, h: float, mod: Color, flip := false) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var sz := ts * (h / ts.y)
	var r := Rect2(bottom - Vector2(sz.x / 2.0, sz.y), sz)
	if style == "octo":
		var psz := _px_size(ts, h / ts.y)
		r = _px_snap_rect(ts, h / ts.y, bottom - Vector2(psz.x / 2.0, psz.y))
	if flip:
		# 음수 크기 사각형은 뒤집히지 않고 자리만 밀리므로, 발 기준 세로선에 대해 변환으로 뒤집는다
		var keep := _cur_xf
		draw_set_transform_matrix(keep * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(bottom.x * 2.0, 0)))
		draw_texture_rect(tex, r, false, mod)
		draw_set_transform_matrix(keep)
		return
	draw_texture_rect(tex, r, false, mod)


## 작은 도트 스프라이트(octo_px)는 한 도트 = 격자 한 칸(또는 정수 배)으로 그린다.
## 그리라는 크기와 가장 가까운 정수 배를 고르고, 위치도 격자에 붙인다 (도트 크기가 들쭉날쭉하지 않게)
func _px_size(ts: Vector2, k: float) -> Vector2:
	if ts.y > 64.0:
		return ts * k  # 큰 원본 그림은 그대로
	var q := _q()
	var m := maxf(1.0, roundf(k / q))
	if k < q * 0.75:
		m = maxf(0.25, roundf(k / q * 4.0) / 4.0)  # 작게 줄인 아이콘(힌트 말풍선 등)
	return ts * q * m


func _px_snap_rect(ts: Vector2, k: float, pos: Vector2) -> Rect2:
	var q := _q()
	return Rect2((pos / q).round() * q, _px_size(ts, k))


func _facing_sprite(prefix: String, facing: int) -> Array:
	match facing:
		0:
			return [prefix + "_back", false]
		1:
			return [prefix + "_side", false]
		3:
			return [prefix + "_side", true]
	return [prefix + "_front", false]


func _bench_frame(delta: float) -> void:
	_bench["frame"].append(delta * 1000000.0)
	if _bench["frame"].size() % 300 == 0:
		_bench_report()


func _bench_report() -> void:
	var out := []
	for key in ["frame", "draw"]:
		var a: Array = _bench[key]
		if a.size() < 2:
			continue
		var sorted := a.slice(1)  # 첫 값은 로딩이 섞여 버린다
		sorted.sort()
		var sum := 0.0
		for v in sorted:
			sum += v
		out.append("%s avg %.2f ms  p95 %.2f  worst %.2f  (n=%d)" % [key, sum / sorted.size() / 1000.0,
			sorted[int(sorted.size() * 0.95)] / 1000.0, sorted[-1] / 1000.0, sorted.size()])
	var secs := maxf(0.001, (Time.get_ticks_msec() - int(_bench["t0"])) / 1000.0)
	var draw_ms := 0.0
	for v in _bench["draw"]:
		draw_ms += v / 1000.0
	out.append("draws/s %.0f, draw ms per second %.0f" % [_bench["draw"].size() / secs, draw_ms / secs])
	print("BENCH ", " | ".join(out))
