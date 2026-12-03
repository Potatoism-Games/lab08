# main.gd 의 일부: 이야기: 첫 실행 인트로 컷신, 방 시작 대화창, 엔딩.
# 같은 노드의 상속 단계라 변수·함수를 그대로 함께 쓴다 (main_base.gd 에 상태가 모여 있다).


extends "res://src/ui/main/main_hints.gd"


func _build_story() -> void:
	var stage: Control = board.get_parent()
	talk_box = TalkBox.new()
	talk_box.sfx = sfx
	_full(talk_box)
	stage.add_child(talk_box)
	talk_box.finished.connect(_on_talk_done)
	_build_ink_tip()  # 게임 화면 위, 컷씬 아래
	cutscene = Cutscene.new()
	cutscene.sfx = sfx
	_full(cutscene)
	add_child(cutscene)  # 모든 화면 위
	area_cut = AreaCut.new()
	area_cut.sfx = sfx
	_full(area_cut)
	add_child(area_cut)


func _style_story() -> void:
	for n in [talk_box, cutscene]:
		if n:
			n.pal = pal
			n.font = f_regular
			n.font_bold = f_black
	if area_cut:
		area_cut.font = f_black


## 방에 "talk" 대사가 있고 처음 들어온 방이면 대화창부터 (TIP 카드는 대화가 끝난 뒤)
func _maybe_talk(d: Dictionary) -> void:
	var lines: Array = d.get("talk", [])
	if _talk_override != null:
		lines = _talk_override
	if lines.is_empty() or (_talk_override == null and (_no_story or _talk_seen(String(d["id"])))):
		return
	tip_card.visible = false
	talk_box.dot = board._q()  # 대화창 얼굴도 판과 같은 도트 크기로
	talk_box.play(lines)


func _talk_seen(id: String) -> bool:
	return id in store.get_setting("talked", [])


func _on_talk_done() -> void:
	_lock_input()
	var seen: Array = store.get_setting("talked", [])
	var id := String(session.def.get("id", ""))
	if id != "" and not seen.has(id):
		seen.append(id)
		store.set_setting("talked", seen)
	if game_screen.visible:
		_show_tip()


## 챕터 마지막 방 클리어 뒤.
## 1부(보스): 바다 엔딩 → "2부 어시장" 카드 → 어시장 인트로(그물·트럭·수조) → 어시장 첫 방. 어시장 방이 아직 없으면 카드에 "준비 중"을 찍고 첫 화면
## 2부(어시장 마지막 방, 레벨 순서상 theme "market"인 마지막 방): 타코야끼 노점 주인에게 팔려 감 → 3부 예고 → 첫 화면
func _play_ending(i := -1) -> void:
	overlay.visible = false
	if i < 0:
		i = session.index
	var cuts: Array = []
	if _chapter_of(i) == 1:
		cuts = Story.ENDING.duplicate()
		var card: Dictionary = Story.NEXT_CHAPTER.duplicate()
		var has_next := _chapter_of(i + 1) == 2
		if has_next:
			card["sub"] = ""
		cuts.append(card)
		if has_next:
			cuts.append_array(Story.MARKET_INTRO)
			cutscene.play(cuts, func():
				store.set_setting("market_intro_seen", true)
				_start(i + 1))
			return
	else:
		cuts = Story.MARKET_ENDING.duplicate()
		cuts.append(Story.CHAPTER_3)
	cutscene.play(cuts, _show_title)


## 어시장 첫 방에 처음 들어가면 (지도에서 바로 골라도) 2부 인트로부터. 봤으면 false
func _maybe_chapter_intro(i: int) -> bool:
	if _no_story or not _chapter_start(i) or _chapter_of(i) != 2 or store.get_setting("market_intro_seen", false):
		return false
	cutscene.play(Story.MARKET_INTRO, func():
		store.set_setting("market_intro_seen", true)
		_start(i))
	return true


## 결과 창에서 "다음 방"을 눌러 새 구역의 첫 방으로 넘어갈 때, 그 구역 끝 컷을 한 번만 (지도에서 고르거나 다시 하면 안 나옴)
func _maybe_area_cut(i: int) -> bool:
	if _no_story or not overlay.visible or session.cur == null or session.cur.status != "win":
		return false
	var cut := Story.area_cut(levels, String(session.def.get("id", "")), i)
	var seen: Array = store.get_setting("area_cuts", [])
	if cut.is_empty() or seen.has(cut["from"]):
		return false
	seen.append(cut["from"])
	store.set_setting("area_cuts", seen)
	_replay_gen += 1  # 결과 창의 별·발자국 다시 보기를 멈춘다
	overlay.visible = false
	area_cut.reduce_motion = board.reduce_motion
	area_cut.play(_name_area_cut(cut, i), func(): _load(i))
	return true


## 이름판 글자: 1부는 층 이름, 2부는 구역 이름
func _name_area_cut(cut: Dictionary, i: int) -> Dictionary:
	for k in [["from_name", i - 1], ["to_name", i]]:
		cut[k[0]] = _area_name_of(k[1]) if _chapter_of(k[1]) == 2 else String(levels[k[1]]["floor"])
	return cut
