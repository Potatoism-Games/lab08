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
