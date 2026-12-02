extends RefCounted

# 어시장 7: 물청소. 상인이 가운데 줄을 오가며 젖은 자국을 보면 따라온다.
# 호스가 시작 칸 줄을 쓸어 자국을 지운 틈에 건너면 빠르다 (안 지우면 14수, 명세 15-3 도움 요소 검사).
# 호스 줄 밑에 작은 웅덩이 하나. hose_erase 템플릿 탐색(복도 순찰 + 옆 칸 호스)으로 고른 방.
# 2026-12-02: 적이 이번 턴 자국에 반응하지 않게 바뀌어(명세 9절) 같은 템플릿 탐색으로 다시 골랐다.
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
		"#S.#E##",
		"#.....#",
		"##~#.##",
		"#######",
	],
	"guards": [
		{"type": "aide", "path": [[5, 2], [4, 2], [3, 2]], "look": "merchant"},
	],
	"hoses": [
		{"x": 2, "y": 4, "dir": 0, "period": 3, "phase": 1},
	],
	"requires": ["hose", "hose_erase", "enemy"],
	"tutorial": true,
	"par": 12,
	"solution": "→↓←↑→←→·↓→→↑",
}
