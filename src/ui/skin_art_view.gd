extends "res://src/render/art_view.gd"

## 결과 창의 탈출 기록 그림. 경로 끝의 문어를 지금 고른 스킨으로 그린다 (나머지는 art_view.gd 그대로).

const Skins = preload("res://src/game/skins.gd")
const FRONT := "octo/octo_front"
const BASE_DOTS := 28.0  # 기본 문어 앞모습 너비(도트). 모자 달린 스킨도 몸은 같은 크기로

var skin := "classic"


## 부모가 기본 문어를 그리지 않게 비운다
func _octo_tex(name: String) -> Texture2D:
	return null if name == "octo_front" else super(name)


func _draw_octo() -> void:
	super()
	var pts: Array = art.slice(0, count).filter(func(a): return not a.get("splat", false))
	var tex := Skins.tex(FRONT, skin)
	if pts.is_empty() or tex == null:
		return
	var s := floorf(minf(size.x / L.w, size.y / L.h))
	var o := ((size - Vector2(L.w, L.h) * s) / 2.0).floor()
	var last: Dictionary = pts[pts.size() - 1]
	var sz := tex.get_size() * (s * 0.9 / BASE_DOTS)
	var foot := (o + Vector2(last["x"] + 0.5, last["y"] + 0.95) * s).round()
	draw_texture_rect(tex, Rect2(foot - Vector2(sz.x / 2.0, sz.y), sz), false)
	Skins.draw_props(self, skin, FRONT, sz.y, sz.x, false, 0.0, 1.0, foot, -1.0)
