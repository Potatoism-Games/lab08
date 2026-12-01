# 스킨 원본 그림

바르코(3d.varco.ai) EditImage + `gpt-image-2.6-flare`로 뽑은 스킨 원본. 원본 문어 도트(octo_px)를
8배로 키워 초록(#00FF00) 바탕에 올린 그림을 넣고, 앞모습을 먼저 뽑은 뒤 그 앞모습을 참고 그림으로
옆·뒷모습을 뽑았다 (2026-12-01).

게임용 도트로 줄이기:

```
python assets/sprites/octo_px/gpt_to_px.py docs/octopus/skins-src/cat_front.png assets/sprites/octo_px/octo_front.png assets/sprites/octo_px/skins/cat_front.png
```

`src/game/skins.gd`는 `assets/sprites/octo_px/skins/<id>_<front|side|back>.png`가 있으면 색 바꾸기·소품 대신 그 그림을 쓴다.

- cat (냥문어): 앞 cat_front, 옆 cat_side, 뒤 cat_back

## 2026-12-01: 나머지 스킨 (3면도 한 장씩)

`sheet_<id>.png`: 원래 문어 앞·옆·뒤 도트를 한 장에 나란히 놓은 그림(초록 바탕)을 바르코 EditImage
(`gpt-image-2.6-flare`, 16:9)에 넣어 스킨별로 한 장씩 뽑은 3면도 (96색으로 줄여 저장).
GPT는 바탕을 대부분 검은색 + 빛번짐으로 그렸다.

게임용으로 줄이기 (앞·옆·뒤 세 장으로 자르고, 도트 칸을 찾아 가운데 색만 집고, 16색으로 묶고, 외곽선을 다시 두름):

```
python assets/sprites/octo_px/split_views.py docs/octopus/skins-src/sheet_king.png king
```

- 바탕 지우기 문턱(`key_any(dark=)`): 기본 95. 몸이 어두운 스킨은 낮춰야 한다 (glow 40, ninja 40), 빛번짐이 밝은 glass 는 215.
- 그림 도트가 기본 문어보다 굵게 나온 스킨(astronaut, chef, party)은 `--by-width` (앞모습 몸 너비를 28 도트에 맞춤).
- pirate(검은 모자가 검은 바탕과 붙음)와 lab(앞모습이 뭉개짐)은 결과가 나빠서 쓰지 않고 코드 소품 버전을 그대로 둔다.
- 게임은 스킨 그림의 도트 크기를 기본 문어와 같게 그린다 (모자 있는 스킨은 그만큼 더 높다, board.gd `_octo_player`).
