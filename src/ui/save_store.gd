# 별점·설정 저장 (user://save.cfg)
extends RefCounted

const PATH := "user://save.cfg"

var cfg := ConfigFile.new()
var totals := {}       # progress.gd 가 센 깬 방·별 합계 (별이 바뀌면 비운다)
var forced_skin := ""  # 개발용 --skin=id: 잠겨 있어도 입는다. 저장하지 않는다
var readonly := false  # 스크린샷 자동화 때 실제 저장을 건드리지 않게


func _init() -> void:
	cfg.load(PATH)


func best(id: String) -> int:
	return int(cfg.get_value("best", id, 0))


func set_best(id: String, stars: int) -> bool:
	if stars <= best(id):
		return false
	cfg.set_value("best", id, stars)
	totals = {}
	save()
	return true


## 이 방을 탈출한 가장 적은 이동 수 (0 = 아직 못 깸)
func best_moves(id: String) -> int:
	return int(cfg.get_value("moves", id, 0))


## 더 적은 수로 깼으면 기록하고 true
func set_best_moves(id: String, moves: int) -> bool:
	var b := best_moves(id)
	if b > 0 and moves >= b:
		return false
	cfg.set_value("moves", id, moves)
	save()
	return true


func get_setting(key: String, default):
	return cfg.get_value("settings", key, default)


func set_setting(key: String, value) -> void:
	cfg.set_value("settings", key, value)
	save()


func save() -> void:
	if readonly:
		return
	cfg.save(PATH)
