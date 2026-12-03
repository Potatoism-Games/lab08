"""스킨 성능 측정용 임시 복사본을 만든다.

사용: python tools/skin_bench/setup.py <만들 폴더> <스킨 수> [git 커밋]
  커밋을 주면 그 시점의 코드, 안 주면 지금 작업 폴더의 코드를 복사한다.
복사본에만: 가짜 스킨(진짜와 똑같이 그림 파일 3장씩)을 목록에 넣고, skin_bench.gd 를 자동 실행하게 하고,
프로젝트 이름을 바꿔 플레이어 저장 파일을 건드리지 않는다.
실행: godot --path <폴더>   (웹은 그 폴더에서 --export-release Web 한 뒤 브라우저 콘솔)
"""
import glob
import io
import os
import re
import shutil
import subprocess
import sys
import tarfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
out, count = os.path.abspath(sys.argv[1]), int(sys.argv[2])
if os.path.exists(out):
    sys.exit('이미 있는 폴더입니다: ' + out)
if len(sys.argv) > 3:
    data = subprocess.run(['git', 'archive', sys.argv[3]], cwd=ROOT, capture_output=True, check=True).stdout
    tarfile.open(fileobj=io.BytesIO(data)).extractall(out)
else:
    files = subprocess.run(['git', 'ls-files', '-co', '--exclude-standard', '-z'], cwd=ROOT, capture_output=True, check=True).stdout
    for f in files.decode('utf-8').split('\0'):
        src = os.path.join(ROOT, f)
        if f and os.path.isfile(src):
            os.makedirs(os.path.dirname(os.path.join(out, f)), exist_ok=True)
            shutil.copy2(src, os.path.join(out, f))

p = os.path.join(out, 'src/game/skin_table.gd')
if not os.path.exists(p):  # 2026-12-03 전 코드
    p = os.path.join(out, 'src/game/skins.gd')
s = open(p, encoding='utf-8').read()
m = re.search(r'const LIST := \[\n(.*?)\n\]', s, re.S)
real = re.findall(r'"id": "(\w+)"', m.group(1))
skins = os.path.join(out, 'assets/sprites/octo_px/skins')
arts = sorted({os.path.basename(f)[:-len('_front.png')] for f in glob.glob(skins + '/*_front.png')})
extra = ''
for i in range(max(0, count - len(real))):
    src = arts[i % len(arts)]
    for view in ('front', 'side', 'back'):
        a = '%s/%s_%s.png' % (skins, src, view)
        b = '%s/fake%d_%s.png' % (skins, i, view)
        shutil.copy2(a, b)
        if os.path.exists(a + '.import'):  # 같은 임포트 방식으로 (uid·경로는 Godot 가 새로 만든다)
            t = open(a + '.import', encoding='utf-8').read()
            t = re.sub(r'\[remap\].*?\n\[params\]', '[remap]\n\n' + re.search(r'importer="[^"]+"', t).group(0) + '\n\n[params]', t, flags=re.S)
            open(b + '.import', 'w', encoding='utf-8', newline='\n').write(t)
    extra += '\n\t{"id": "fake%d", "name": "가짜 %d", "tier": "rare", "need": ["rooms", %d]},' % (i, i, 100 + i * 5)
s = s[:m.end(1)] + extra + s[m.end(1):]
open(p, 'w', encoding='utf-8', newline='\n').write(s)

here = os.path.dirname(os.path.abspath(__file__))
shutil.copy2(os.path.join(here, 'skin_bench.gd'), os.path.join(out, 'skin_bench.gd'))
p = os.path.join(out, 'project.godot')
s = open(p, encoding='utf-8').read()
s = re.sub(r'config/name="[^"]*"', 'config/name="skin-bench"', s)
s += '\n[autoload]\n\nSkinBench="*res://skin_bench.gd"\n'
open(p, 'w', encoding='utf-8', newline='\n').write(s)
os.makedirs(os.path.join(out, 'build/web'), exist_ok=True)
open(os.path.join(out, 'build/.gdignore'), 'w').close()
print(out, 'skins:', max(count, len(real)))
