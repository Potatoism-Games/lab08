extends Control

## 이야기 컷씬: 컷마다 그림 + 한 줄 자막. 탭하면 다음 컷 (자막이 아직 써지는 중이면 먼저 다 보여 줌),
## 오른쪽 위 "건너뛰기". 그림 파일이 없으면 단색 자리표시에 장면 설명을 적는다.
## 컷 데이터 형식은 src/game/story.gd. {"card": true, ...} 는 글자만 있는 마지막 카드(다음 챕터 예고).
## 규칙·상태는 읽지 않는다. main이 play()로 컷 목록과 끝났을 때 할 일을 넘긴다.

signal finished

const TYPE_CPS := 14.0      # 자막 글자 속도 (초당 글자)
const FADE := 0.35

var font: Font
var font_bold: Font
var pal: Dictionary = {}
var sfx: Node

var _cuts: Array = []
var _i := 0
var _t := 0.0              # 지금 컷이 시작된 뒤 지난 시간
var _tex: Texture2D
var _prev_tex: Texture2D
var _prev_cut: Dictionary = {}
var _prev_fade := 0.0
var _skip_rect := Rect2()
var _done_cb: Callable


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


## 컷 목록을 처음부터 보여 준다. 다 보거나 건너뛰면 on_done을 부른다.
func play(cuts: Array, on_done: Callable = Callable()) -> void:
	_cuts = cuts
	_done_cb = on_done
	_i = 0
	_prev_cut = {}
	_prev_tex = null
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_enter(0)
	set_process(true)


## 개발용: 특정 컷에서 바로 멈춘 화면 (스크린샷)
func show_cut(cuts: Array, i: int, at_t := 9.0) -> void:
	_cuts = cuts
	visible = true
	modulate.a = 1.0
	_enter(clampi(i, 0, cuts.size() - 1))
	_prev_cut = {}
	_t = at_t
	set_process(true)


func _enter(i: int) -> void:
	if not _cuts.is_empty() and _i < _cuts.size() and i != _i:
		_prev_cut = _cuts[_i]
		_prev_tex = _tex
		_prev_fade = 1.0
	_i = i
	_t = 0.0
	var c: Dictionary = _cuts[i]
	_tex = null
	var path := String(c.get("img", ""))
	if path != "" and ResourceLoader.exists(path):
		_tex = load(path)
	if sfx:
		sfx.play("sting_in")


func _process(delta: float) -> void:
	_t += delta
	_prev_fade = maxf(0.0, _prev_fade - delta / FADE)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var key: bool = event is InputEventKey and event.pressed and not event.echo and \
		event.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT, KEY_ESCAPE]
	if not (tap or key):
		return
	accept_event()
	if (tap and _skip_rect.has_point(event.position)) or (key and event.keycode == KEY_ESCAPE):
		_finish()
		return
	_advance()


## 키보드는 main이 먼저 받으므로 컷씬이 떠 있으면 여기서도 받는다
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		_gui_input(event)
		get_viewport().set_input_as_handled()


func _advance() -> void:
	if not visible:
		return
	var c: Dictionary = _cuts[_i]
	var full := String(c.get("text", "")).length()
	if not c.get("card", false) and _t * TYPE_CPS < full:
		_t = full / TYPE_CPS + 0.01  # 자막 먼저 다 보여 주기
		return
	if sfx:
		sfx.play("tap")
	if _i + 1 < _cuts.size():
		_enter(_i + 1)
	else:
		_finish()


func _finish() -> void:
	if not visible:
		return
	set_process(false)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		visible = false
		finished.emit()
		if _done_cb.is_valid():
			_done_cb.call())


# ---------- 그리기 ----------

func _draw() -> void:
	if _cuts.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d1416"))
	if not _prev_cut.is_empty() and _prev_fade > 0.0:
		_draw_cut(_prev_cut, _prev_tex, 9.0, 1.0)
	var a := 1.0 - _prev_fade
	_draw_cut(_cuts[_i], _tex, _t, a)
	_draw_chrome()


func _draw_cut(c: Dictionary, tex: Texture2D, t: float, a: float) -> void:
	if c.get("card", false):
		_draw_card(c, t, a)
		return
	# 그림: 화면 가득 늘리지 않고 액자 패널로. 도트 하나가 정수 배(보통 2px)가 되게 맞춰서
	# 픽셀이 고르게 보이게 한다. 확대(켄 번스)는 도트 격자를 깨므로 쓰지 않고, 들어올 때 살짝 내려앉기만
	var pr := _panel_rect(tex)
	var drop := (1.0 - minf(1.0, t / 0.25)) * 6.0
	pr.position.y -= roundf(drop / 2.0) * 2.0
	_draw_frame(pr, a)
	if tex:
		draw_texture_rect(tex, pr, false, Color(1, 1, 1, a))
	else:
		_draw_placeholder(c, pr, 1.0, a)
	# 자막: 패널 아래, 타자 치듯
	var text := String(c.get("text", ""))
	var n := clampi(int(t * TYPE_CPS), 0, text.length())
	var shown := text.substr(0, n)
	var fs := 24
	var f := font_bold if font_bold else ThemeDB.fallback_font
	# 좁은 화면에서는 한 줄에 들어가게 글자를 줄인다 (양옆 여백 28)
	while fs > 16 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 56:
		fs -= 1
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := (size.x - w) / 2
	var y := minf(pr.end.y + 52.0, size.y - 76.0)
	draw_string(f, Vector2(x + 2, y + 3), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6 * a))
	draw_string(f, Vector2(x, y), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


const SRC_SCALE := 4.0     # assets/story/*.png 은 도트 하나를 4x4로 키워 저장 (tools/pixelize_story.py SCALE)
const PANEL_TOP := 70.0    # 건너뛰기 버튼 아래
const PANEL_BOTTOM := 150.0  # 자막·진행 점 자리


## 그림 패널 자리: 화면 안에 들어가는 가장 큰 정수 배율 (도트 = k px). 1배도 안 들어가면 그냥 맞춘다
func _panel_rect(tex: Texture2D) -> Rect2:
	var dots := Vector2(170, 302)
	if tex:
		dots = tex.get_size() / SRC_SCALE
	var avail := Vector2(size.x - 32.0, size.y - PANEL_TOP - PANEL_BOTTOM)
	var fit := minf(avail.x / dots.x, avail.y / dots.y)
	var k := floorf(fit) if fit >= 1.0 else fit
	var ds := dots * k
	var pos := Vector2(roundf((size.x - ds.x) / 2.0), PANEL_TOP + roundf((avail.y - ds.y) / 2.0))
	return Rect2(pos, ds)


## 픽셀 액자: 바깥 그림자 + 밝은 테 + 어두운 안쪽 선, 모서리는 한 칸 깎는다
func _draw_frame(r: Rect2, a: float) -> void:
	var u := 3.0
	var shadow := Color(0, 0, 0, 0.5 * a)
	var rim := Color(Color("#e8dcc0"), a)
	var inner := Color(Color("#1a1410"), a)
	draw_rect(Rect2(r.position + Vector2(u * 2, u * 2), r.size + Vector2(u * 2, u * 2)), shadow)
	var o := r.grow(u * 2)
	draw_rect(Rect2(o.position + Vector2(u, 0), Vector2(o.size.x - u * 2, o.size.y)), rim)
	draw_rect(Rect2(o.position + Vector2(0, u), Vector2(o.size.x, o.size.y - u * 2)), rim)
	draw_rect(r.grow(u), inner)


## 그림이 아직 없을 때: 컷 색 면 + 픽셀 격자 + 장면 설명 (어떤 그림이 들어갈지)
func _draw_placeholder(c: Dictionary, area: Rect2, _zoom: float, a: float) -> void:
	var tint: Color = c.get("tint", Color("#24403f"))
	draw_rect(area, Color(tint, a))
	var cell := 24.0
	var line := Color(1, 1, 1, 0.04 * a)
	var gx := area.position.x
	while gx < area.end.x:
		draw_line(Vector2(gx, area.position.y), Vector2(gx, area.end.y), line, 1.0)
		gx += cell
	var gy := area.position.y
	while gy < area.end.y:
		draw_line(Vector2(area.position.x, gy), Vector2(area.end.x, gy), line, 1.0)
		gy += cell
	var f := font if font else ThemeDB.fallback_font
	var lines := String(c.get("scene", "")).split("\n")
	var y := area.position.y + area.size.y * 0.38
	draw_string(f, Vector2(area.position.x, y - 40), "[ 그림 자리 ]", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 14, Color(1, 1, 1, 0.35 * a))
	for ln in lines:
		draw_string(f, Vector2(area.position.x, y), ln, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 18, Color(1, 1, 1, 0.55 * a))
		y += 28


## 다음 챕터 예고 카드: 바다색 화면에 거품이 올라온다
func _draw_card(c: Dictionary, t: float, a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Color("#0f3d52"), a))
	for k in 10:
		var r := size.y * 0.18 * (k + 1) / 10.0
		draw_rect(Rect2(0, size.y - r, size.x, r), Color(0, 0, 0, 0.035 * a))
	for k in 14:
		var seed_x := fmod(k * 97.3, size.x)
		var speed := 30.0 + fmod(k * 13.7, 40.0)
		var by := size.y - fmod(t * speed + k * 61.0, size.y + 40)
		var bx := seed_x + sin(t * 1.3 + k) * 8.0
		draw_arc(Vector2(bx, by), 3.0 + fmod(k * 2.3, 6.0), 0, TAU, 16, Color(1, 1, 1, 0.25 * a), 2.0, true)
	var f := font if font else ThemeDB.fallback_font
	var fb := font_bold if font_bold else f
	var pop := minf(1.0, t / 0.4)
	var cy := size.y * 0.42
	draw_string(f, Vector2(0, cy - 46), String(c.get("kicker", "")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(1, 1, 1, 0.7 * a * pop))
	var title_y := cy + 8 + (1.0 - pop) * 20.0
	draw_string(fb, Vector2(3, title_y + 4), String(c.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, Color(0, 0, 0, 0.4 * a * pop))
	draw_string(fb, Vector2(0, title_y), String(c.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, Color(Color("#ffd23f"), a * pop))
	# "준비 중" 도장
	var sub := String(c.get("sub", ""))
	if sub != "" and t > 0.5:
		var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28
		var box := Rect2(Vector2((size.x - sw) / 2, cy + 40), Vector2(sw, 34))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = Color(1, 1, 1, 0.7 * a)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		draw_style_box(sb, box)
		draw_string(f, Vector2(box.position.x, box.position.y + 24), sub, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, Color(1, 1, 1, 0.8 * a))


## 건너뛰기, 진행 점, "톡" 안내
func _draw_chrome() -> void:
	var f := font_bold if font_bold else ThemeDB.fallback_font
	var last := _i >= _cuts.size() - 1
	var label := "닫기" if last else "건너뛰기"
	var lw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 28
	_skip_rect = Rect2(Vector2(size.x - lw - 14, 18), Vector2(lw, 36))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.border_color = Color(1, 1, 1, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	draw_style_box(sb, _skip_rect)
	draw_string(f, Vector2(_skip_rect.position.x, _skip_rect.position.y + 24), label, HORIZONTAL_ALIGNMENT_CENTER, _skip_rect.size.x, 15, Color(1, 1, 1, 0.9))
	# 진행 점
	var n := _cuts.size()
	var x0 := size.x / 2 - (n - 1) * 9.0
	for k in n:
		var on := k == _i
		draw_circle(Vector2(x0 + k * 18.0, size.y - 52), 5.0 if on else 3.5, Color(1, 1, 1, 0.9 if on else 0.35))
	# 자막을 다 보여 줬으면 "톡" 안내가 깜빡
	var c: Dictionary = _cuts[_i]
	var typed: bool = c.get("card", false) or _t * TYPE_CPS >= String(c.get("text", "")).length() + 4
	if typed:
		var blink := 0.35 + 0.35 * sin(_t * 4.0)
		draw_string(font if font else f, Vector2(0, size.y - 22), "톡 하면 다음", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(1, 1, 1, blink))
