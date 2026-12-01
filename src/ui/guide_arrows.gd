extends Control

## 판 위에 겹쳐 그리는 "다음 행동" 안내. 레벨의 "guide" 문자열을 main이 한 칸씩 넘겨 준다.
## - 이동(0~3): 문어 옆 칸에 그 방향으로 통통 튀는 큰 화살표
## - 대기(4):   문어 머리 위 말풍선 "⋯" + 문어 자리에서 퍼지는 톡 물결
## - 먹물(5~8): 조준 전에는 그리지 않는다 (main이 먹물 버튼을 깜빡임).
##              조준 중이면 그 방향으로 먹물색 화살표
## 입력은 받지 않고 규칙 상태도 읽지 않는다. main이 at/cell/action을 넣어 준다.

const MOVE_FILL := Color("#ffd23f")
const INK_FILL := Color("#4b3a78")
const OUTLINE := Color("#1f2a2e")
const LIGHT := Color("#fbf8f1")
const DIRS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const PX = preload("res://src/render/px_draw.gd")

var action := -1          # 안내할 행동. -1이면 숨김
var aiming := false       # 먹물 조준 중인지 (먹물 행동일 때만 의미)
var at := Vector2.ZERO    # 문어 칸 중심 (이 Control 좌표)
var cell := 48.0          # 칸 크기
var _t := 0.0
var _shown_at := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## 안내를 바꾼다. 같은 행동이 이어지면(→→) 칸이 바뀐 걸 알 수 있게 다시 나타나는 연출을 준다.
func show_action(a: int, pos: Vector2, cell_size: float, is_aiming: bool, restart := false) -> void:
	# main 이 매 프레임 부르므로, 바뀐 게 없으면 아무것도 안 한다 (다시 그리기는 _process 가 박자에 맞춰)
	if not restart and a == action and is_aiming == aiming and pos == at and cell_size == cell and visible == (a >= 0):
		return
	if restart or a != action or is_aiming != aiming:
		_shown_at = _t
	action = a
	at = pos
	cell = cell_size
	aiming = is_aiming
	visible = a >= 0
	set_process(visible)
	queue_redraw()


func clear() -> void:
	action = -1
	visible = false
	set_process(false)


var _last_beat := -1


## 그림이 실제로 바뀔 때만 다시 그린다: 나타나는 0.45초 동안은 매 프레임, 그 뒤엔 12fps 박자 (통통 튀기·말풍선이 도트 계단)
func _process(delta: float) -> void:
	_t += delta
	var beat := int(_t * 12.0)
	if _t - _shown_at < 0.45 or beat != _last_beat:
		_last_beat = beat
		queue_redraw()


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _draw() -> void:
	if action < 0:
		return
	# 문어가 움직이는 동안(약 0.25초) 기다렸다가 나타난다
	var since := _t - _shown_at
	var appear := _ease((since - 0.22) / 0.2)
	if appear <= 0.0:
		return
	if action < 4:
		_arrow(action, MOVE_FILL, OUTLINE, appear)
	elif action == 4:
		_wait_bubble(appear)
	elif aiming:
		_arrow(action - 5, INK_FILL, LIGHT, appear)


## 판과 같은 도트 격자로 그린다: 도트 한 칸 = 칸 크기 / 32 (board.gd GRID).
## 좌표는 문어 칸 중심(at)을 원점으로 그려서 판 도트와 칸이 맞는다. 투명도는 디더로 (px_draw.gd)
func _q() -> float:
	return cell / 32.0


## 문어 옆 칸에서 바깥쪽으로 통통 튀는 화살표 (튀는 높이도 도트 단위)
func _arrow(d: int, fill: Color, line: Color, appear: float) -> void:
	var q := _q()
	draw_set_transform(at)
	var dir: Vector2 = DIRS[d]
	var bounce := roundf(absf(sin(_t * 5.5)) * 4.0) * q
	var base := dir * (cell * 0.62 + bounce)
	var sc := cell / 48.0 * (0.6 + 0.4 * appear)
	var side := Vector2(-dir.y, dir.x)
	var L := 34.0 * sc
	var w := 8.0 * sc
	var hw := 17.0 * sc
	var hl := 16.0 * sc
	var pts := PackedVector2Array([
		base + side * w,
		base + dir * (L - hl) + side * w,
		base + dir * (L - hl) + side * hw,
		base + dir * L,
		base + dir * (L - hl) - side * hw,
		base + dir * (L - hl) - side * w,
		base - side * w,
	])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, 2.0 * q))
	PX.fill(self, q, sh, Color(0, 0, 0, 0.45 * appear))
	PX.fill(self, q, pts, Color(fill, appear))
	var closed := pts.duplicate()
	closed.append(pts[0])
	PX.polyline(self, q, closed, Color(line, appear), q * 2.0)
	draw_set_transform(Vector2.ZERO)


## 대기: 머리 위 말풍선 + 점 세 개가 차례로 통통, 문어 자리에 톡 물결
func _wait_bubble(appear: float) -> void:
	var q := _q()
	draw_set_transform(at)
	var sc := maxf(cell / 48.0, 0.95)  # 작은 칸에서도 말풍선은 읽히는 크기로
	# 물결 (톡 치는 느낌): 계단으로 커지고 디더로 사라짐
	var u := floorf(fmod(_t, 1.2) / 1.2 * 6.0) / 6.0
	PX.arc(self, q, Vector2.ZERO, cell * (0.3 + u * 0.45), 0, TAU, Color(MOVE_FILL, 0.9 * (1.0 - u) * appear), q * 2.0)
	# 말풍선: 도트 상자 (모서리 한 칸 깎음)
	var bob := roundf(sin(_t * 3.0) * 1.5) * q
	var c := Vector2(0, -cell * 0.95 + bob)
	var box := Rect2(c - Vector2(26, 15) * sc, Vector2(52, 30) * sc)
	PX.rect(self, q, Rect2(box.position + Vector2(0, 2 * q), box.size), Color(0, 0, 0, 0.45 * appear))
	PX.rect(self, q, box, Color(MOVE_FILL, appear))
	PX.rect(self, q, box, Color(OUTLINE, appear), false)
	PX.rect(self, q, box.grow(-q), Color(OUTLINE, appear), false)
	# 꼬리
	var tail := PackedVector2Array([c + Vector2(-6, 13) * sc, c + Vector2(6, 13) * sc, c + Vector2(0, 22) * sc])
	PX.fill(self, q, tail, Color(MOVE_FILL, appear))
	PX.polyline(self, q, PackedVector2Array([tail[0], tail[2], tail[1]]), Color(OUTLINE, appear), q * 2.0)
	for i in 3:
		var hop := roundf(maxf(0.0, sin(_t * 6.0 - i * 0.9)) * 3.0) * q
		PX.disc(self, q, c + Vector2((i - 1) * 13.0 * sc, -hop), 4.2 * sc, Color(OUTLINE, appear))
	draw_set_transform(Vector2.ZERO)
