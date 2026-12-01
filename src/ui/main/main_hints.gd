# main.gd 의 일부: 힌트: 버튼 흔들어 알리기, 힌트 창, 힌트 쓰기 (docs/octopus/03-HINTS.md).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_result.gd"


# 힌트 풀이는 프레임마다 조금씩 (Hints.start / run_for). 웹 빌드엔 스레드가 없어 한 번에 풀면 화면이 멈춘다.
const HINT_FRAME_USEC := 4000      # 힌트 창이 기다리는 동안 한 프레임에 쓰는 시간
const HINT_PREFETCH_USEC := 1500   # 버튼을 흔들 때 미리 풀어 두는 시간 (게임이 끊기지 않을 만큼만)
var _hint_job := {}                # 지금 풀고 있는 힌트 (Hints.start 결과). 비었으면 없음
var _hint_waiting := false         # 힌트 창이 이 결과를 기다리는 중 ("생각 중" 표시)
var _hint_think: Label


## 지금 상태의 힌트 풀이를 시작한다 (이미 같은 상태를 풀고 있으면 그대로)
func _hint_begin() -> Dictionary:
	if _hint_job.is_empty() or _hint_job["s"] != session.cur:
		_hint_job = Hints.start(session.level, session.cur)
	return _hint_job


## 매 프레임 (게임 화면): 힌트 창이 기다리면 4ms, 버튼을 흔드는 중이면 미리 1.5ms 만큼 푼다
func _hint_tick() -> void:
	if _hint_job.is_empty():
		return
	if _hint_job["s"] != session.cur:
		_hint_job = {}  # 그새 움직였거나 방이 바뀜: 버린다
		_hint_waiting = false
		return
	var usec := HINT_FRAME_USEC if _hint_waiting else HINT_PREFETCH_USEC
	if not Hints.run_for(_hint_job, usec):
		if _hint_waiting and _hint_think:
			_hint_think.text = "생각 중" + ".".repeat(1 + int(Time.get_ticks_msec() / 300) % 3)
		return
	var done := _hint_job
	_hint_job = {}
	if _hint_waiting:
		_hint_waiting = false
		if hint_panel.visible:
			_fill_hint(done["result"])


## 오래 멈춰 있거나(30초) 이 방에서 두 번 넘게 실패하면 힌트 버튼을 4초마다 흔든다
func _hint_nudge(delta: float) -> void:
	if hint_btn == null or session.cur == null:
		return
	var busy: bool = overlay.visible or menu.visible or (hint_panel and hint_panel.visible) or session.cur.status != "play"
	if not busy:
		_idle_t += delta
	var want := not busy and (_idle_t >= HINT_IDLE_SEC or _room_fails >= HINT_FAILS)
	if not want:
		_nudge_t = 0.0
		return
	_nudge_t -= delta
	if _nudge_t > 0.0:
		return
	_nudge_t = HINT_NUDGE_EVERY
	_hint_begin()  # 누를 것 같으니 미리 풀어 둔다 (결과는 Hints 가 기억)
	hint_btn.pivot_offset = hint_btn.size / 2
	var tw := create_tween()
	for r in [0.35, -0.3, 0.22, -0.14, 0.0]:
		tw.tween_property(hint_btn, "rotation", r, 0.07)
	var sc := create_tween()
	sc.tween_property(hint_btn, "scale", Vector2(1.2, 1.2), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sc.tween_property(hint_btn, "scale", Vector2.ONE, 0.25)
	sfx.play("tap", 2)


func _build_hint_panel() -> void:
	hint_panel = Control.new()
	_full(hint_panel)
	hint_panel.visible = false
	add_child(hint_panel)
	var dim := _dim()
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			hint_panel.visible = false)
	hint_panel.add_child(dim)
	hint_panel.visibility_changed.connect(func():
		if not hint_panel.visible:
			_hint_waiting = false
			_lock_input())
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(310, 0)
	center.add_child(card)
	hint_box = VBoxContainer.new()
	hint_box.add_theme_constant_override("separation", 10)
	card.add_child(hint_box)


## 힌트 창. 지금 자리에서 솔버로 길을 찾는다. 막혔으면 처음부터 다시 (되돌리기는 없앴다, 2026-12-01)
func _show_hint() -> void:
	if session.cur == null or session.cur.status != "play" or overlay.visible:
		return
	_idle_t = 0.0
	_room_fails = 0
	for c in hint_box.get_children():
		c.queue_free()
	var t := _label("힌트", 24, f_black)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_box.add_child(t)
	var have := _label("힌트 %d개" % wallet.count(), 14, f_bold)
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	have.modulate.a = 0.75
	hint_box.add_child(have)
	var job := _hint_begin()
	if job["done"]:
		_hint_job = {}
		_fill_hint(job["result"])
		return
	# 한 프레임에 안 끝나면 "생각 중" 을 띄우고 _hint_tick 이 이어서 푼다
	_hint_think = _label("생각 중.", 15, f_regular)
	_hint_think.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_box.add_child(_hint_think)
	_hint_waiting = true
	hint_panel.visible = true


## 힌트 창 아래쪽: 풀이 결과에 따라 버튼을 채운다 (p = Hints 결과 {"ok", "path"})
func _fill_hint(p: Dictionary) -> void:
	if _hint_think and is_instance_valid(_hint_think):
		_hint_think.queue_free()
	_hint_think = null
	var buttons: Array = []
	if not p["ok"]:
		var msg := _label("여기선 못 빠져나가요.", 15, f_regular)
		msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_box.add_child(msg)
		buttons.append(_ink("처음부터 다시", "restart", "primary", func():
			hint_panel.visible = false
			_restart(), 16, 18))
	else:
		var path: Array = p["path"]
		var n1 := _ink("살짝 힌트  · 1개", "hint", "primary", func(): _use_hint(1, path), 16, 18)
		n1.disabled = wallet.count() < 1
		buttons.append(n1)
		var n2 := _ink("세 걸음 알려 주기  · 2개", "next", "paper", func(): _use_hint(2, path), 15)
		n2.disabled = wallet.count() < 2
		buttons.append(n2)
		if wallet.count() < 2:
			var ad: Dictionary = wallet.ad_status()
			var ad_text: String = "광고 보고 +1" if ad["ok"] else "광고 · " + String(ad["why"])
			var ab := _ink(ad_text, "play", "paper", func():
				wallet.show_rewarded(self, func(ok):
					if ok:
						_toast("힌트 +1")
						_show_hint()), 15)
			ab.disabled = not ad["ok"]
			buttons.append(ab)
			var gb := _ink("다이아 (준비 중)", "", "ghost", func(): pass, 14)
			gb.disabled = true
			buttons.append(gb)
	buttons.append(_ink("닫기", "close", "ghost", func(): hint_panel.visible = false, 14))
	for b in buttons:
		b.custom_minimum_size = Vector2(0, 48)
		hint_box.add_child(b)
	for b in _all_ink_buttons(hint_box):
		_paint_button(b)
	hint_panel.visible = true


## 힌트 쓰기. 1 = "어디로?" (목표 칸과 할 일), 2 = 다음 3수를 화살표로
func _use_hint(tier: int, path: Array) -> void:
	if not wallet.spend(tier):
		return
	hint_panel.visible = false
	var s = session.cur
	if tier == 1:
		var wp := Hints.waypoint(session.level, s, path)
		board.hint = wp
		_hint_until = s.moves + int(wp["steps"]) + 1
		board.queue_redraw()
	else:
		board.hint = {}
		_guide = _acts.duplicate()
		for k in mini(3, path.size()):
			_guide.append(int(path[k]))
		_guide_k = -1
		_update_guide()
	sfx.play("star", 0)
