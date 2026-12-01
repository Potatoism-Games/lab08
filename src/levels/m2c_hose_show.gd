extends RefCounted

# 어시장 6: 호스 보여 주기 (명세 15-1). 물줄기 줄에서 한 턴 기다려 수분을 채우고 내려간다.
# 생성기(seed=422 need=hose guards=0 hoses=1 pools=1-1 w=7 h=8 noback=1 maxwait=1)로 뽑은 방.
const DEF := {
	"id": "m2c-hose-show",
	"rules": "octopus",
	"theme": "market",
	"floor": "M2",
	"title": "물 뿌리는 시간",
	"tip": "물줄기가 오는 칸에 서 있으면 수분이 차요.",
	"talk": ["저 호스, 때 되면 물을 뿌리네.", "맞으면 시원하겠다… 한 턴만 기다려 볼까?"],
	"teach": "hose",
	"map": [
		"#######",
		"#..~.S#",
		"#..####",
		"#..##.#",
		"#.....#",
		"#..##.#",
		"#..E..#",
		"#######",
	],
	"guards": [
	],
	"hoses": [
		{"x": 0, "y": 1, "dir": 1, "period": 4, "phase": 3},
	],
	"requires": ["hose"],
	"tutorial": true,
	"par": 10,
	"guide": "←←←·↓↓↓↓↓→",
	"solution": "←←←·↓↓↓↓↓→",
}
