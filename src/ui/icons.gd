# 코드로 그리는 아이콘. 글꼴에 없는 기호(↶ 등)에 기대지 않기 위해 직접 그린다.
# 문어 버전은 BITMAPS 픽셀 아이콘, 없는 이름만 선으로.
extends RefCounted


# 문어 버전 픽셀 아이콘: 한 글자 = 한 칸. 크기에 맞춰 정수 배로 키운다
const BITMAPS := {
	"undo": ["..#......", ".##......", "#######..", ".##....#.", "..#.....#", "........#", ".......#.", "...####.."],
	"restart": ["..####.#", ".#....##", "#....###", "#.......", "#......#", "#......#", ".#....#.", "..####.."],
	"wait": ["##.##.##", "##.##.##"],
	"ink": ["...#...", "..###..", ".#####.", ".#####.", "###.###", "###.###", ".#####.", "..###.."],
	"menu": ["########", "........", "########", "........", "########"],
	"help": [".####.", "##..##", "....##", "...##.", "..##..", "......", "..##.."],
	"play": ["#.....", "###...", "#####.", "######", "#####.", "###...", "#....."],
	"grid": ["###.###", "###.###", "###.###", ".......", "###.###", "###.###", "###.###"],
	"up": ["...#...", "..###..", ".#####.", "#######"],
	"down": ["#######", ".#####.", "..###..", "...#..."],
	"right": ["#...", "##..", "###.", "####", "###.", "##..", "#..."],
	"left": ["...#", "..##", ".###", "####", ".###", "..##", "...#"],
	"next": ["....#...", "....##..", "#######.", "########", "#######.", "....##..", "....#..."],
	"close": ["##...##", ".##.##.", "..###..", "...#...", "..###..", ".##.##.", "##...##"],
	"gem": [".#####.", "##.#.##", "#######", ".#####.", "..###..", "...#..."],
	"tv": ["#.....#", ".#...#.", "#######", "#.....#", "#.....#", "#######"],
	"lock": [".###.", "#...#", "#...#", "#####", "##.##", "##.##", "#####"],
	"star": ["....#....", "...###...", "#########", ".#######.", "..#####..", "..##.##..", ".##...##.", "##.....##"],
}


static func draw_bitmap(ci: CanvasItem, rows: Array, c: Vector2, px: float, col: Color) -> void:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, String(r).length())
	var o := (c - Vector2(w, h) * px / 2.0).round()
	for y in h:
		var r: String = rows[y]
		for x in r.length():
			if r[x] == "#":
				ci.draw_rect(Rect2(o + Vector2(x, y) * px, Vector2(px, px)), col)


static func draw(ci: CanvasItem, name: String, c: Vector2, s: float, col: Color, w := 0.0) -> void:
	if BITMAPS.has(name):
		var rows: Array = BITMAPS[name]
		var big := maxi(rows.size(), String(rows[0]).length())
		draw_bitmap(ci, rows, c, maxf(2.0, roundf(s * 0.8 / big)), col)
		return
	if w <= 0.0:
		w = maxf(2.0, s * 0.11)
	match name:
		"undo":
			ci.draw_arc(c + Vector2(s * 0.04, s * 0.06), s * 0.3, PI * 1.05, PI * 2.25, 18, col, w, true)
			var tip := c + Vector2(-s * 0.26, -s * 0.04)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.14, -s * 0.02), tip + Vector2(s * 0.12, -s * 0.12), tip + Vector2(s * 0.06, s * 0.16)]), col)
		"restart":
			ci.draw_arc(c, s * 0.3, -PI * 0.35, PI * 1.35, 22, col, w, true)
			var t2 := c + Vector2(s * 0.14, -s * 0.27)
			ci.draw_colored_polygon(PackedVector2Array([t2 + Vector2(-s * 0.12, -s * 0.12), t2 + Vector2(s * 0.14, -s * 0.02), t2 + Vector2(-s * 0.08, s * 0.14)]), col)
		"wait":
			for i in 3:
				ci.draw_circle(c + Vector2((i - 1) * s * 0.24, 0), s * 0.085, col)
		"throw":
			# 물감 튜브
			var body := PackedVector2Array([c + Vector2(-s * 0.32, -s * 0.12), c + Vector2(s * 0.12, -s * 0.16), c + Vector2(s * 0.12, s * 0.16), c + Vector2(-s * 0.32, s * 0.12)])
			ci.draw_colored_polygon(body, col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.14, -s * 0.08), Vector2(s * 0.1, s * 0.16)), col)
			ci.draw_rect(Rect2(c + Vector2(s * 0.26, -s * 0.06), Vector2(s * 0.08, s * 0.12)), col)
			ci.draw_line(c + Vector2(-s * 0.38, -s * 0.16), c + Vector2(-s * 0.38, s * 0.16), col, w, true)
		"ink":
			# 먹물 방울 + 튄 점 두 개
			var drop := PackedVector2Array()
			for i in 21:
				var t := TAU * i / 20.0
				var rr := s * 0.24
				var pt := c + Vector2(cos(t) * rr, sin(t) * rr + s * 0.06)
				if sin(t) < -0.3:  # 위쪽을 뾰족하게
					pt.x = lerpf(pt.x, c.x, (-sin(t) - 0.3) / 0.7)
					pt.y = lerpf(pt.y, c.y - s * 0.36, (-sin(t) - 0.3) / 0.7)
				drop.append(pt)
			ci.draw_colored_polygon(drop, col)
			ci.draw_circle(c + Vector2(s * 0.3, -s * 0.12), s * 0.06, col)
			ci.draw_circle(c + Vector2(-s * 0.3, s * 0.2), s * 0.045, col)
		"menu":
			for i in 3:
				var y := (i - 1) * s * 0.22
				ci.draw_line(c + Vector2(-s * 0.28, y), c + Vector2(s * 0.28, y), col, w, true)
		"close":
			ci.draw_line(c + Vector2(-s * 0.24, -s * 0.24), c + Vector2(s * 0.24, s * 0.24), col, w, true)
			ci.draw_line(c + Vector2(s * 0.24, -s * 0.24), c + Vector2(-s * 0.24, s * 0.24), col, w, true)
		"help":
			ci.draw_arc(c + Vector2(0, -s * 0.1), s * 0.18, PI, PI * 2.4, 14, col, w, true)
			ci.draw_line(c + Vector2(s * 0.06, s * 0.04), c + Vector2(0, s * 0.14), col, w, true)
			ci.draw_circle(c + Vector2(0, s * 0.3), w * 0.65, col)
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.28), c + Vector2(s * 0.3, 0), c + Vector2(-s * 0.2, s * 0.28)]), col)
		"grid":
			for yy in 2:
				for xx in 2:
					ci.draw_rect(Rect2(c + Vector2((xx - 1) * s * 0.3 + s * 0.02, (yy - 1) * s * 0.3 + s * 0.02), Vector2(s * 0.24, s * 0.24)), col)
		"up", "right", "down", "left":
			var ang: float = {"up": -PI / 2, "right": 0.0, "down": PI / 2, "left": PI}[name]
			var f := Vector2.from_angle(ang)
			var sdir := f.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([c + f * s * 0.3, c - f * s * 0.14 + sdir * s * 0.28, c - f * s * 0.14 - sdir * s * 0.28]), col)
		"next":
			ci.draw_line(c + Vector2(-s * 0.28, 0), c + Vector2(s * 0.2, 0), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.34, 0), c + Vector2(s * 0.08, -s * 0.2), c + Vector2(s * 0.08, s * 0.2)]), col)
		"star":
			draw_star(ci, c, s * 0.42, col)
		"hint":
			# 전구: 둥근 유리 + 받침 두 줄
			ci.draw_arc(c + Vector2(0, -s * 0.08), s * 0.22, PI * 0.8, PI * 2.2, 18, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.14), c + Vector2(s * 0.1, s * 0.14), col, w, true)
			ci.draw_line(c + Vector2(-s * 0.08, s * 0.26), c + Vector2(s * 0.08, s * 0.26), col, w, true)
			ci.draw_line(c + Vector2(0, -s * 0.12), c + Vector2(0, s * 0.02), col, w * 0.8, true)


static func draw_star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	draw_bitmap(ci, BITMAPS["star"], c, maxf(2.0, roundf(r * 2.0 / 9.0)), col)


static func draw_star_smooth(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)
