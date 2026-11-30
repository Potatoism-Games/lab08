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


func _process(delta: float) -> void:
	_t += delta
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


## 문어 옆 칸에서 바깥쪽으로 통통 튀는 화살표
func _arrow(d: int, fill: Color, line: Color, appear: float) -> void:
	var dir: Vector2 = DIRS[d]
	var bounce := absf(sin(_t * 5.5)) * cell * 0.14
	var base := at + dir * (cell * 0.62 + bounce)
	var sc := cell / 48.0 * (0.6 + 0.4 * appear)
	var side := Vector2(-dir.y, dir.x)
	# 화살표 모양: 몸통 + 머리 (손끝 기준이 base)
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
	var f := fill
	f.a = appear
	var o := line
	o.a = appear
	# 그림자 → 채움 → 테두리
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, 3.0 * sc))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.25 * appear))
	draw_colored_polygon(pts, f)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, o, maxf(2.0, 3.0 * sc), true)


## 대기: 머리 위 말풍선 + 점 세 개가 차례로 통통, 문어 자리에 톡 물결
func _wait_bubble(appear: float) -> void:
	var sc := maxf(cell / 48.0, 0.95)  # 작은 칸에서도 말풍선은 읽히는 크기로
	# 물결 (톡 치는 느낌)
	var u := fmod(_t, 1.2) / 1.2
	var rc := MOVE_FILL
	rc.a = 0.8 * (1.0 - u) * appear
	draw_arc(at, cell * (0.3 + u * 0.45), 0, TAU, 40, rc, maxf(2.0, 4.0 * sc * (1.0 - u)), true)
	# 말풍선
	var bob := sin(_t * 3.0) * 2.0 * sc
	var c := at + Vector2(0, -cell * 0.95 + bob)
	var box := Rect2(c - Vector2(26, 15) * sc, Vector2(52, 30) * sc)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(MOVE_FILL, appear)
	sb.border_color = Color(OUTLINE, appear)
	sb.set_border_width_all(int(maxf(2.0, 3.0 * sc)))
	sb.set_corner_radius_all(int(15 * sc))
	sb.shadow_color = Color(0, 0, 0, 0.25 * appear)
	sb.shadow_offset = Vector2(0, 3 * sc)
	draw_style_box(sb, box)
	# 꼬리
	var tail := PackedVector2Array([
		c + Vector2(-6, 13) * sc, c + Vector2(6, 13) * sc, c + Vector2(0, 22) * sc])
	draw_colored_polygon(tail, Color(MOVE_FILL, appear))
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), Color(OUTLINE, appear), maxf(2.0, 3.0 * sc), true)
	for i in 3:
		var hop := maxf(0.0, sin(_t * 6.0 - i * 0.9)) * 4.0 * sc
		draw_circle(c + Vector2((i - 1) * 13.0 * sc, -hop), 4.2 * sc, Color(OUTLINE, appear))
