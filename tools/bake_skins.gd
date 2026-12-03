# 스킨을 새로 넣거나 그림·물 색(fx.water)을 바꾼 뒤 한 번 돌린다 (docs/octopus/05-SKINS.md):
#   godot --headless --path . -s res://tools/bake_skins.gd            굽기
#   godot --headless --path . -s res://tools/bake_skins.gd -- --check  구운 것이 최신인지 확인 (다르면 종료 코드 1)
extends SceneTree

const Table = preload("res://src/game/skin_table.gd")
const Bake = preload("res://src/game/skin_bake.gd")
const PX := "res://assets/sprites/octo_px/"
const OUT := PX + "skins_baked/"
const DATA := "res://src/game/skin_baked.gd"

var _check := false
var _stale: Array = []
var _made := {}


func _initialize() -> void:
	_check = OS.get_cmdline_user_args().has("--check")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var body := ""
	for e in Table.LIST:
		var id: String = e["id"]
		for view in ["front", "side", "back"]:
			var src := PX + "skins/%s_%s.png" % [id, view]
			if not FileAccess.file_exists(src):
				src = PX + "octo_%s.png" % view
			var img := _png(src)
			body += "\t\"%s_%s\": %s,\n" % [id, view, var_to_str(Bake.body_color(img))]
			if e.get("pixels", false):
				_save_pixels(img, "%s_%s_px.res" % [id, view])
			Bake.dry(img)
			_save(img, "%s_%s_dry.png" % [id, view])
		if e.get("fx", {}).has("water"):
			for n in ["puddle", "trail_big", "trail_small"]:
				var w := _png(PX + n + ".png")
				Bake.tint(w, e["fx"]["water"])
				_save(w, "%s_%s.png" % [id, n])
				if n == "puddle" and e["fx"].has("puddle"):
					_save_pixels(w, "%s_puddle_px.res" % id)
	var text := "# tools/bake_skins.gd 가 만드는 파일. 손으로 고치지 않는다.\nextends RefCounted\n\n## \"<id>_<보기>\" -> 촉수 색\nconst BODY := {\n" + body + "}\n"
	if not FileAccess.file_exists(DATA) or FileAccess.get_file_as_string(DATA).replace("\r\n", "\n") != text:
		_stale.append(DATA)
		if not _check:
			FileAccess.open(DATA, FileAccess.WRITE).store_string(text)
	for f in DirAccess.get_files_at(OUT):
		if not f.ends_with(".import") and not _made.has(f):
			_stale.append(f + " (안 쓰임)")
			if not _check:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + f))
				if f.ends_with(".png"):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + f + ".import"))
	print("스킨 %d개, 그림 %d장, %s %d개 %s" % [Table.LIST.size(), _made.size(), "오래된 것" if _check else "새로 쓴 것", _stale.size(), _stale.slice(0, 8)])
	quit(1 if _check and not _stale.is_empty() else 0)


func _png(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


## 픽셀을 읽는 이펙트용: 그래픽 카드를 거치지 않는 Image 그대로
func _save_pixels(img: Image, file: String) -> void:
	_made[file] = true
	if FileAccess.file_exists(OUT + file) and (load(OUT + file) as Image).get_data() == img.get_data():
		return
	_stale.append(file)
	if not _check:
		ResourceSaver.save(img.duplicate(), OUT + file, ResourceSaver.FLAG_COMPRESS)


func _save(img: Image, file: String) -> void:
	_made[file] = true
	if FileAccess.file_exists(OUT + file) and _png(OUT + file).get_data() == img.get_data():
		return
	_stale.append(file)
	if not _check:
		img.save_png(ProjectSettings.globalize_path(OUT + file))
