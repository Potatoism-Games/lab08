extends RefCounted

# 문어 버전 첫 방: 움직이는 법과 배수구(출구)만. 수분은 넉넉하다.
const DEF := {
	"id": "o0a-first",
	"rules": "octopus",
	"floor": "B1",
	"title": "깨진 수조",
	"tip": "스와이프(PC는 방향키)로 한 칸씩 움직여요. 동그란 배수구에 닿으면 탈출이에요.",
	"map": [
		"######",
		"#S...#",
		"####.#",
		"####E#",
		"######",
	],
	"guards": [],
	"par": 5,
	"tutorial": true,
	"solution": "→→→↓↓",
}
