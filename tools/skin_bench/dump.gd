# 모든 스킨의 생김새를 그림으로 떠서 저장한다 (최적화 전후가 픽셀까지 같은지 비교용).
# godot --path . -s res://tools/skin_bench/dump.gd -- --out=폴더
# 스킨마다 한 장: 줄 = 앞·옆·뒤 × 좌우 뒤집기, 칸 = 연기 없음 + 연기 진행도 0.05~0.95
extends SceneTree

const Skins = preload("res://src/game/skins.gd")
const CELL := 72
const KS := [-1.0, 0.05, 0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85, 0.95]
const VIEWS := ["front", "side", "back"]


class Sheet:
	extends Node2D
	var id := ""

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for row in 6:
			var view: String = VIEWS[row / 2]
			var flip := row % 2 == 1
			for c in KS.size():
				_one("octo/octo_" + view, view, flip, KS[c], Vector2(c * CELL + CELL / 2, row * CELL + 60), 1000.0 + c * 370.0)

	func _one(name: String, view: String, flip: bool, k: float, foot: Vector2, ts: float) -> void:
		var SI = Skins.SkinIdle
		var still: float = -1.0 if k < 0.0 else SI.START + SI.BIT.get(id, SI.BIT["classic"])[1] * k + 1.0
		var b: Dictionary = SI.body(id, ts, still)
		foot += Vector2(b["off"])
		var t: Texture2D = SI.swap_tex(id, view, Skins.tex(name, id), still)
		var sz := t.get_size()
		if b["hide"]:
			Skins.draw_idle(self, id, name, sz.y, flip, foot, still)
			return
		var pos := Vector2(foot.x - floorf(sz.x / 2.0), foot.y - sz.y)
		if flip:
			draw_set_transform(Vector2(pos.x * 2.0 + sz.x, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(pos, sz), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Skins.draw_props(self, id, name, sz.y, sz.x, flip, ts, 1.0, foot, still)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "."
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL * KS.size(), CELL * 6)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for e in Skins.LIST:
		var s := Sheet.new()
		s.id = e["id"]
		vp.add_child(s)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [out, e["id"]])
		s.free()
	print("DUMP ", Skins.LIST.size())
	quit()
