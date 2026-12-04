# main.gd 의 일부: 방 고르기 화면(지하 지도): 구역별 카드 격자 (평면도 미리보기 · 이름 · 별 · 최고 기록).
# "시작하기"도 여기로 온다. 다음에 할 방(_next_room)이 빨간 테두리로 숨쉬고, 화면이 그 카드로 스크롤된다.
# 모든 방은 늘 열려 있다. 맨 아래 "도전 방"만 별을 모아야 열린다 (progress.gd).
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_title.gd"

var _hard_card: Control  # 도전 방 첫 칸 (머리의 "도전 방" 버튼이 여기로 스크롤)
var rooms_touch  # TouchScroll: 지도 목록 끌기·관성


func _build_rooms() -> void:
	rooms_screen = Control.new()
	_full(rooms_screen)
	add_child(rooms_screen)
	var v := VBoxContainer.new()
	v.name = "RoomsColumn"
	v.add_theme_constant_override("separation", 14)
	rooms_screen.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	head.add_child(_round("left", "", "paper", _show_title, 20.0))
	var t := _label("지하 지도", 28, f_black)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_ink("도전 방", "star", "paper", func():
		rooms_touch._stop_fling()
		_scroll_to_room(_hard_card), 15, 16.0))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rooms_touch = TouchScroll.attach(scroll)  # 손가락 끌기·튕기기 스크롤 (카드는 탭일 때만 열림)
	rooms_touch.blocked = func(): return cutscene.visible or area_cut.visible or menu.visible
	v.add_child(scroll)
	rooms_list = VBoxContainer.new()
	rooms_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_list.add_theme_constant_override("separation", 10)
	scroll.add_child(rooms_list)


## 지도에 보이는 것(방 목록, 다음 방, 별·기록)이 그대로면 다시 만들지 않는다.
## 카드가 80장을 넘으면 새로 만드는 데 한 번에 수십 ms라, 방을 깨지 않고 지도만 오갈 때 끊기지 않게
var _rooms_sig := ""
var _rooms_focus_card: Control = null


func _rooms_signature(focus_i: int) -> String:
	var parts := PackedStringArray([str(levels.size()), str(focus_i), str(pal.get("dark", false))])
	for d in levels:
		parts.append("%s:%d:%d" % [d["id"], store.best(d["id"]), store.best_moves(d["id"])])
	for k in Progress.hard_rooms().size():
		var id: String = Progress.hard_rooms()[k]["id"]
		parts.append("%s:%d:%d:%s" % [id, store.best(id), store.best_moves(id), Progress.hard_open(store, k)])
	parts.append(str(Progress.totals(store)["stars"]))
	return ",".join(parts)


func _fill_rooms() -> void:
	var focus_i := _next_room()
	var sig := _rooms_signature(focus_i)
	if sig == _rooms_sig and rooms_list.get_child_count() > 0:
		if is_instance_valid(_rooms_focus_card):
			_scroll_to_room(_rooms_focus_card)
		return
	_rooms_sig = sig
	for c in rooms_list.get_children():
		c.queue_free()
	var focus_card: Control = null
	var by_floor := {}
	var order: Array = []
	for i in levels.size():
		var fl: String = levels[i]["floor"]
		if not by_floor.has(fl):
			by_floor[fl] = []
			order.append(fl)
		by_floor[fl].append(i)
	var thumb_pal := Palette.make(pal["dark"], "octo")  # 카드마다 만들지 않게 한 번만
	var chapter := 0
	var area_k := 0  # 챕터 안에서 몇 번째 구역인지 (구역마다 카드 바탕색이 조금씩 달라짐)
	for fl in order:
		var first: int = by_floor[fl][0]
		var ch := _chapter_of(first)
		if ch != chapter:
			chapter = ch
			area_k = 0
			rooms_list.add_child(_chapter_head(ch, chapter_index_first(ch) > 0))
		else:
			area_k += 1
		var style := _chapter_style(ch, area_k)
		var fh := HBoxContainer.new()
		fh.add_theme_constant_override("separation", 10)
		rooms_list.add_child(fh)
		var badge := _round("", "", "badge", func(): pass, 17.0)
		badge.text = String(fl)
		badge.font_size = 15
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fh.add_child(badge)
		_paint_button(badge)
		if style.has("edge"):
			badge.fill = style["edge"]
		var fl_label := _label(_area_name_of(first), 17, f_black)
		fl_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fh.add_child(fl_label)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 14)
		rooms_list.add_child(grid)
		for i in by_floor[fl]:
			var card := _room_card(i, i == focus_i, style, thumb_pal)
			grid.add_child(card)
			if i == focus_i:
				focus_card = card
			# 카드 등장: 다음 방 앞뒤 몇 장만 차례로 톡톡 (방이 80개 넘어도 늦게 뜨는 카드가 없게). 나머지는 바로 보임
			var near := absi(i - focus_i)
			if near > CARD_POP_RANGE:
				continue
			card.modulate.a = 0.0
			card.scale = Vector2(0.8, 0.8)
			var delay: float = 0.05 + (i - maxi(0, focus_i - CARD_POP_RANGE)) * 0.035
			card.resized.connect(func(): card.pivot_offset = card.size / 2)
			var tw := card.create_tween().set_parallel()  # 카드에 묶어서 지도를 다시 만들면 같이 사라지게
			tw.tween_property(card, "modulate:a", 1.0, 0.15).set_delay(delay)
			tw.tween_property(card, "scale", Vector2.ONE, 0.32).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if near <= 3:
				tw.tween_callback(func(): sfx.play("card")).set_delay(delay)
			if i == focus_i:
				tw.finished.connect(func():
					if not is_instance_valid(card):
						return
					var pulse := card.create_tween().set_loops()
					pulse.tween_property(card, "scale", Vector2(1.04, 1.04), 0.45).set_trans(Tween.TRANS_SINE)
					pulse.tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
					pulse.tween_interval(0.5))
		rooms_list.add_child(_gap(6))
	_rooms_focus_card = focus_card
	_fill_hard(thumb_pal)
	if focus_card:
		_scroll_to_room(focus_card)


## 도전 방 칸: 별을 모으면 하나씩 열린다
func _fill_hard(thumb_pal: Dictionary) -> void:
	rooms_list.add_child(_section_head("내 별 %d개" % Progress.totals(store)["stars"], HARD_STYLE, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	rooms_list.add_child(grid)
	for k in Progress.hard_rooms().size():
		grid.add_child(_room_card(levels.size() + k, false, HARD_STYLE, thumb_pal))
	_hard_card = grid.get_child(0)
	rooms_list.add_child(_gap(6))


const CARD_POP_RANGE := 6     # 다음 방 앞뒤 이만큼만 등장 연출
var _thumb_levels := {}  # 방 id → 파싱한 레벨 (미리보기용)


## 다음 방 카드가 화면 가운데쯤 오게 스크롤 (배치가 끝난 뒤)
func _scroll_to_room(card: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	var scroll := rooms_list.get_parent() as ScrollContainer
	var grid := card.get_parent() as Control
	var y := grid.position.y + card.position.y  # 크기 애니메이션 영향 없는 배치 좌표
	scroll.scroll_vertical = int(maxf(0.0, y - (scroll.size.y - card.size.y) / 2.0))


# ---------- 챕터 (명세 15절: 1부 연구소 지하 → 2부 어시장 → …) ----------
# 챕터는 레벨의 "theme"으로 나뉜다 (main_base._chapter_of). 모습은 theme별 표 하나로 정한다.
# 새 구역(M4, M5 …)은 레벨에 "floor"(와 이름을 붙이려면 "area")만 있으면 배지·이름·카드 색이 저절로 붙는다.
const THEME_STYLE := {
	"market": {
		"title": "어시장", "sub": "그물에 걸려 온 곳. 물이 움직인다",
		"edge": Color("#e8873a"),   # 백열등 주황 (카드 테·구역 배지·"2부" 글자)
		"fill": Color("#1d5560"),   # 얼음물 빛 (카드 바탕에 섞는 색)
		"wave": Color("#7fd3e0"),   # 구분선 물결 아래 줄
	},
}
const HARD_STYLE := {
	"title": "도전 방", "sub": "별을 모으면 하나씩 열려요",
	"edge": Color("#ffd166"), "fill": Color("#5a4218"), "wave": Color("#fff4c2"),
}
const LAB_STYLE := {"title": "연구소 지하", "sub": "배수구까지 들키지 말 것"}
const AREA_HUE_STEP := 0.03   # 구역이 하나 넘어갈 때마다 카드 바탕 색상환을 이만큼 돌림


func chapter_index_first(ch: int) -> int:
	for i in levels.size():
		if _chapter_of(i) == ch:
			return i
	return -1


## 챕터 ch의 k번째 구역 모습: {title, sub, edge?, fill?, wave?}. 1부(연구소)는 기본 카드
func _chapter_style(ch: int, k := 0) -> Dictionary:
	var first := chapter_index_first(ch)
	var theme := String(levels[first].get("theme", "")) if first >= 0 else ""
	var st: Dictionary = THEME_STYLE.get(theme, LAB_STYLE).duplicate()
	if st.has("fill"):
		var f: Color = st["fill"]
		st["fill"] = Color.from_hsv(fposmod(f.h + k * AREA_HUE_STEP, 1.0), f.s, f.v)
	return st


## 챕터 머리: 1부는 작은 제목, 2부부터는 굵은 구분선 + 큰 제목 (지도를 내려가다 "새 장"임이 보이게)
func _chapter_head(ch: int, divider: bool) -> Control:
	return _section_head("%d부" % ch, _chapter_style(ch), divider)


func _section_head(kicker: String, info: Dictionary, divider: bool) -> Control:
	var accent: Color = info.get("edge", pal["blue"])
	var wave: Color = info.get("wave", pal["blue"])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if divider:
		v.add_child(_gap(10))
		var line := Control.new()
		line.custom_minimum_size = Vector2(0, 14)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 픽셀 물결 구분선: 새 장으로 넘어간다
		line.draw.connect(func():
			var u := 3.0
			var x := 0.0
			var k := 0
			while x < line.size.x:
				var y := 4.0 + (u if (k / 3) % 2 == 0 else 0.0)
				line.draw_rect(Rect2(x, y, u, u), Color(accent, 0.9))
				line.draw_rect(Rect2(x, y + u * 2, u, u), Color(wave, 0.35))
				x += u
				k += 1)
		v.add_child(line)
		v.add_child(_gap(6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var kick := _label(kicker, 15 if divider else 13, f_black)
	kick.add_theme_color_override("font_color", accent)
	kick.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(kick)
	var title := _label(String(info.get("title", "")), 26 if divider else 18, f_black)
	row.add_child(title)
	if divider and String(info.get("sub", "")) != "":
		var sub := _label(String(info["sub"]), 13, f_bold)
		sub.modulate.a = 0.7
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(sub)
	v.add_child(_gap(4))
	return v


func _room_card(i: int, focus := false, style := {}, thumb_pal := {}) -> Control:
	var d := _room_def(i)
	var hk := i - levels.size()  # 0 이상이면 도전 방
	var locked := hk >= 0 and not Progress.hard_open(store, hk)
	var st := store.best(d["id"])
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := _card_box(pal["paper"], pal["red"] if focus else pal["blue"], pal["shade"], 14)
	if style.has("fill"):
		# 챕터 카드: 테마 색을 섞은 바탕 + 테마 테 (다음 방이면 빨간 테 그대로)
		box = PixelFrame.box(pal["paper"].lerp(style["fill"], 0.45), pal["red"] if focus else style["edge"], 2, 1, true, 18).duplicate()
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var thumb := LevelThumb.new()
	thumb.custom_minimum_size = Vector2(0, 84)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _thumb_levels.has(d["id"]):
		_thumb_levels[d["id"]] = Rules.parse_level(d)  # 지도를 다시 열 때 또 풀지 않게
	thumb.setup(_thumb_levels[d["id"]], thumb_pal if not thumb_pal.is_empty() else Palette.make(pal["dark"], "octo"))
	v.add_child(thumb)
	var t := _label("%d. %s" % [(hk if hk >= 0 else i) + 1, d["title"]], 15, f_black)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	# 별, 그리고 (깬 방만) 그 아래 "최고 7 / 목표 6". 안 해 본 방은 별 자리만
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 16)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stars.draw.connect(func():
		for k in 3:
			Icons.draw_star(stars, Vector2(10 + k * 24, 8), 9.0, pal["yellow"] if k < st else Color(pal["blue"], 0.2)))
	if locked:
		thumb.modulate.a = 0.35
		var need := _label("별 %d개 (%d/%d)" % [Progress.hard_need(hk), Progress.totals(store)["stars"], Progress.hard_need(hk)], 14, f_bold)
		need.add_theme_color_override("font_color", pal["yellow"])
		need.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(need)
		return card
	v.add_child(stars)
	var bm := store.best_moves(d["id"])
	var par := int(d.get("par", 0))
	if bm > 0:
		var rec := _label("최고 %d" % bm + (" / 목표 %d" % par if par > 0 else ""), 13, f_bold)
		rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rec.clip_text = true  # 글 길이로 카드(격자)가 넓어지지 않게
		if par > 0 and bm <= par:
			rec.add_theme_color_override("font_color", pal["yellow"])  # 목표 달성
		else:
			rec.modulate.a = 0.75
		v.add_child(rec)
	if focus:
		t.add_theme_color_override("font_color", pal["red"])  # 다음 방: 빨간 이름 (테두리도 빨강, 등장 뒤 숨쉬기)
	# 방 열기: 손을 뗄 때, 그 손짓이 탭이었을 때만 (끌기·튕기기·관성 멈추기 탭은 아님. touch_scroll.gd)
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and not ev.canceled:
			if rooms_touch == null or rooms_touch.tap_ok():
				sfx.play("tap")
				_start(i))
	return card
