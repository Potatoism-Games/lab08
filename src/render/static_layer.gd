# 판의 움직이지 않는 층 (문어 버전 바닥·벽). board 의 자식으로 board 그림 뒤에 그려진다.
# 그리기 명령은 Godot 가 기억해 두므로 방·칸 크기·팔레트가 바뀔 때만 다시 그린다 (매 프레임 X).
# 흔들림·줌은 board 가 transform 으로 맞춰 준다.
extends Node2D

const OctoTiles = preload("res://src/render/octo_tiles.gd")

var L
var S := 40.0
var pal: Dictionary = {}
var _key := []


func _ready() -> void:
	show_behind_parent = true


## 바뀐 게 있을 때만 다시 그린다
func sync(level, s: float, p: Dictionary) -> void:
	var key := [level, s, p.hash()]
	if key == _key:
		return
	_key = key
	L = level
	S = s
	pal = p
	queue_redraw()


func _draw() -> void:
	if L == null or pal.is_empty():
		return
	OctoTiles.draw_static(self, L, S, pal)
