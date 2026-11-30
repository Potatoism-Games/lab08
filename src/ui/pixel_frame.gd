# 픽셀 UI 테두리 (문어 버전, F 픽셀 저녁 스타일에 맞춤).
# 모서리가 계단처럼 깎인 상자: 바깥 어두운 테두리 + 윗줄 밝은 띠 + 아랫줄 어두운 띠 + 아래 그림자.
# 한 칸(u)은 화면 픽셀 3개. 9칸 이미지로 만들어 StyleBoxTexture 9-slice로 늘린다.
extends RefCounted

const U := 3

static var _cache := {}


## 색 면 상자. notch = 깎인 모서리 칸 수, drop = 아래 그림자 칸 수
static func box(fill: Color, edge: Color, notch := 1, drop := 1, bevel := true, margin := 14) -> StyleBoxTexture:
	var key := "%s|%s|%d|%d|%s|%d" % [fill.to_html(), edge.to_html(), notch, drop, bevel, margin]
	if _cache.has(key):
		return _cache[key]
	var n := notch + 3  # 한 변의 고정 칸 수 (모서리 + 테두리 + 띠)
	var cells := n * 2 + 1
	var hcells := cells + drop
	var img := Image.create(cells * U, hcells * U, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var hi := fill.lightened(0.22)
	var lo := fill.darkened(0.22)
	var shadow := Color(edge, edge.a * 0.9)
	for cy in hcells:
		for cx in cells:
			var col := _cell(cx, cy, cells, notch, fill, edge, hi, lo, bevel) if cy < cells else Color(0, 0, 0, 0)
			# 그림자: 같은 모양을 drop 칸 아래로 내린 것 중 앞면에 가리지 않은 부분
			if col.a == 0.0 and _inside(cx, cy - drop, cells, notch):
				col = shadow
			_fill_cell(img, cx, cy, col)
	var tex := ImageTexture.create_from_image(img)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = n * U
	sb.texture_margin_right = n * U
	sb.texture_margin_top = n * U
	sb.texture_margin_bottom = (n + drop) * U
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin + drop * U
	_cache[key] = sb
	return sb


static func _inside(cx: int, cy: int, cells: int, notch: int) -> bool:
	if cx < 0 or cy < 0 or cx >= cells or cy >= cells:
		return false
	# 계단 모서리: 꼭짓점에서 맨해튼 거리 notch 미만은 비움
	var dx := mini(cx, cells - 1 - cx)
	var dy := mini(cy, cells - 1 - cy)
	return dx + dy >= notch


static func _cell(cx: int, cy: int, cells: int, notch: int, fill: Color, edge: Color, hi: Color, lo: Color, bevel: bool) -> Color:
	if not _inside(cx, cy, cells, notch):
		return Color(0, 0, 0, 0)
	# 테두리: 바깥으로 한 칸이라도 비어 있으면
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not _inside(cx + d.x, cy + d.y, cells, notch):
			return edge
	if bevel:
		if not _inside(cx, cy - 2, cells, notch):
			return hi
		if not _inside(cx, cy + 2, cells, notch):
			return lo
	return fill


static func _fill_cell(img: Image, cx: int, cy: int, col: Color) -> void:
	if col.a == 0.0:
		return
	img.fill_rect(Rect2i(cx * U, cy * U, U, U), col)
