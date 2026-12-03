# 스킨 그림에서 한 번만 계산하면 되는 것들 (픽셀을 하나하나 훑어서 느림).
# tools/bake_skins.gd 가 미리 계산해 assets/sprites/octo_px/skins_baked/ 와 skin_baked.gd 에 구워 두고,
# 게임은 구운 걸 불러온다. 아직 안 구운 새 스킨은 같은 함수로 그 자리에서 계산한다 (느리지만 똑같이 보임).
extends RefCounted


static func image_of(t: Texture2D) -> Image:
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## 마른 몸: 밝은 색은 탁한 살구빛 회색으로, 외곽선(어두운 픽셀)은 그대로. img 를 바꾼다
static func dry(img: Image) -> void:
	var dusty := Color(0.86, 0.76, 0.7)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.05 or c.get_luminance() < 0.18:
				continue
			var g := c.get_luminance()
			var d := Color(g, g, g).lerp(dusty, 0.6)
			img.set_pixel(x, y, Color(c.lerp(d, 0.7), c.a))


## 물 그림을 다른 물 색으로: 밝기는 두고 색상·채도만, 어두운 외곽선은 그대로. img 를 바꾼다
static func tint(img: Image, tc: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a < 0.05:
				continue
			# 어두운 외곽선은 두고, 물 색 부분만 새 색으로 (밝기 비율 유지)
			if c.v < 0.25:
				continue
			img.set_pixel(x, y, Color.from_hsv(tc.h, tc.s * clampf(c.s * 1.3, 0.0, 1.0), clampf(tc.v * (c.v / 0.85), 0.0, 1.0), c.a))


## 촉수 색 = 그림에서 가장 많은 "몸 색" (채도 있는 중간 밝기 색). 옷·안경·모자 색을 피한다
## (예전엔 한 점을 찍어 연구원 08 은 흰 가운 색 촉수가 가운 위에서 안 보였다). 없으면 머리 꼭대기 색
static func body_color(img: Image) -> Color:
	var count := {}
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a < 0.9 or p.s < 0.3 or p.v < 0.35 or p.v > 0.97:
				continue
			var k := Color(snappedf(p.r, 0.05), snappedf(p.g, 0.05), snappedf(p.b, 0.05))
			count[k] = int(count.get(k, 0)) + 1
	var best := Color("#e0453b")
	var bn := 0
	for k in count:
		if count[k] > bn:
			bn = count[k]
			best = k
	if bn == 0:
		var top := img.get_pixel(img.get_width() / 2, int(img.get_height() * 0.25))
		if top.a > 0.5:
			best = Color(top, 1.0)
	return best
