extends Control

## 방 시작 대화창: 화면 아래에 얼굴 + 말풍선. 톡 하면 다음 줄, 다 읽으면 닫힌다.
## 레벨의 "talk": ["대사", "연구원: 대사"] 를 main이 넘긴다 (화자 구분은 story.gd parse_line).
## 떠 있는 동안 판을 덮어서 탭이 대기로 새지 않게 한다 (mouse_filter STOP).

signal finished

const Story = preload("res://src/game/story.gd")
const PixelFrame = preload("res://src/ui/pixel_frame.gd")
const Skins = preload("res://src/game/skins.gd")
const OCTO_FRONT := "octo/octo_front"
const OCTO_DOTS := Vector2(28, 26)  # 기본 08 앞모습 크기. 모자 달린 스킨도 얼굴은 같은 크기로
const TYPE_CPS := 22.0
const BOX_H := 112.0

var font: Font
var font_bold: Font
var pal: Dictionary = {}
var sfx: Node
var dot := 1.5  # 판 도트 한 칸 (main 이 board._q() 로 넣어 준다). 얼굴은 이 크기의 정수 배로

var skin := "classic"  # 08 얼굴에 입힐 스킨 id (main 이 _apply_skin 에서 넣어 준다)

var _lines: Array = []
var _i := 0
var _t := 0.0
var _faces := {}
var _open_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	for who in Story.SPEAKERS:
		if who == "octo":
			continue  # 08은 고른 스킨으로 그린다 (_draw)
		var p: String = Story.SPEAKERS[who]["face"]
		# 얼굴도 판과 같은 도트 격자: 원래 도트 크기로 줄인 octo_px 를 쓴다
		var px := p.replace("/sprites/octo/", "/sprites/octo_px/")
		if ResourceLoader.exists(px):
			p = px
		if ResourceLoader.exists(p):
			_faces[who] = load(p)


func is_open() -> bool:
	return visible


func play(lines: Array) -> void:
	_lines = []
	for l in lines:
		_lines.append(Story.parse_line(String(l)))
	if _lines.is_empty():
		return
	_i = 0
	_t = 0.0
	_open_t = 0.0
	visible = true
	set_process(true)
	_blip()


func _process(delta: float) -> void:
	_t += delta
	_open_t += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


## 톡 / 스페이스: 줄이 아직 써지는 중이면 다 보여 주고, 아니면 다음 줄
func advance() -> void:
	if not visible:
		return
	var full := String(_lines[_i]["text"]).length()
	if _t * TYPE_CPS < full:
		_t = full / TYPE_CPS + 0.01
		return
	if _i + 1 < _lines.size():
		_i += 1
		_t = 0.0
		_blip()
	else:
		close()


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	finished.emit()


func _blip() -> void:
	if sfx:
		sfx.play("tap")


func _draw() -> void:
	if _lines.is_empty():
		return
	var line: Dictionary = _lines[_i]
	var who: String = line["who"]
	var text: String = line["text"]
	var paper: Color = pal.get("paper", Color("#efe8d8"))
	var ink: Color = pal.get("ink", Color("#1f2a2e"))
	var accent: Color = pal.get("red", Color("#d8473c")) if who == "octo" else pal.get("blue", Color("#1f7c8c"))
	var shade: Color = pal.get("shade", Color("#24403f"))
	# 판을 살짝 어둡게 해서 대화 중임을 알린다
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.18 * minf(1.0, _open_t / 0.2)))
	# 아래에서 톡 올라오는 상자
	var rise := (1.0 - minf(1.0, _open_t / 0.18)) * 30.0
	var box := Rect2(Vector2(6, size.y - BOX_H - 8 + rise), Vector2(size.x - 16, BOX_H))
	draw_style_box(PixelFrame.box(paper, shade, 1, 1, true, 0), box)
	# 얼굴: 테두리 상자 + 스프라이트 (말할 때 살짝 들썩)
	var face_r := Rect2(box.position + Vector2(12, 14), Vector2(80, 80))
	draw_rect(face_r, Color(accent, 0.18))
	draw_rect(face_r, accent, false, 3.0)
	var tex: Texture2D = Skins.tex(OCTO_FRONT, skin) if who == "octo" else _faces.get(who)
	if tex:
		var typing := _t * TYPE_CPS < text.length()
		var ts := tex.get_size()
		# 도트 한 칸 = 판 도트 × 정수 (70px 상자에 가장 가깝게), 들썩임도 그 도트 단위
		var fit := OCTO_DOTS if who == "octo" else ts
		var k := maxf(1.0, roundf(minf(70.0 / fit.x, 70.0 / fit.y) / dot))
		var u := dot * k
		var bob := -roundf(absf(sin(_t * 18.0)) * 2.0) * u if typing else 0.0
		var ds := ts * u
		var room := face_r.size - ds
		# 모자·헬멧으로 키가 큰 스킨은 발을 맞추고 모자가 상자 위로 나오게
		var pos := ((face_r.position + Vector2(room.x / 2, minf(room.y / 2, room.y))) / u).round() * u + Vector2(0, bob)
		draw_texture_rect(tex, Rect2(pos, ds), false)
		if who == "octo":
			Skins.draw_props(self, skin, OCTO_FRONT, ds.y, ds.x, false, 0.0, 1.0, pos + Vector2(ds.x / 2, ds.y), -1.0)
	# 이름표
	var fb := font_bold if font_bold else ThemeDB.fallback_font
	var f := font if font else fb
	var name: String = Story.SPEAKERS[who]["name"]
	var tx := face_r.end.x + 14
	draw_string(fb, Vector2(tx, box.position.y + 32), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, accent)
	# 대사 (타자 치듯, 자동 줄바꿈)
	var n := clampi(int(_t * TYPE_CPS), 0, text.length())
	var width := box.end.x - tx - 16
	draw_multiline_string(f, Vector2(tx, box.position.y + 60), text.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, width, 18, 2, ink)
	# 다 써졌으면 ▼ 깜빡 (다음 줄 / 닫기)
	if n >= text.length():
		var a := 0.5 + 0.5 * sin(_t * 6.0)
		var p := Vector2(box.end.x - 22, box.end.y - 18 + sin(_t * 6.0) * 2.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -5), p + Vector2(7, -5), p + Vector2(0, 4)]), Color(ink, a))
		if _lines.size() > 1:
			draw_string(f, Vector2(box.end.x - 70, box.end.y - 12), "%d/%d" % [_i + 1, _lines.size()], HORIZONTAL_ALIGNMENT_RIGHT, 36, 12, Color(ink, 0.45))
