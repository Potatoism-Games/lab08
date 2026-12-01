extends RefCounted

# 어시장 8: 웅덩이 없음. 물은 얼음과 호스뿐.
# 생성기(seed=441 need=hose,ice guards=1 hoses=1 ice=1 pools=0-0 w=7 h=7 noback=1 maxwait=2)로 뽑은 방.
const DEF := {
	"id": "m3a-auction-gate",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "경매장 입구",
	"tip": "웅덩이가 없어요. 얼음과 물줄기로 버텨요.",
	"talk": ["웅덩이가 하나도 없어… 바닥이 바짝 말랐어.", "얼음이랑 호스만 믿어야 해."],
	"map": [
		"#######",
		"#...IS#",
		"#...#.#",
		"#.....#",
		"#.....#",
		"#..E..#",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 4], [4, 4], [3, 4]], "look": "merchant"},
	],
	"hoses": [
		{"x": 6, "y": 4, "dir": 3, "period": 4, "phase": 2},
	],
	"requires": ["hose", "ice"],
	"par": 9,
	"solution": "←·←↓↓←↓↓→",
}
