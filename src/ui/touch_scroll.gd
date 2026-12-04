extends Node

## 세로 목록(ScrollContainer)을 손가락으로 끌어 스크롤하고, 빨리 튕기면 관성으로 더 미끄러지게 한다.
## 2026-12-02 모바일 버그: 목록을 끌거나 튕기면 스크롤 대신 방이 열렸다 (꾹 누른 뒤 끌어야만 스크롤됨).
##
## 규칙
## - 손가락이 닿은 뒤 움직인 거리가 SLOP 를 넘으면 그 손짓은 스크롤이다. 바로 손가락을 따라 움직인다 (길게 누를 필요 없음).
##   그 순간 눌려 있던 버튼·카드의 누름은 취소된다 (손을 떼도 안 눌림).
## - 탭(방 열기 등)은 손을 뗄 때만, 그리고 SLOP 안에서만. 목록 안 카드는 tap_ok() 로 확인한다.
## - 관성으로 미끄러지는 중에 탭하면 멈추기만 하고 아무것도 열지 않는다.
## - 진짜 터치(ScreenTouch/ScreenDrag)와 마우스를 둘 다 받는다. project.godot 의 emulate_mouse_from_touch 가 켜져 있어
##   터치 하나에 가짜 마우스 이벤트(device == DEVICE_ID_EMULATION)도 따라오는데, 그건 스크롤 계산에 쓰지 않는다 (두 번 세지 않게).
## - ScrollContainer 자체의 터치 끌기는 끈다 (scroll_deadzone 을 아주 크게): 두 스크롤이 다투지 않게.
##
## - 화면이 숨겨지거나 앱이 뒤로 가면 손짓을 버린다. 터치 하나에서 가짜 마우스 놓기가 ScreenTouch 놓기보다 먼저 와서,
##   카드 탭으로 방이 열리면 목록은 이미 숨겨진 뒤다. 그때 놓기를 놓쳐 "누르는 중"으로 굳으면 돌아와서 스크롤이 튀거나 죽는다
##   (2026-12-05 버그. 아이폰 사파리는 손가락 번호가 매번 바뀌어 저절로 풀리지도 않았다).
##
## 쓰는 법: var ts := TouchScroll.attach(scroll)  → 카드의 놓기 처리에서 if ts.tap_ok(): ...

const SLOP := 10.0          # 탭으로 치는 최대 이동 (논리 px. 화면을 390 폭으로 늘이므로 기기 DPI 와 상관없이 손가락 크기에 비례)
const FRICTION := 4.0       # 관성 감속 (1/초). 클수록 빨리 멈춤
const MIN_FLING := 60.0     # 이보다 느리면 관성 없음 (px/초)
const STOP_TAP_SPEED := 120.0  # 이보다 빨리 미끄러지는 중의 탭은 "멈추기"로만 쓴다
const SAMPLE_MS := 90       # 놓을 때 속도를 잴 최근 구간

var scroll: ScrollContainer
var blocked := Callable()   # 목록 위에 다른 창이 떠 있으면 true 를 돌려주는 함수 (있으면 그동안 새 손짓을 안 받음)

var _down := false
var _touch_index := -1      # 지금 따라가는 손가락 (-1 = 마우스)
var _start := Vector2.ZERO
var _last_y := 0.0          # 지난번 손가락 높이
var _pos := 0.0             # 스크롤 위치 (소수까지)
var _dragging := false
var _tap_ok := false        # 마지막 손짓이 탭으로 쳐 주는지
var _vel := 0.0             # 관성 속도 (px/초, + 면 아래로 내림 = scroll 증가)
var _samples: Array = []    # [ [ms, y], ... ]
var _injecting := false


static func attach(sc: ScrollContainer) -> Node:
	var ts = load("res://src/ui/touch_scroll.gd").new()
	ts.scroll = sc
	sc.scroll_deadzone = 100000  # 기본 터치 끌기 끔
	sc.add_child(ts)
	sc.visibility_changed.connect(ts.reset)
	return ts


func _ready() -> void:
	set_process(false)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset()


## 하던 손짓과 관성을 버린다 (화면 전환, 앱이 뒤로 갈 때)
func reset() -> void:
	_down = false
	_dragging = false
	_tap_ok = false
	_stop_fling()


## 카드·버튼 놓기에서: 이번 손짓을 탭으로 쳐 줘도 되나
func tap_ok() -> bool:
	return _tap_ok and not _dragging


func is_flinging() -> bool:
	return absf(_vel) > 0.0


func _input(event: InputEvent) -> void:
	if _injecting or scroll == null or not scroll.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_on_button(event.pressed, event.position, event.index)
		if event.canceled:
			reset()  # 시스템이 가로챈 터치 (알림 내리기 등)
	elif event is InputEventScreenDrag:
		if _down and event.index == _touch_index:
			_on_move(event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_on_button(event.pressed, event.position, -1)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_stop_fling()  # 휠은 ScrollContainer 가 처리
			_pos = scroll.scroll_vertical
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _down and _touch_index == -1:
			_on_move(event.position)


func _on_button(pressed: bool, p: Vector2, index: int) -> void:
	if pressed:
		if not scroll.get_global_rect().has_point(p) or (blocked.is_valid() and blocked.call()):
			return
		# 이미 다른 손가락이 있으면 새 손가락을 따라간다 (옛 손가락의 놓기를 놓쳤어도 스크롤이 죽지 않게). 탭으로는 안 침
		var second := _down and index != _touch_index
		var was_fast := absf(_vel) >= STOP_TAP_SPEED
		_stop_fling()
		_down = true
		_touch_index = index
		_start = p
		_last_y = p.y
		_pos = scroll.scroll_vertical
		_dragging = false
		_tap_ok = not was_fast and not second
		_samples = [[Time.get_ticks_msec(), p.y]]
		if was_fast:
			# 미끄러지는 중 탭 = 멈추기만. 이 누름이 버튼을 누르지 않게 GUI 처리 뒤에 취소
			_cancel_gui_press.call_deferred()
		return
	if not _down or index != _touch_index:
		return
	_down = false
	if _dragging:
		_tap_ok = false
		_vel = _release_velocity()
		if absf(_vel) >= MIN_FLING:
			set_process(true)
		else:
			_vel = 0.0


func _on_move(p: Vector2) -> void:
	var now := Time.get_ticks_msec()
	_samples.append([now, p.y])
	while _samples.size() > 2 and now - int(_samples[0][0]) > SAMPLE_MS:
		_samples.pop_front()
	if not _dragging and p.distance_to(_start) > SLOP:
		_dragging = true
		_tap_ok = false
		_cancel_gui_press()
	if _dragging:
		_set_pos(_pos - (p.y - _last_y))
		_last_y = p.y


func _release_velocity() -> float:
	# 놓는 순간을 마지막 표본으로: 멈췄다가 놓으면 속도 0 (천천히 끌다 놓은 건 관성 없음)
	var now := Time.get_ticks_msec()
	if _samples.is_empty():
		return 0.0
	_samples.append([now, _samples[_samples.size() - 1][1]])
	while _samples.size() > 2 and now - int(_samples[0][0]) > SAMPLE_MS:
		_samples.pop_front()
	var a: Array = _samples[0]
	var b: Array = _samples[_samples.size() - 1]
	var dt := (int(b[0]) - int(a[0])) / 1000.0
	if dt <= 0.0:
		return 0.0
	# 손가락이 아래로 가면 목록은 위로 (scroll 감소)
	return -(float(b[1]) - float(a[1])) / dt


func _process(delta: float) -> void:
	if _down or absf(_vel) < MIN_FLING * 0.5:
		_stop_fling()
		return
	_set_pos(_pos + _vel * delta)
	_vel *= exp(-FRICTION * delta)
	var mx := _max_scroll()
	if _pos <= 0.0 or _pos >= mx:
		_stop_fling()


func _stop_fling() -> void:
	_vel = 0.0
	set_process(false)


func _max_scroll() -> float:
	var bar := scroll.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


func _set_pos(v: float) -> void:
	# 그사이 코드가 목록을 옮겼으면 (다음 방으로 스크롤) 거기서부터 이어 간다
	if scroll.scroll_vertical != int(roundf(_pos)):
		v += scroll.scroll_vertical - _pos
	_pos = clampf(v, 0.0, _max_scroll())
	scroll.scroll_vertical = int(roundf(_pos))


## 눌려 있던 버튼의 누름을 취소: 화면 밖으로 끌었다가 거기서 놓은 것처럼 GUI 에 알려 준다.
## (BaseButton 은 놓는 순간 손가락이 버튼 위에 있으면 눌림으로 친다. 목록이 손가락 아래로 같이 움직이니 꼭 취소해야 함)
func _cancel_gui_press() -> void:
	var vp := scroll.get_viewport()
	if vp == null:
		return
	_injecting = true
	var far := Vector2(-100000, -100000)
	var mm := InputEventMouseMotion.new()
	mm.position = far
	mm.global_position = far
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	vp.push_input(mm, true)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = false
	mb.position = far
	mb.global_position = far
	vp.push_input(mb, true)
	_injecting = false
