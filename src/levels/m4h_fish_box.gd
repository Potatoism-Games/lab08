extends RefCounted

# 어시장 M4: 물은 얼음 하나뿐. 상자를 밀어 상인 눈을 막는다.
# 생성기(seed=5408 need=ice,statue,push carts=1 ice=1 guards=1 pools=0-1 w=7 h=7 noback=1 maxwait=2).
# 2026-12-02: 한 칸에 서 있던 상인·고양이가 고장 난 것처럼 보여서, 두 칸 이상 순찰하는 방으로 다시 뽑았다.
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
		"#E....#",
		"#.....#",
		"#.....#",
		"##.OS.#",
		"#I....#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [2, 2]], "look": "merchant"},
	],
	"requires": ["ice", "statue"],
	"par": 12,
	"solution": "←↓←·←·→↑↑←↑↑",
}
