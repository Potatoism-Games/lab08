extends Control

## 잡혔을 때 실패 화면 앞에 짧게(약 1.4초) 보여 주는 픽셀 컷.
## 이야기 컷씬(cutscene.gd)과 같은 액자 패널 안에 기존 도트 스프라이트로 장면을 움직인다.
##   merchant  상인이 빨간 고무 대야로 08을 퍼 담는다 (첨벙)
##   cat       고양이가 덮쳐서 앞발 아래 08이 꿈틀
##   stall     좌판 주인이 가리키며 외치고, "싱싱 문어 1마리" 가격표가 철썩
##   aide      연구원이 집게로 08을 집어 든다
##   guard     감시 카메라 빨간 경보 번쩍
## 탭·키로 건너뛴다. reduce_motion이면 마지막 장면을 멈춘 채로 짧게 보여 준다.
## 규칙·상태는 읽지 않는다. main이 play(kind, market, on_done)로 부른다.

const Skins = preload("res://src/game/skins.gd")
const DUR := 1.4           # 움직이는 컷 길이 (초)
const STATIC_DUR := 0.9    # reduce_motion: 멈춘 그림을 이만큼
const DOTS := Vector2(80, 56)  # 패널 안 장면 크기 (도트)
const PX := "res://assets/sprites/octo_px/"

var font: Font
var reduce_motion := false
var skin := "classic"  # 08에 입힐 스킨 id (main 이 _apply_skin 에서 넣어 준다)
var sfx: Node

var _kind := "aide"
var _market := false
var _t := 0.0
var _dur := DUR
var _done_cb: Callable
var _tex := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


func _sprite(name: String) -> Texture2D:
	if name == "octo_front":
		return Skins.tex("octo/octo_front", skin)
	if not _tex.has(name):
		var p := PX + name + ".png"
		_tex[name] = load(p) if ResourceLoader.exists(p) else null
	return _tex[name]


func play(kind: String, market: bool, on_done: Callable) -> void:
	_kind = kind
	_market = market
	_done_cb = on_done
	_dur = STATIC_DUR if reduce_motion else DUR
	_t = _dur if reduce_motion else 0.0
	visible = true
	modulate.a = 1.0
	set_process(true)
	queue_redraw()


## 개발용: 진행 비율 p(0~1)에서 멈춘 그림 (스크린샷)
func show_at(kind: String, market: bool, p: float) -> void:
	_kind = kind
	_market = market
	_dur = DUR
	_t = p * DUR
	visible = true
	set_process(false)
	queue_redraw()


## 다른 방으로 가거나 다시 하면 조용히 닫는다 (끝났을 때 할 일은 부르지 않음)
func cancel() -> void:
	_done_cb = Callable()
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_t += delta
	if reduce_motion:
		_dur -= delta
		if _dur <= 0.0:
			_finish()
		return
	if _t >= _dur + 0.15:
		_finish()
		return
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if tap or key:
		accept_event()
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		_gui_input(event)
		get_viewport().set_input_as_handled()


func _finish() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	if _done_cb.is_valid():
		var cb := _done_cb
		_done_cb = Callable()
		cb.call()


# ---------- 그리기 ----------

var _o := Vector2.ZERO   # 패널 왼쪽 위 (화면 px)
var _ks := 3.0           # 스프라이트 도트 하나 = _ks px (정수라 도트가 고르게 보임)
var _k := 3.75           # 장면 단위 하나 = _ks * SPR px. 배경·소품은 이 단위로 그린다
const SPR := 1.25        # 장면 단위 하나에 스프라이트 도트 몇 개 (캐릭터가 패널에 알맞은 크기로)


func _p() -> float:
	return clampf(_t / DUR, 0.0, 1.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.06, 0.55))
	_ks = maxf(1.0, floorf(minf(size.x - 48.0, 360.0) / (DOTS.x * SPR)))
	_k = _ks * SPR
	var ps := DOTS * _k
	_o = Vector2(roundf((size.x - ps.x) / 2.0), roundf(size.y * 0.40 - ps.y / 2.0))
	_frame(Rect2(_o, ps))
	draw_set_transform(Vector2.ZERO)
	_backdrop()
	match _kind:
		"merchant": _scene_merchant()
		"cat": _scene_cat()
		"stall": _scene_stall()
		"guard": _scene_guard()
		_: _scene_aide()
	_caption()


## cutscene.gd 와 같은 픽셀 액자
func _frame(r: Rect2) -> void:
	var u := 3.0
	draw_rect(Rect2(r.position + Vector2(u * 2, u * 2), r.size + Vector2(u * 2, u * 2)), Color(0, 0, 0, 0.5))
	var o := r.grow(u * 2)
	var rim := Color("#e8dcc0")
	draw_rect(Rect2(o.position + Vector2(u, 0), Vector2(o.size.x - u * 2, o.size.y)), rim)
	draw_rect(Rect2(o.position + Vector2(0, u), Vector2(o.size.x, o.size.y - u * 2)), rim)
	draw_rect(r.grow(u), Color("#1a1410"))


## 도트 좌표 사각형
func _box(x: float, y: float, w: float, h: float, c: Color) -> void:
	var a := (_o + Vector2(x, y) * _k).round()
	var b := (_o + Vector2(x + w, y + h) * _k).round()
	var r := Rect2(a, b - a).intersection(Rect2(_o, DOTS * _k))
	if r.size.x > 0 and r.size.y > 0:
		draw_rect(r, c)


## 스프라이트를 도트 좌표 (x, y) = 발끝 가운데에 그린다. sy < 1 이면 납작하게 (발끝 기준)
func _spr(name: String, x: float, y: float, flip := false, sy := 1.0, sx := 1.0, mod := Color.WHITE) -> void:
	var tex := _sprite(name)
	if tex == null:
		return
	var sz := tex.get_size() * Vector2(sx, sy) / SPR  # 장면 단위
	var pos := _o + (Vector2(x - sz.x / 2.0, y - sz.y)) * _k
	var dst := Rect2(pos.round(), (tex.get_size() * Vector2(sx, sy) * _ks).round())
	if flip:
		dst = Rect2(dst.position + Vector2(dst.size.x, 0), Vector2(-dst.size.x, dst.size.y))
	var clip := Rect2(_o, DOTS * _k)
	# 패널 밖으로 나간 부분은 안 그린다 (걸어 들어오는 장면)
	var vis := Rect2(dst.position.min(dst.end), dst.size.abs()).intersection(clip)
	if vis.size.x <= 0:
		return
	if vis.size.x < absf(dst.size.x) - 0.5:
		var fx := (vis.position.x - minf(dst.position.x, dst.end.x)) / absf(dst.size.x)
		var fw := vis.size.x / absf(dst.size.x)
		var src := Rect2(Vector2(tex.get_size().x * (1.0 - fx - fw) if flip else tex.get_size().x * fx, 0), Vector2(tex.get_size().x * fw, tex.get_size().y))
		var d2 := Rect2(Vector2(vis.position.x + (vis.size.x if flip else 0.0), dst.position.y), Vector2(-vis.size.x if flip else vis.size.x, dst.size.y))
		draw_texture_rect_region(tex, d2, src, mod)
		return
	draw_texture_rect(tex, dst, false, mod)
	if name == "octo_front":
		Skins.draw_props(self, skin, "octo/octo_front", dst.size.y, dst.size.x, false, 0.0, 1.0, dst.position + Vector2(dst.size.x / 2.0, dst.size.y), -1.0)


func _backdrop() -> void:
	if _market:
		# 새벽 어시장: 어두운 청록 벽, 백열등, 젖은 타일 바닥
		_box(0, 0, DOTS.x, 36, Color("#1f3a40"))
		_box(0, 30, DOTS.x, 2, Color("#16292e"))
		for bx in [14, 46, 72]:
			_box(bx, 0, 1, 6, Color("#0e1a1d"))
			_box(bx - 2, 6, 5, 3, Color("#ffd27a"))
			_box(bx - 5, 9, 11, 1, Color("#ffd27a", 0.18))
		_box(4, 18, 10, 12, Color("#e8873a", 0.25))  # 멀리 좌판 천막 빛
		for ty in range(36, int(DOTS.y), 5):
			for tx in range(0, int(DOTS.x), 8):
				var c := Color("#3b5157") if ((tx / 8 + ty / 5) % 2 == 0) else Color("#334850")
				_box(tx, ty, 8, 5, c)
		_box(8, 50, 14, 2, Color("#7fd3e0", 0.35))  # 물웅덩이 반짝
		_box(52, 44, 10, 1, Color("#7fd3e0", 0.3))
	else:
		# 연구소 지하: 청록 벽 패널, 베이지 바닥
		_box(0, 0, DOTS.x, 36, Color("#1d4342"))
		for px in range(0, int(DOTS.x), 16):
			_box(px, 4, 1, 26, Color("#16302f"))
		_box(0, 30, DOTS.x, 2, Color("#122726"))
		for ty in range(36, int(DOTS.y), 5):
			for tx in range(0, int(DOTS.x), 8):
				var c := Color("#8a7f6a") if ((tx / 8 + ty / 5) % 2 == 0) else Color("#7d735f")
				_box(tx, ty, 8, 5, c)


func _ease(a: float, b: float, p: float) -> float:
	return clampf((p - a) / (b - a), 0.0, 1.0)


## 상인: 걸어와서 대야로 퍼 담기
func _scene_merchant() -> void:
	var p := _p()
	var walk := _ease(0.0, 0.35, p)
	var mx := lerpf(-14.0, 26.0, walk)
	var bob := 0.0 if walk >= 1.0 else -absf(sin(p * 40.0))
	var scoop := _ease(0.38, 0.62, p)
	# 대야 뒤쪽 테
	_box(48, 39, 24, 3, Color("#8f1f1f"))
	_box(49, 40, 22, 2, Color("#5c1414"))
	# 문어: 바닥에서 대야 안으로 포물선
	var ox := lerpf(40.0, 60.0, scoop)
	var oy := lerpf(48.0, 47.0, scoop) - sin(scoop * PI) * 18.0
	var wig := sin(p * 50.0) * 1.0 if scoop > 0.0 and scoop < 1.0 else 0.0
	_spr("octo_front", ox + wig, oy, false, 0.9 if scoop >= 1.0 else 1.0)
	# 대야 앞면 (문어를 가린다)
	_box(47, 42, 26, 10, Color("#d63a32"))
	_box(47, 42, 26, 2, Color("#f06a5a"))
	_box(49, 52, 22, 1, Color("#8f1f1f"))
	_box(52, 45, 3, 5, Color("#f06a5a", 0.5))
	# 상인
	_spr("market/merchant_side", mx, 52 + bob, false)
	if scoop >= 1.0:
		_splash(60, 40, _ease(0.62, 0.9, p))


## 고양이: 뛰어올라 덮치기, 앞발 아래 꿈틀
func _scene_cat() -> void:
	var p := _p()
	var jump := _ease(0.05, 0.42, p)
	var cx := lerpf(-10.0, 38.0, jump)
	var cy := 50.0 - sin(jump * PI) * 20.0
	var pinned := jump >= 1.0
	var squash := 0.7 + 0.06 * sin(p * 45.0) if pinned else 1.0
	var wig := sin(p * 38.0) * 1.5 if pinned else 0.0
	_spr("octo_front", 44 + wig, 50, false, squash, 1.0 + (1.0 - squash) * 0.6)
	if pinned:
		# 앞발: 문어 위를 꾹
		_box(39, 36 + (1.0 - squash) * 10.0, 7, 4, Color("#e89a4a"))
		_box(39, 39 + (1.0 - squash) * 10.0, 7, 1, Color("#b8692a"))
		_wiggle_marks(44, 32)
	_spr("market/cat_side", cx - (4.0 if pinned else 0.0), cy, false)


## 좌판 주인: "!" 외치고 가리키기, 가격표 철썩
func _scene_stall() -> void:
	var p := _p()
	_spr("market/stall_front", 16, 52)
	if p > 0.08:
		_bang(16, 14, _ease(0.08, 0.2, p))
	# 가리키는 팔 (주인 → 문어)
	var arm := _ease(0.15, 0.35, p)
	if arm > 0.0:
		var a := Vector2(24, 34)
		var b := a.lerp(Vector2(46, 38), arm)
		for k in 8:
			var q := a.lerp(b, k / 7.0)
			_box(q.x, q.y, 2, 2, Color("#e8c79a"))
	var shake := sin(p * 60.0) * 0.8 if p > 0.62 else 0.0
	_spr("octo_front", 56 + shake, 50)
	# 가격표: 위에서 날아와 철썩
	var slap := _ease(0.42, 0.6, p)
	if slap > 0.0:
		var sc := lerpf(1.8, 1.0, slap)
		var ty := lerpf(-10.0, 30.0, slap)
		_tag(56, ty, sc, slap >= 1.0)


## 연구원: 걸어와서 집게로 집어 들기
func _scene_aide() -> void:
	var p := _p()
	var walk := _ease(0.0, 0.35, p)
	var rx := lerpf(-14.0, 24.0, walk)
	var bob := 0.0 if walk >= 1.0 else -absf(sin(p * 40.0))
	var grab := _ease(0.38, 0.55, p)
	var lift := _ease(0.6, 0.95, p)
	var oy := 50.0 - lift * 12.0
	var wig := sin(p * 45.0) * 1.2 if lift > 0.0 else 0.0
	_spr("octo_front", 48 + wig, oy)
	_spr("researcher_side", rx, 52 + bob)
	if walk >= 1.0:
		# 집게: 손에서 문어까지 두 줄이 오므라든다
		var hand := Vector2(30, 34 - lift * 6.0)
		var tip_y := oy - 18.0
		var gap := lerpf(5.0, 1.0, grab)
		for k in 9:
			var q := hand.lerp(Vector2(44, tip_y), k / 8.0)
			_box(q.x, q.y - gap * k / 8.0, 1.5, 1.5, Color("#c9d1d6"))
			_box(q.x, q.y + gap * k / 8.0, 1.5, 1.5, Color("#8e989e"))
		if grab >= 1.0 and lift < 0.2:
			_bang(48, 20, 1.0)


## 감시 카메라: 빨간 경보 번쩍, 문어 얼음
func _scene_guard() -> void:
	var p := _p()
	_spr("camera_down", 16, 20)
	# 시야 원뿔
	var cone := Color("#ffd23f", 0.22)
	for k in 6:
		var w := 4.0 + k * 5.0
		_box(16 + k * 5.0 - w / 2.0 + k * 1.5, 18 + k * 5.0, w, 5, cone)
	_spr("octo_front", 46, 50)
	if p > 0.1:
		_bang(46, 18, _ease(0.1, 0.22, p))
	# 경보등: 빨간 깜빡임 (reduce_motion 이면 한 번만 옅게)
	var flash := 0.35 if reduce_motion else maxf(0.0, sin(p * TAU * 3.0)) * 0.45
	_box(0, 0, DOTS.x, DOTS.y, Color("#ff2a2a", flash))
	_box(64, 2, 8, 4, Color("#ff4040") if flash > 0.2 else Color("#5c1414"))


# ---------- 소품 ----------

func _splash(x: float, y: float, q: float) -> void:
	if q <= 0.0 or q >= 1.0:
		return
	var col := Color("#bfeaf2", 1.0 - q)
	for k in 6:
		var ang := PI + PI * (k + 0.5) / 6.0
		var r := 4.0 + q * 10.0
		_box(x + cos(ang) * r, y + sin(ang) * r * 0.8 + q * q * 6.0, 2, 2, col)


func _wiggle_marks(x: float, y: float) -> void:
	var on := int(_t * 10.0) % 2 == 0
	var col := Color("#ffffff", 0.8)
	_box(x - 10, y + (0 if on else 1), 2, 1, col)
	_box(x + 9, y + (1 if on else 0), 2, 1, col)
	_box(x - 12, y + 4, 2, 1, col)
	_box(x + 11, y + 4, 2, 1, col)


## 느낌표 말풍선 (q: 0→1 튀어나옴)
func _bang(x: float, y: float, q: float) -> void:
	var s := 0.6 + 0.4 * q
	_box(x - 4 * s, y - 6 * s, 8 * s, 10 * s, Color("#fff6e0"))
	_box(x - 1, y - 4 * s, 2, 5 * s, Color("#d63a32"))
	_box(x - 1, y + 2.5 * s, 2, 1.5, Color("#d63a32"))


## 가격표 "싱싱 문어 1마리"
func _tag(x: float, y: float, sc: float, stuck: bool) -> void:
	var w := 34.0 * sc
	var h := 8.0 * sc
	var tilt := -1.0 if stuck else 0.0
	_box(x - w / 2.0 + 1, y + 1 + tilt, w, h, Color(0, 0, 0, 0.35))
	_box(x - w / 2.0, y + tilt, w, h, Color("#fff6e0"))
	_box(x - w / 2.0, y + tilt, w, 1.5 * sc, Color("#d63a32"))
	_box(x - w / 2.0 + 1.5 * sc, y + tilt + 3.5 * sc, 1.5 * sc, 1.5 * sc, Color("#5a4a3a"))
	if font:
		var fs := int(maxf(9.0, 3.2 * sc * _k))
		var pos := _o + Vector2(x - w / 2.0 + 4.0 * sc, y + tilt + h * 0.82) * _k
		draw_string(font, pos.round(), "싱싱 문어 1마리", HORIZONTAL_ALIGNMENT_LEFT, (w - 5.0 * sc) * _k, fs, Color("#2a1e14"))


## 패널 아래 한마디 (장면 후반에 톡)
func _caption() -> void:
	if font == null:
		return
	var text: String = {
		"merchant": "첨벙!", "cat": "냐앙!", "stall": "거기 문어!", "guard": "삐—!", "aide": "잡았다!",
	}.get(_kind, "들켰다!")
	var q := 1.0 if reduce_motion else _ease(0.5, 0.65, _p())
	if q <= 0.0:
		return
	var fs := 30
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var y := _o.y + DOTS.y * _k + 52.0 + (1.0 - q) * 12.0
	var x := (size.x - w) / 2.0
	draw_string(font, Vector2(x + 2, y + 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6 * q))
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, q))
