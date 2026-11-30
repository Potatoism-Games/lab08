# 클리어 축하 꽃가루. 결과 창 위에 깔리는 투명한 Control (입력은 통과시킨다).
# 연출만 하고 게임 상태는 보지 않는다.
extends Control

var _bits: Array = []
var _rng := RandomNumberGenerator.new()
var colors: Array[Color] = [Color("#ffd166"), Color("#ff5a54"), Color("#5ad6f2"), Color("#f4efe4")]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()


## at 에서 n 개를 위쪽 부채꼴로 쏜다. spread 는 라디안, power 는 초속(px)
func burst(at: Vector2, n: int, power := 520.0, spread := 1.4, up := -PI / 2) -> void:
	for i in n:
		var a := up + (_rng.randf() - 0.5) * spread
		var v := Vector2(cos(a), sin(a)) * power * (0.45 + _rng.randf() * 0.75)
		_bits.append({
			"p": at, "v": v, "rot": _rng.randf() * TAU, "spin": (_rng.randf() - 0.5) * 14.0,
			"w": 5.0 + _rng.randf() * 6.0, "h": 3.0 + _rng.randf() * 4.0,
			"col": colors[_rng.randi() % colors.size()], "life": 0.0, "max": 1.4 + _rng.randf() * 0.9,
			"phase": _rng.randf() * TAU,
		})
	set_process(true)


func clear_all() -> void:
	_bits.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _bits.is_empty():
		set_process(false)
		return
	var dt := minf(delta, 0.05)
	for b in _bits:
		b["life"] += dt
		var v: Vector2 = b["v"]
		v.y += 900.0 * dt  # 중력
		v.x *= pow(0.35, dt)  # 공기 저항
		v.y = minf(v.y, 260.0 + 120.0 * sin(b["life"] * 6.0 + b["phase"]))  # 팔랑팔랑 떨어짐
		b["v"] = v
		b["p"] += v * dt
		b["rot"] += b["spin"] * dt
	_bits = _bits.filter(func(b): return b["life"] < b["max"])
	queue_redraw()


func _draw() -> void:
	for b in _bits:
		var t: float = b["life"] / b["max"]
		var a := 1.0 if t < 0.75 else 1.0 - (t - 0.75) / 0.25
		var flip := absf(cos(b["life"] * 9.0 + b["phase"]))  # 뒤집히며 납작해짐
		draw_set_transform(b["p"], b["rot"], Vector2(1.0, 0.25 + 0.75 * flip))
		var w: float = b["w"]
		var h: float = b["h"]
		draw_rect(Rect2(Vector2(-w / 2, -h / 2), Vector2(w, h)), Color(b["col"], a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
