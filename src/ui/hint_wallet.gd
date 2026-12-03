# 힌트 지갑과 BM 연결 자리 (docs/octopus/03-HINTS.md).
# - 힌트 토큰: 저장 파일에 보관. 처음 3개, 하루 한 번 무료 1개
# - 보상형 광고: 지금은 SDK가 없어 가짜(stub)다. 실제 SDK를 붙일 땐 show_rewarded 안만 바꾸면 된다.
#   보상은 반드시 "시청 완료" 콜백에서만 준다 (광고를 일찍 닫았는데 보상이 나가는 흔한 버그 방지)
#   세션당 3회, 1분 쿨다운 (힌트로 퍼즐을 통째로 넘기지 않게)
# - 다이아(유료 재화): 자리만 있다. purchase_with_gems 는 아직 항상 실패
extends RefCounted

signal changed

const START_TOKENS := 3
const DAILY_FREE := 1
const AD_REWARD := 1
const AD_SESSION_CAP := 3
const AD_COOLDOWN_SEC := 60.0
const GEMS_PER_HINT := 10

var store  # SaveStore
var _ads_this_session := 0
var _last_ad_time := -1000.0
var ads_available := true  # 실제 SDK가 광고를 못 받아 오면 false


func _init(save_store) -> void:
	store = save_store
	if store.cfg.get_value("wallet", "hints", -1) < 0:
		store.cfg.set_value("wallet", "hints", START_TOKENS)
		store.save()


func count() -> int:
	return int(store.cfg.get_value("wallet", "hints", 0))


func spend(n: int) -> bool:
	if count() < n:
		return false
	store.cfg.set_value("wallet", "hints", count() - n)
	store.save()
	changed.emit()
	return true


func grant(n: int, _reason := "") -> void:
	store.cfg.set_value("wallet", "hints", count() + n)
	store.save()
	changed.emit()


## 하루 한 번 무료 힌트. 받았으면 true
func claim_daily() -> bool:
	var today := Time.get_date_string_from_system()
	if store.cfg.get_value("wallet", "daily", "") == today:
		return false
	store.cfg.set_value("wallet", "daily", today)
	grant(DAILY_FREE, "daily")
	return true


## 광고를 지금 볼 수 있는지와, 못 보면 그 이유 (버튼 문구용)
func ad_status() -> Dictionary:
	if not ads_available:
		return {"ok": false, "why": "광고 준비 중"}
	if _ads_this_session >= AD_SESSION_CAP:
		return {"ok": false, "why": "오늘은 그만"}
	var wait := AD_COOLDOWN_SEC - (Time.get_ticks_msec() / 1000.0 - _last_ad_time)
	if wait > 0.0:
		return {"ok": false, "why": "%d초 뒤" % ceili(wait)}
	return {"ok": true, "why": ""}


## 보상형 광고를 보여 주고, 끝까지 봤을 때만 보상을 주고 on_done(true).
## reward 를 주면 힌트 대신 그걸 부른다 (예: 스킨 지급). 보상은 시청 완료 뒤에만
## TODO(BM): AdMob 등 SDK의 rewarded 광고로 바꾸고 "earned reward" 콜백에서만 보상할 것
func show_rewarded(host: Node, on_done: Callable, reward := Callable()) -> void:
	if not ad_status()["ok"]:
		on_done.call(false)
		return
	_ads_this_session += 1
	_last_ad_time = Time.get_ticks_msec() / 1000.0
	# stub: 1.2초 "광고"를 본 것으로 친다
	host.get_tree().create_timer(1.2).timeout.connect(func():
		if reward.is_valid():
			reward.call()
		else:
			grant(AD_REWARD, "ad")
		on_done.call(true))


## TODO(BM): 다이아 재화가 생기면 차감하고 grant. 지금은 항상 false
func purchase_with_gems(_hints: int) -> bool:
	return false


# ---------- 스킨 (보유 목록은 저장 파일 [wallet] skins) ----------
# 방·별로 여는 스킨은 목록에 없어도 쓸 수 있다 (progress.gd 가 계산). 여기엔 예전에 광고로 받은 것과 앞으로 다이아로 살 것만

func skins_owned() -> Array:
	return store.cfg.get_value("wallet", "skins", [])


func owns_skin(id: String) -> bool:
	return skins_owned().has(id)


func grant_skin(id: String, _reason := "") -> void:
	var owned := skins_owned().duplicate()
	if not owned.has(id):
		owned.append(id)
		store.cfg.set_value("wallet", "skins", owned)
		store.save()
	changed.emit()


## 다이아 잔액. TODO(BM): 실제 재화가 생기면 저장·검증 (지금은 항상 0)
func gems() -> int:
	return int(store.cfg.get_value("wallet", "gems", 0))


## TODO(BM): 다이아로 스킨 사기 (잔액 확인 → 차감 → grant_skin). 지금은 항상 false ("준비 중")
func purchase_skin_with_gems(_id: String, _price: int) -> bool:
	return false
