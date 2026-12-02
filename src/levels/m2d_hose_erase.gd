extends RefCounted

# 어시장 7: 물청소. 상인이 가운데 줄을 오가며 젖은 자국을 보면 따라온다.
# 호스가 시작 칸 줄을 쓸어 자국을 지운 틈에 건너면 빠르다 (안 지우면 13수, 명세 15-3 도움 요소 검사).
# 웅덩이 없이 호스 물만 쓴다. hose_erase 템플릿 탐색(복도 순찰 + 옆 칸 호스)으로 고른 방.
const DEF := {
	"id": "m2d-hose-erase",
	"rules": "octopus",
	"theme": "market",
	"floor": "M3",
	"title": "물청소",
	"tip": "물줄기가 지나가면 내 자국도 싹 지워져요.",
	"talk": ["아저씨가 내 자국 냄새를 맡아!", "물청소할 때 건너면… 흔적이 안 남겠지?"],
	"teach": "hose_erase",
	"map": [
		"#######",
		"#.S#E##",
		"#.....#",
		"##.####",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[3, 2], [4, 2], [5, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 2, "y": 4, "dir": 0, "period": 3, "phase": 0},
	],
	"requires": ["hose", "hose_erase", "enemy"],
	"tutorial": true,
	"par": 10,
	"solution": "↓←↑→←→↓→→↑",
}
