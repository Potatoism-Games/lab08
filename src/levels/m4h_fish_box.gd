extends RefCounted

# 어시장 M4 마지막: 물은 얼음 하나뿐. 상자를 밀어 상인 눈을 막는다.
# 생성기(seed=1203 need=ice,statue,push carts=1 ice=1 guards=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
const DEF := {
	"id": "m4h-fish-box",
	"rules": "octopus",
	"theme": "market",
	"floor": "M4",
	"title": "생선 상자",
	"tip": "얼음 하나로 끝까지 버텨요.",
	"talk": ["상자 냄새… 내 친구들이야?"],
	"map": [
		"#######",
		"#.....#",
		"#..OS.#",
		"#..I..#",
		"#.##..#",
		"#E....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[1, 3]], "facing": 1, "look": "merchant"},
	],
	"requires": ["ice", "statue"],
	"par": 13,
	"solution": "←↑←↓→↓·→↓↓←←←",
}
