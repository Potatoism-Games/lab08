# 별점·설정 저장 (user://save.cfg)
extends RefCounted

const PATH := "user://save.cfg"

var cfg := ConfigFile.new()
var readonly := false  # 스크린샷 자동화 때 실제 저장을 건드리지 않게


func _init() -> void:
	cfg.load(PATH)


func best(id: String) -> int:
	return int(cfg.get_value("best", id, 0))


func set_best(id: String, stars: int) -> bool:
	if stars <= best(id):
		return false
	cfg.set_value("best", id, stars)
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
