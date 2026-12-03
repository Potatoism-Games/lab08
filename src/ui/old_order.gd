# 예전 저장 파일 옮기기 (2026-12-03 방 추가).
# 그전에는 "마지막에 연 방"을 번호(settings/last)로 저장해서, 방을 끼워 넣으면 다른 방을 가리켰다.
# 이제 방 id(settings/last_id)로 저장한다. 이 목록은 번호를 쓰던 마지막 버전의 방 순서라 고치지 않는다.
extends RefCounted

const IDS := [
	"o0a-first", "o0a2-zigzag", "o0b-water", "o0b2-fork", "o1-tank",
	"o1a-cam-show", "o6a-camera", "o1b-cam-wait", "o6b-cameras", "o2a-res-show",
	"o2b2-res-cross", "o0c-cross", "o2c-wait-pool", "o3b-two", "o2-observe",
	"o2d-lure-corner", "o3c-lure2", "o3d-lure-long", "o4a-push-show", "o4b-push",
	"o4c-block-show", "o2b-cart-intro", "o4d-cart-shelf", "o3-cart", "o6g-ink-show",
	"o6d-ink-cam", "o6h-ink-two-cams", "o6i-bait-show", "o6c-ink", "o6e-ink-patrol",
	"o6f-ink-review", "o7a-claw", "o7c-claw-two", "o7d-shock-show", "o7e-shock",
	"o7b-boss", "m1a-alley", "m1b-cat", "m1c-stall", "m1d-cat-nap",
	"m1e-stall-ink", "m1f-cat-bait", "m1g-strong-trail", "m1h-box-alley", "m2a-ice-show",
	"m2e-ice-solo", "m2b-ice-merchant", "m2f-ice-stall", "m2h-ice-cat", "m2i-ice-ink",
	"m2g-ice-box", "m2j-ice-mix", "m2c-hose-show", "m3d-hose-solo", "m2d-hose-erase",
	"m3a-auction-gate", "m3e-hose-stall", "m3b-auction-back", "m3f-hose-box", "m3c-auction",
	"m4a-cold-ink", "m4b-cold-wait", "m4c-cold-cat", "m4e-ice-cave", "m4d-cold-blind",
	"m4h-fish-box", "m4f-cold-stalls", "m4g-cold-box", "m5a-dock-gate", "m5d-dock-cat",
	"m5e-dock-twins", "m5b-dock-pair", "m5c-dock-watch", "m5f-dock-hall", "m5g-dock-ring",
	"m5h-finale",
]


## 판이 크게 바뀌어 새 id 를 받은 방: 예전 id → 지금 그 자리쯤의 방 (2026-12-04).
## 마지막으로 연 방이 없어졌을 때 첫 방으로 돌아가지 않게 한다
const REPLACED := {
	"m5e-dock-twins": "m5i-dock-lens",
	"m5c-dock-watch": "m5j-dock-sweep",
	"m5f-dock-hall": "m5k-dock-crate",
	"m5g-dock-ring": "m5l-dock-stroll",
}


## 지금 있는 방 id (바뀌지 않은 방은 그대로)
static func current(id: String) -> String:
	return REPLACED.get(id, id)


## 번호만 있는 저장에서 이어할 방 id. 예전 "이어하기"가 가리키던 방과 같다
## (마지막 방을 이미 깼으면 예전 순서의 다음 방). best 는 방 id → 별 수
static func resume_id(last: int, best: Callable) -> String:
	if last < 0 or last >= IDS.size():
		return ""
	if int(best.call(IDS[last])) > 0 and last < IDS.size() - 1:
		return IDS[last + 1]
	return IDS[last]
