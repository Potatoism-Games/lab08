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
	cutscene = Cutscene.new()
	cutscene.sfx = sfx
	_full(cutscene)
	add_child(cutscene)  # 모든 화면 위


func _style_story() -> void:
	for n in [talk_box, cutscene]:
		if n:
			n.pal = pal
			n.font = f_regular
			n.font_bold = f_black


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


## 마지막 방(보스) 클리어 뒤: 엔딩 컷 → 다음 챕터 예고 → 첫 화면
func _play_ending() -> void:
	overlay.visible = false
	var cuts: Array = Story.ENDING.duplicate()
	cuts.append(Story.NEXT_CHAPTER)
	cutscene.play(cuts, _show_title)
