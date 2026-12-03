# 스킨 성능 측정 (setup.py 가 만든 임시 복사본에서만 자동 실행된다. 게임에는 들어가지 않음).
# 프레임마다 "스크립트 시작 → 그리기 명령 끝" CPU 시간을 재서 BENCH 줄로 출력한다. 웹은 브라우저 콘솔에서 읽는다.
extends Node

var _main
var _t0 := 0
var _cpu: Array = []
var _gap: Array = []
var _last := 0


func _ready() -> void:
	process_priority = -100000
	if not OS.has_feature("web"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 60
	RenderingServer.frame_post_draw.connect(func():
		if _t0 > 0:
			_cpu.append((Time.get_ticks_usec() - _t0) / 1000.0))
	_run.call_deferred()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_gap.append((now - _last) / 1000.0)
	_last = now
	_t0 = now


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## 동작 하나(act)를 하고 sec 초 동안 프레임을 잰다. sync = 동작 호출 자체가 걸린 시간
func _step(name: String, sec: float, act: Callable) -> void:
	await _wait(0.4)
	_cpu.clear()
	_gap.clear()
	var a := Time.get_ticks_usec()
	act.call()
	var sync := (Time.get_ticks_usec() - a) / 1000.0
	await _wait(sec)
	var c := _cpu.duplicate()
	var g := _gap.duplicate()
	c.sort()
	g.sort()
	var sum := 0.0
	for v in c:
		sum += v
	var late := 0
	for v in g:
		late += 1 if v > 25.0 else 0
	print("BENCH %-14s sync=%.2f cpu_avg=%.2f cpu_p95=%.2f cpu_max=%.2f gap_max=%.1f late=%d/%d" % [name, sync,
		sum / maxi(1, c.size()), c[int(c.size() * 0.95)], c[-1], g[-1], late, g.size()])


func _run() -> void:
	await _wait(3.0)
	_main = get_tree().current_scene
	var sc = _main.skin_screen
	print("BENCH skins=%d web=%s" % [sc.entries().size(), OS.has_feature("web")])
	await _step("room_open", 2.0, func(): _main._start(8))
	for id in ["lab", "golden", "pirate", "cat"]:
		await _step("equip_" + id, 1.0, func():
			_main.board.skin = id
			_main.board.queue_redraw())
	await _step("screen_open", 2.0, func(): _main._show_skins())
	await _step("screen_idle", 4.0, func(): pass)
	var sb: ScrollContainer = sc.column.get_child(sc.column.get_child_count() - 1)
	var end := sb.get_v_scroll_bar().max_value - sb.size.y
	await _step("scroll_all", 6.0, func():
		create_tween().tween_property(sb, "scroll_vertical", int(end), 5.5))
	await _step("select", 1.5, func(): sc._select("golden"))
	await _step("room_after", 2.0, func(): _main._start(9))
	print("BENCH mem_static=%.1fMB tex=%.1fMB" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	print("BENCH done")
	if not OS.has_feature("web"):
		get_tree().quit()
